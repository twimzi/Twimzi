-- Allow owners to manage their own inactive/draft posts while public readers
-- remain limited to active, non-deleted posts.
DROP POLICY IF EXISTS business_posts_select_owner ON public.business_posts;
CREATE POLICY business_posts_select_owner
  ON public.business_posts
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.businesses b
      WHERE b.id = business_posts.business_id
        AND b.owner_profile_id = (SELECT auth.uid())
    )
  );
