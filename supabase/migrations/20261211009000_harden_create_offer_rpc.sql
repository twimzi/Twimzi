-- Harden the legacy website RPC; mobile offer drafts use the owner-RLS table path.
CREATE OR REPLACE FUNCTION public.create_offer(
  p_business_id uuid,
  p_category_id uuid,
  p_cover_media_id uuid,
  p_title text,
  p_slug text,
  p_short_description text,
  p_description text,
  p_coupon_code text,
  p_offer_type text,
  p_discount_type text,
  p_discount_value numeric,
  p_minimum_order_amount numeric,
  p_maximum_discount_amount numeric,
  p_redemption_limit integer,
  p_per_user_limit integer,
  p_start_at timestamptz,
  p_end_at timestamptz,
  p_visibility public.visibility_type,
  p_terms_conditions text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_offer_id uuid;
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;

  IF NULLIF(trim(p_title), '') IS NULL OR NULLIF(trim(p_slug), '') IS NULL THEN
    RAISE EXCEPTION 'Offer title and slug are required.';
  END IF;
  IF p_start_at IS NULL OR p_end_at IS NULL OR p_end_at <= p_start_at THEN
    RAISE EXCEPTION 'Offer end date must be after its start date.';
  END IF;
  IF p_discount_type = 'percentage' AND (
    p_discount_value IS NULL OR p_discount_value <= 0 OR p_discount_value > 100
  ) THEN
    RAISE EXCEPTION 'Percentage discount must be greater than zero and no more than 100.';
  END IF;
  IF p_discount_type = 'fixed' AND (
    p_discount_value IS NULL OR p_discount_value <= 0
  ) THEN
    RAISE EXCEPTION 'Fixed discount must be greater than zero.';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.businesses b
    WHERE b.id = p_business_id
      AND b.owner_profile_id = v_user_id
      AND b.is_active = true
      AND b.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Business not found or access denied.';
  END IF;

  IF p_category_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.categories c
    WHERE c.id = p_category_id AND c.is_active = true AND c.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Offer category is not available.';
  END IF;

  IF p_cover_media_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.media m
    WHERE m.id = p_cover_media_id
      AND m.uploaded_by = v_user_id
      AND m.is_public = true
      AND m.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Offer cover media is not owned by the current user.';
  END IF;

  INSERT INTO public.offers(
    business_id, category_id, cover_media_id, title, slug,
    short_description, description, coupon_code, offer_type,
    discount_type, discount_value, minimum_order_amount,
    maximum_discount_amount, redemption_limit, per_user_limit,
    start_at, end_at, visibility, terms_conditions, status,
    is_active, created_by, updated_by
  )
  VALUES (
    p_business_id, p_category_id, p_cover_media_id, trim(p_title), trim(p_slug),
    p_short_description, p_description, p_coupon_code, p_offer_type,
    p_discount_type, COALESCE(p_discount_value, 0), p_minimum_order_amount,
    p_maximum_discount_amount, p_redemption_limit, COALESCE(p_per_user_limit, 1),
    p_start_at, p_end_at, COALESCE(p_visibility, 'public'::public.visibility_type),
    p_terms_conditions, 'draft', false, v_user_id, v_user_id
  )
  RETURNING id INTO v_offer_id;

  RETURN v_offer_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.create_offer(uuid, uuid, uuid, text, text, text, text, text, text, text, numeric, numeric, numeric, integer, integer, timestamptz, timestamptz, public.visibility_type, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.create_offer(uuid, uuid, uuid, text, text, text, text, text, text, text, numeric, numeric, numeric, integer, integer, timestamptz, timestamptz, public.visibility_type, text) TO authenticated;
