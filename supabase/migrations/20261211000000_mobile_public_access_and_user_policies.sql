-- Mobile public business access and user-owned preference/favourite policies.
-- Safe to apply as a reviewed migration; this file is not executed against production here.

ALTER TABLE public.favorites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_preferences ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS favorites_select_own ON public.favorites;
CREATE POLICY favorites_select_own
  ON public.favorites FOR SELECT TO authenticated
  USING (profile_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS favorites_insert_own ON public.favorites;
CREATE POLICY favorites_insert_own
  ON public.favorites FOR INSERT TO authenticated
  WITH CHECK (profile_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS favorites_delete_own ON public.favorites;
CREATE POLICY favorites_delete_own
  ON public.favorites FOR DELETE TO authenticated
  USING (profile_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS user_preferences_select_own ON public.user_preferences;
CREATE POLICY user_preferences_select_own
  ON public.user_preferences FOR SELECT TO authenticated
  USING (profile_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS user_preferences_insert_own ON public.user_preferences;
CREATE POLICY user_preferences_insert_own
  ON public.user_preferences FOR INSERT TO authenticated
  WITH CHECK (profile_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS user_preferences_update_own ON public.user_preferences;
CREATE POLICY user_preferences_update_own
  ON public.user_preferences FOR UPDATE TO authenticated
  USING (profile_id = (SELECT auth.uid()))
  WITH CHECK (profile_id = (SELECT auth.uid()));

CREATE OR REPLACE FUNCTION public.get_public_business_profile(p_business_id uuid)
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
  SELECT jsonb_build_object(
    'id', b.id,
    'owner_profile_id', b.owner_profile_id,
    'business_code', b.business_code,
    'business_name', b.business_name,
    'legal_name', b.legal_name,
    'slug', b.slug,
    'public_handle', b.public_handle,
    'share_url', b.share_url,
    'description', b.description,
    'business_type', b.business_type,
    'email', CASE WHEN COALESCE(up.show_email, false) THEN b.email ELSE NULL END,
    'phone', CASE WHEN COALESCE(up.show_phone_number, false) THEN b.phone ELSE NULL END,
    'whatsapp_number', CASE WHEN COALESCE(up.show_phone_number, false) THEN b.whatsapp_number ELSE NULL END,
    'website', b.website,
    'logo_media_id', b.logo_media_id,
    'cover_media_id', b.cover_media_id,
    'established_year', b.established_year,
    'gst_number', NULL,
    'pan_number', NULL,
    'verification_status', b.verification_status,
    'business_status', b.business_status,
    'average_rating', COALESCE(b.average_rating, 0),
    'total_reviews', COALESCE(b.total_reviews, 0),
    'total_followers', COALESCE(b.total_followers, 0),
    'total_views', COALESCE(b.total_views, 0),
    'is_active', b.is_active,
    'business_type_id', b.business_type_id,
    'language_id', b.language_id,
    'currency_id', b.currency_id,
    'created_at', b.created_at,
    'updated_at', b.updated_at,
    'created_by', NULL,
    'updated_by', NULL,
    'deleted_at', NULL
  )
  FROM public.businesses b
  LEFT JOIN public.user_preferences up ON up.profile_id = b.owner_profile_id
    AND up.is_active = true AND up.deleted_at IS NULL
  WHERE b.id = p_business_id
    AND b.is_active = true
    AND b.deleted_at IS NULL
    AND b.business_status = 'approved'::public.business_status;
$function$;

CREATE OR REPLACE FUNCTION public.get_public_business_profile_by_handle(p_handle text)
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
  SELECT public.get_public_business_profile(b.id)
  FROM public.businesses b
  WHERE lower(b.public_handle) = lower(trim(requested_handle))
    AND b.is_active = true
    AND b.deleted_at IS NULL
    AND b.business_status = 'approved'::public.business_status
  LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.get_public_business_directory(
  p_query text DEFAULT NULL,
  p_limit integer DEFAULT 30,
  p_offset integer DEFAULT 0
)
RETURNS SETOF jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
  SELECT public.get_public_business_profile(b.id)
  FROM public.businesses b
  WHERE b.is_active = true
    AND b.deleted_at IS NULL
    AND b.business_status = 'approved'::public.business_status
    AND (
      NULLIF(trim(p_query), '') IS NULL
      OR b.search_vector @@ websearch_to_tsquery('simple', trim(p_query))
    )
  ORDER BY b.is_featured DESC NULLS LAST, b.priority_score DESC NULLS LAST,
           b.average_rating DESC NULLS LAST, b.business_name
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 30), 1), 100)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
$function$;

CREATE OR REPLACE FUNCTION public.is_business_handle_available(requested_handle text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
  SELECT NULLIF(trim(requested_handle), '') IS NOT NULL
    AND NOT EXISTS (
      SELECT 1 FROM public.businesses b
      WHERE lower(b.public_handle) = lower(trim(requested_handle))
        AND b.deleted_at IS NULL
    );
$function$;

REVOKE ALL ON FUNCTION public.get_public_business_profile(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_public_business_profile_by_handle(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_public_business_directory(text, integer, integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.is_business_handle_available(text) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.get_public_business_profile(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_public_business_profile_by_handle(text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_public_business_directory(text, integer, integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.is_business_handle_available(text) TO anon, authenticated;
