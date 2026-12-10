-- Proposal only: reviewed against the current production schema and RLS.
-- Do not run until approved. This does not alter any existing owner-management policies.
-- Public catalogue functions expose customer-safe fields only; they deliberately omit
-- product cost_price and inventory quantities.

create or replace function public.get_public_products(
  p_search text default null,
  p_limit integer default 24,
  p_offset integer default 0
)
returns table (
  id uuid,
  business_id uuid,
  category_id uuid,
  product_code varchar,
  sku varchar,
  barcode varchar,
  product_name text,
  slug text,
  short_description text,
  description text,
  brand text,
  model text,
  unit_id uuid,
  currency_id uuid,
  selling_price numeric,
  mrp numeric,
  cost_price numeric,
  stock_quantity integer,
  minimum_stock integer,
  maximum_stock integer,
  weight numeric,
  length numeric,
  width numeric,
  height numeric,
  thumbnail_url text,
  gallery_images text[],
  image_count integer,
  is_featured boolean,
  is_active boolean,
  created_at timestamptz,
  updated_at timestamptz,
  created_by uuid,
  updated_by uuid,
  deleted_at timestamptz
)
language sql
stable
security definer
set search_path = pg_catalog, public, pg_temp
as $$
  select
    p.id, p.business_id, p.category_id, p.product_code, p.sku, p.barcode,
    p.product_name,
    coalesce(p.slug, lower(regexp_replace(p.product_name, '[^a-zA-Z0-9]+', '-', 'g'))),
    p.short_description, p.description, p.brand, p.model,
    p.unit_id, p.currency_id, p.selling_price, p.mrp,
    0::numeric, 0::integer, 0::integer, 0::integer,
    null::numeric, null::numeric, null::numeric, null::numeric,
    p.thumbnail_url, p.gallery_images, p.image_count,
    p.is_featured, p.is_active, p.created_at, p.updated_at,
    null::uuid, null::uuid, null::timestamptz
  from public.products p
  join public.businesses b on b.id = p.business_id
  where p.is_active = true
    and p.deleted_at is null
    and b.is_active = true
    and b.deleted_at is null
    and b.business_status = 'approved'::public.business_status
    and (
      nullif(trim(p_search), '') is null
      or p.product_name ilike '%' || trim(p_search) || '%'
      or coalesce(p.brand, '') ilike '%' || trim(p_search) || '%'
      or coalesce(p.short_description, '') ilike '%' || trim(p_search) || '%'
    )
  order by p.is_featured desc, p.created_at desc
  limit least(greatest(coalesce(p_limit, 24), 1), 100)
  offset greatest(coalesce(p_offset, 0), 0);
$$;

create or replace function public.get_public_services(
  p_search text default null,
  p_limit integer default 24,
  p_offset integer default 0
)
returns table (
  id uuid,
  business_id uuid,
  category_id uuid,
  service_code varchar,
  service_name text,
  slug text,
  short_description text,
  description text,
  duration_minutes integer,
  starting_price numeric,
  currency_id uuid,
  thumbnail_media_id uuid,
  is_featured boolean,
  is_active boolean,
  created_at timestamptz,
  updated_at timestamptz,
  created_by uuid,
  updated_by uuid,
  deleted_at timestamptz
)
language sql
stable
security definer
set search_path = pg_catalog, public, pg_temp
as $$
  select
    s.id, s.business_id, s.category_id, s.service_code, s.service_name,
    coalesce(s.slug, lower(regexp_replace(s.service_name, '[^a-zA-Z0-9]+', '-', 'g'))),
    s.short_description, s.description, s.duration_minutes, s.price,
    s.currency_id, s.thumbnail_media_id, s.is_featured, s.is_active,
    s.created_at, s.updated_at, null::uuid, null::uuid, null::timestamptz
  from public.services s
  join public.businesses b on b.id = s.business_id
  where s.is_active = true
    and s.deleted_at is null
    and b.is_active = true
    and b.deleted_at is null
    and b.business_status = 'approved'::public.business_status
    and (
      nullif(trim(p_search), '') is null
      or s.service_name ilike '%' || trim(p_search) || '%'
      or coalesce(s.short_description, '') ilike '%' || trim(p_search) || '%'
    )
  order by s.is_featured desc, s.created_at desc
  limit least(greatest(coalesce(p_limit, 24), 1), 100)
  offset greatest(coalesce(p_offset, 0), 0);
$$;

revoke all on function public.get_public_products(text, integer, integer) from public;
revoke all on function public.get_public_services(text, integer, integer) from public;
grant execute on function public.get_public_products(text, integer, integer) to anon, authenticated;
grant execute on function public.get_public_services(text, integer, integer) to anon, authenticated;

-- One-call community feed: replaces the mobile client's N+1 business/post RPC fan-out.
create or replace function public.get_public_business_feed(
  p_limit integer default 48,
  p_offset integer default 0
)
returns table (
  id uuid,
  business_id uuid,
  category_id uuid,
  post_type varchar,
  title text,
  slug text,
  short_description text,
  description text,
  start_date timestamptz,
  end_date timestamptz,
  is_featured boolean,
  is_pinned boolean,
  published_at timestamptz,
  created_at timestamptz,
  like_count integer,
  comment_count integer,
  share_count integer,
  save_count integer,
  business_name text
)
language sql
stable
security definer
set search_path = pg_catalog, public, pg_temp
as $$
  select
    bp.id, bp.business_id, bp.category_id, bp.post_type, bp.title, bp.slug,
    bp.short_description, bp.description, bp.start_date, bp.end_date,
    bp.is_featured, bp.is_pinned, bp.published_at, bp.created_at,
    bp.like_count, bp.comment_count, bp.share_count, bp.save_count,
    b.business_name
  from public.business_posts bp
  join public.businesses b on b.id = bp.business_id
  where bp.is_active = true
    and bp.deleted_at is null
    and b.is_active = true
    and b.deleted_at is null
    and b.business_status = 'approved'::public.business_status
  order by bp.is_pinned desc, bp.is_featured desc,
    bp.published_at desc nulls last, bp.created_at desc
  limit least(greatest(coalesce(p_limit, 48), 1), 100)
  offset greatest(coalesce(p_offset, 0), 0);
$$;

revoke all on function public.get_public_business_feed(integer, integer) from public;
grant execute on function public.get_public_business_feed(integer, integer) to anon, authenticated;
