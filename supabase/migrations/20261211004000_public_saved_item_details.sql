-- Public-safe details for a saved item; tax and owner-only fields are never returned.
CREATE OR REPLACE FUNCTION public.get_public_favorite_item(
  p_entity_type text,
  p_entity_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_result jsonb;
BEGIN
  CASE lower(trim(p_entity_type))
    WHEN 'business' THEN
      SELECT public.get_public_business_profile(b.id)
        || jsonb_build_object(
          'entity_type', 'business',
          'title', b.business_name,
          'subtitle', b.business_type,
          'thumbnail_url', NULL,
          'price', NULL,
          'business_id', b.id
        )
      INTO v_result
      FROM public.businesses b
      WHERE b.id = p_entity_id
        AND b.is_active = true
        AND b.deleted_at IS NULL
        AND b.business_status = 'approved'::public.business_status;

    WHEN 'product' THEN
      SELECT jsonb_build_object(
        'id', p.id,
        'entity_type', 'product',
        'title', p.product_name,
        'subtitle', b.business_name,
        'thumbnail_url', p.thumbnail_url,
        'price', p.selling_price,
        'business_id', p.business_id,
        'description', p.short_description
      )
      INTO v_result
      FROM public.products p
      JOIN public.businesses b ON b.id = p.business_id
      WHERE p.id = p_entity_id
        AND p.is_active = true
        AND p.deleted_at IS NULL
        AND b.is_active = true
        AND b.deleted_at IS NULL
        AND b.business_status = 'approved'::public.business_status;

    WHEN 'service' THEN
      SELECT jsonb_build_object(
        'id', s.id,
        'entity_type', 'service',
        'title', s.service_name,
        'subtitle', b.business_name,
        'thumbnail_url', NULL,
        'price', s.price,
        'business_id', s.business_id,
        'description', s.short_description
      )
      INTO v_result
      FROM public.services s
      JOIN public.businesses b ON b.id = s.business_id
      WHERE s.id = p_entity_id
        AND s.is_active = true
        AND s.deleted_at IS NULL
        AND b.is_active = true
        AND b.deleted_at IS NULL
        AND b.business_status = 'approved'::public.business_status;
    ELSE
      RETURN NULL;
  END CASE;

  RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION public.get_public_favorite_item(text, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_public_favorite_item(text, uuid) TO anon, authenticated;
