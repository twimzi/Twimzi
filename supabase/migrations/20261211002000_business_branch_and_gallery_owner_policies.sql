-- Restore authenticated owner access to branch and business gallery records.
ALTER TABLE public.business_branches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.business_media ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS business_branches_select_owner ON public.business_branches;
CREATE POLICY business_branches_select_owner
  ON public.business_branches FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.businesses b
    WHERE b.id = business_branches.business_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS business_branches_insert_owner ON public.business_branches;
CREATE POLICY business_branches_insert_owner
  ON public.business_branches FOR INSERT TO authenticated
  WITH CHECK (EXISTS (
    SELECT 1 FROM public.businesses b
    WHERE b.id = business_branches.business_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS business_branches_update_owner ON public.business_branches;
CREATE POLICY business_branches_update_owner
  ON public.business_branches FOR UPDATE TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.businesses b
    WHERE b.id = business_branches.business_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ))
  WITH CHECK (EXISTS (
    SELECT 1 FROM public.businesses b
    WHERE b.id = business_branches.business_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS business_branches_delete_owner ON public.business_branches;
CREATE POLICY business_branches_delete_owner
  ON public.business_branches FOR DELETE TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.businesses b
    WHERE b.id = business_branches.business_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS business_media_select_owner ON public.business_media;
CREATE POLICY business_media_select_owner
  ON public.business_media FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.businesses b
    WHERE b.id = business_media.business_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS business_media_insert_owner ON public.business_media;
CREATE POLICY business_media_insert_owner
  ON public.business_media FOR INSERT TO authenticated
  WITH CHECK (EXISTS (
    SELECT 1 FROM public.businesses b
    WHERE b.id = business_media.business_id
      AND b.owner_profile_id = (SELECT auth.uid())
  )
  AND EXISTS (
    SELECT 1 FROM public.media m
    WHERE m.id = business_media.media_id
      AND m.uploaded_by = (SELECT auth.uid())
      AND m.is_public = true
  ));

DROP POLICY IF EXISTS business_media_delete_owner ON public.business_media;
CREATE POLICY business_media_delete_owner
  ON public.business_media FOR DELETE TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.businesses b
    WHERE b.id = business_media.business_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));



