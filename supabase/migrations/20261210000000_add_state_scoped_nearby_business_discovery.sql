create or replace function public.get_nearby_state_business_branches(
  p_latitude double precision,
  p_longitude double precision,
  p_state text,
  p_search text default null,
  p_limit integer default 30,
  p_offset integer default 0
)
returns table (
  business_id uuid,
  business_name text,
  business_slug text,
  logo_media_id uuid,
  business_type text,
  average_rating numeric,
  total_reviews integer,
  branch_id uuid,
  branch_name text,
  branch_type text,
  city text,
  state text,
  country text,
  latitude double precision,
  longitude double precision,
  distance_meters double precision
)
language sql
stable
security definer
set search_path = pg_catalog, public, pg_temp
as $function$
  select
    b.id,
    b.business_name,
    b.slug,
    b.logo_media_id,
    b.business_type,
    b.average_rating,
    b.total_reviews,
    br.id,
    coalesce(nullif(br.branch_name, ''), b.business_name),
    br.branch_type,
    br.city,
    br.state,
    br.country,
    br.latitude,
    br.longitude,
    (
      6371000.0 * acos(
        least(1.0, greatest(-1.0,
          cos(radians(p_latitude)) * cos(radians(br.latitude)) *
          cos(radians(br.longitude) - radians(p_longitude)) +
          sin(radians(p_latitude)) * sin(radians(br.latitude))
        ))
      )
    )::double precision
  from public.business_branches br
  join public.businesses b on b.id = br.business_id
  where p_latitude between -90 and 90
    and p_longitude between -180 and 180
    and nullif(trim(p_state), '') is not null
    and br.latitude between -90 and 90
    and br.longitude between -180 and 180
    and lower(trim(br.state)) = lower(trim(p_state))
    and lower(coalesce(br.country, 'India')) = 'india'
    and br.is_active = true
    and br.deleted_at is null
    and b.is_active = true
    and b.deleted_at is null
    and b.business_status = 'approved'::public.business_status
    and (
      nullif(trim(p_search), '') is null
      or b.business_name ilike '%' || trim(p_search) || '%'
      or coalesce(br.branch_name, '') ilike '%' || trim(p_search) || '%'
      or coalesce(br.city, '') ilike '%' || trim(p_search) || '%'
      or coalesce(b.business_type, '') ilike '%' || trim(p_search) || '%'
    )
  order by 16 asc, b.business_name asc, br.id asc
  limit least(greatest(coalesce(p_limit, 30), 1), 100)
  offset greatest(coalesce(p_offset, 0), 0);
$function$;

revoke all on function public.get_nearby_state_business_branches(double precision, double precision, text, text, integer, integer) from public;
grant execute on function public.get_nearby_state_business_branches(double precision, double precision, text, text, integer, integer) to anon, authenticated;
