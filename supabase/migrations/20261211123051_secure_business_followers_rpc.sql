-- Owner-only follower listing through a narrowly scoped RPC.
CREATE OR REPLACE FUNCTION public.get_business_followers(
  p_business_id uuid,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(id uuid, follower_id uuid, business_id uuid, created_at timestamptz)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
BEGIN
  IF auth.uid() IS NULL OR NOT EXISTS (
    SELECT 1
    FROM public.businesses b
    WHERE b.id = p_business_id
      AND b.owner_profile_id = auth.uid()
      AND b.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Business not found or access denied.';
  END IF;

  RETURN QUERY
  SELECT bf.id, bf.profile_id, bf.business_id, bf.created_at
  FROM public.business_followers bf
  WHERE bf.business_id = p_business_id
  ORDER BY bf.created_at DESC
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 100)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
END;
$function$;

REVOKE ALL ON FUNCTION public.get_business_followers(uuid, integer, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_business_followers(uuid, integer, integer) TO authenticated;
