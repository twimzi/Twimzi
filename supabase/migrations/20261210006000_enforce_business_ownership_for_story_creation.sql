drop policy if exists business_stories_insert_owner on public.business_stories;
create policy business_stories_insert_owner
on public.business_stories
for insert
to authenticated
with check (
  profile_id = auth.uid()
  and exists (
    select 1
    from public.businesses b
    where b.id = business_stories.business_id
      and b.owner_profile_id = auth.uid()
      and b.is_active = true
      and b.deleted_at is null
  )
);