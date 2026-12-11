-- Allow a business owner to remove only their own category associations.
DROP POLICY IF EXISTS business_categories_delete_owner ON public.business_categories;
CREATE POLICY business_categories_delete_owner
  ON public.business_categories
  FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.businesses b
      WHERE b.id = business_categories.business_id
        AND b.owner_profile_id = (SELECT auth.uid())
    )
  );
