-- Public review reads and authenticated customer review submission.
CREATE OR REPLACE FUNCTION public.get_public_business_reviews(
  p_business_id uuid,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id uuid,
  reviewer_profile_id uuid,
  rating smallint,
  title text,
  review text,
  created_at timestamptz
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
  SELECT r.id, r.reviewer_profile_id, r.rating, r.title, r.review, r.created_at
  FROM public.reviews r
  JOIN public.businesses b ON b.id = r.business_id
  WHERE r.business_id = p_business_id
    AND r.is_active = true
    AND r.is_approved = true
    AND r.deleted_at IS NULL
    AND b.is_active = true
    AND b.deleted_at IS NULL
    AND b.business_status = 'approved'::public.business_status
  ORDER BY r.created_at DESC
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 20), 1), 100)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
$function$;

CREATE OR REPLACE FUNCTION public.create_business_review(
  p_business_id uuid,
  p_rating smallint,
  p_title text DEFAULT NULL,
  p_review text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_review_id uuid;
  v_average numeric;
  v_total integer;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;
  IF p_rating < 1 OR p_rating > 5 THEN
    RAISE EXCEPTION 'Rating must be between 1 and 5.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.businesses b
    WHERE b.id = p_business_id
      AND b.owner_profile_id <> v_user_id
      AND b.is_active = true
      AND b.deleted_at IS NULL
      AND b.business_status = 'approved'::public.business_status
  ) THEN
    RAISE EXCEPTION 'Business is not available for review.';
  END IF;

  SELECT r.id INTO v_review_id
  FROM public.reviews r
  WHERE r.business_id = p_business_id
    AND r.reviewer_profile_id = v_user_id
    AND r.deleted_at IS NULL
  ORDER BY r.created_at DESC
  LIMIT 1;

  IF v_review_id IS NULL THEN
    INSERT INTO public.reviews(
      reviewer_profile_id, business_id, rating, title, review,
      is_verified_purchase, is_approved, is_active, created_by, updated_by
    )
    VALUES (
      v_user_id, p_business_id, p_rating,
      NULLIF(trim(p_title), ''), NULLIF(trim(p_review), ''),
      false, true, true, v_user_id, v_user_id
    )
    RETURNING id INTO v_review_id;
  ELSE
    UPDATE public.reviews
    SET rating = p_rating,
        title = NULLIF(trim(p_title), ''),
        review = NULLIF(trim(p_review), ''),
        is_active = true,
        is_approved = true,
        updated_by = v_user_id,
        updated_at = now()
    WHERE id = v_review_id;
  END IF;

  SELECT COALESCE(AVG(r.rating)::numeric, 0), COUNT(*)::integer
  INTO v_average, v_total
  FROM public.reviews r
  WHERE r.business_id = p_business_id
    AND r.is_active = true
    AND r.is_approved = true
    AND r.deleted_at IS NULL;

  UPDATE public.businesses
  SET average_rating = v_average,
      total_reviews = v_total,
      updated_at = now(),
      updated_by = v_user_id
  WHERE id = p_business_id;

  RETURN v_review_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.get_public_business_reviews(uuid, integer, integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.create_business_review(uuid, smallint, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_public_business_reviews(uuid, integer, integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_business_review(uuid, smallint, text, text) TO authenticated;
