create or replace function public.is_business_post_liked(p_post_id uuid)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, public, pg_temp
as $function$
  select case
    when auth.uid() is null then false
    else exists (
      select 1
      from public.business_post_likes l
      where l.post_id = p_post_id
        and l.profile_id = auth.uid()
    )
  end;
$function$;

revoke all on function public.is_business_post_liked(uuid) from public;
grant execute on function public.is_business_post_liked(uuid) to authenticated;