create or replace function public.get_public_business_community_feed(
  p_limit integer default 30,
  p_offset integer default 0
)
returns table (
  id uuid,
  business_id uuid,
  title text,
  short_description text,
  description text,
  post_type varchar,
  published_at timestamptz,
  created_at timestamptz,
  like_count integer,
  comment_count integer,
  share_count integer,
  business_name text,
  public_handle text
)
language sql
stable
security definer
set search_path = pg_catalog, public, pg_temp
as $function$
  select
    bp.id,
    bp.business_id,
    bp.title,
    bp.short_description,
    bp.description,
    bp.post_type,
    bp.published_at,
    bp.created_at,
    bp.like_count,
    bp.comment_count,
    bp.share_count,
    b.business_name,
    b.public_handle
  from public.business_posts bp
  join public.businesses b on b.id = bp.business_id
  where bp.is_active = true
    and bp.deleted_at is null
    and (bp.published_at is null or bp.published_at <= now())
    and b.business_status = 'approved'::public.business_status
    and b.is_active = true
    and b.deleted_at is null
  order by
    bp.is_pinned desc,
    bp.is_featured desc,
    bp.published_at desc nulls last,
    bp.created_at desc,
    bp.id
  limit least(greatest(coalesce(p_limit, 30), 1), 100)
  offset greatest(coalesce(p_offset, 0), 0);
$function$;

revoke all on function public.get_public_business_community_feed(integer, integer) from public;
grant execute on function public.get_public_business_community_feed(integer, integer) to authenticated;