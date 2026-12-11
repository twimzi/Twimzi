-- Owner-only business-hours management and safe public opening-hours read.
ALTER TABLE public.business_hours ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS business_hours_select_owner ON public.business_hours;
CREATE POLICY business_hours_select_owner
  ON public.business_hours FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.business_branches br
    JOIN public.businesses b ON b.id = br.business_id
    WHERE br.id = business_hours.branch_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS business_hours_insert_owner ON public.business_hours;
CREATE POLICY business_hours_insert_owner
  ON public.business_hours FOR INSERT TO authenticated
  WITH CHECK (EXISTS (
    SELECT 1 FROM public.business_branches br
    JOIN public.businesses b ON b.id = br.business_id
    WHERE br.id = business_hours.branch_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS business_hours_update_owner ON public.business_hours;
CREATE POLICY business_hours_update_owner
  ON public.business_hours FOR UPDATE TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.business_branches br
    JOIN public.businesses b ON b.id = br.business_id
    WHERE br.id = business_hours.branch_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ))
  WITH CHECK (EXISTS (
    SELECT 1 FROM public.business_branches br
    JOIN public.businesses b ON b.id = br.business_id
    WHERE br.id = business_hours.branch_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS business_hours_delete_owner ON public.business_hours;
CREATE POLICY business_hours_delete_owner
  ON public.business_hours FOR DELETE TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.business_branches br
    JOIN public.businesses b ON b.id = br.business_id
    WHERE br.id = business_hours.branch_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));

CREATE OR REPLACE FUNCTION public.get_public_business_hours(p_business_id uuid)
RETURNS TABLE(
  day_of_week smallint,
  opening_time time,
  closing_time time,
  is_closed boolean,
  is_24_hours boolean
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
  SELECT
    bh.day_of_week,
    bh.opening_time,
    bh.closing_time,
    bh.is_closed,
    bh.is_24_hours
  FROM public.business_hours bh
  JOIN public.business_branches br ON br.id = bh.branch_id
  JOIN public.businesses b ON b.id = br.business_id
  WHERE b.id = p_business_id
    AND br.is_head_office = true
    AND br.is_active = true
    AND br.deleted_at IS NULL
    AND b.is_active = true
    AND b.deleted_at IS NULL
    AND b.business_status = 'approved'::public.business_status
    AND bh.is_active = true
    AND bh.deleted_at IS NULL
  ORDER BY bh.day_of_week;
$function$;

REVOKE ALL ON FUNCTION public.get_public_business_hours(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_public_business_hours(uuid) TO anon, authenticated;
