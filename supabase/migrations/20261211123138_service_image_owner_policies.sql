-- Service image metadata must be writable only by the owning business.
ALTER TABLE public.service_images ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS service_images_select_owner ON public.service_images;
CREATE POLICY service_images_select_owner
  ON public.service_images FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1
    FROM public.services s
    JOIN public.businesses b ON b.id = s.business_id
    WHERE s.id = service_images.service_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS service_images_insert_owner ON public.service_images;
CREATE POLICY service_images_insert_owner
  ON public.service_images FOR INSERT TO authenticated
  WITH CHECK (EXISTS (
    SELECT 1
    FROM public.services s
    JOIN public.businesses b ON b.id = s.business_id
    WHERE s.id = service_images.service_id
      AND b.owner_profile_id = (SELECT auth.uid())
  )
  AND EXISTS (
    SELECT 1 FROM public.media m
    WHERE m.id = service_images.media_id
      AND m.uploaded_by = (SELECT auth.uid())
      AND m.is_public = true
  ));

DROP POLICY IF EXISTS service_images_update_owner ON public.service_images;
CREATE POLICY service_images_update_owner
  ON public.service_images FOR UPDATE TO authenticated
  USING (EXISTS (
    SELECT 1
    FROM public.services s
    JOIN public.businesses b ON b.id = s.business_id
    WHERE s.id = service_images.service_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ))
  WITH CHECK (EXISTS (
    SELECT 1
    FROM public.services s
    JOIN public.businesses b ON b.id = s.business_id
    WHERE s.id = service_images.service_id
      AND b.owner_profile_id = (SELECT auth.uid())
  )
  AND EXISTS (
    SELECT 1 FROM public.media m
    WHERE m.id = service_images.media_id
      AND m.uploaded_by = (SELECT auth.uid())
      AND m.is_public = true
  ));

DROP POLICY IF EXISTS service_images_delete_owner ON public.service_images;
CREATE POLICY service_images_delete_owner
  ON public.service_images FOR DELETE TO authenticated
  USING (EXISTS (
    SELECT 1
    FROM public.services s
    JOIN public.businesses b ON b.id = s.business_id
    WHERE s.id = service_images.service_id
      AND b.owner_profile_id = (SELECT auth.uid())
  ));
