-- Public-safe search for mobile discovery. The legacy search_all function remains unchanged.
CREATE OR REPLACE FUNCTION public.get_public_search_results(
  p_search_text text,
  p_entity_type text DEFAULT 'all',
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0,
  p_category_id uuid DEFAULT NULL
)
RETURNS TABLE(
  id uuid,
  entity_type text,
  title text,
  subtitle text,
  business_id uuid,
  thumbnail text,
  rating numeric,
  featured boolean,
  score real
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
  WITH query_data AS (
    SELECT websearch_to_tsquery('simple', NULLIF(trim(p_search_text), '')) AS tsq
  ),
  results AS (
    SELECT
      b.id,
      'business'::text AS entity_type,
      b.business_name AS title,
      COALESCE(bt.name, b.business_type, '') AS subtitle,
      b.id AS business_id,
      NULL::text AS thumbnail,
      COALESCE(b.average_rating, 0)::numeric AS rating,
      COALESCE(b.is_featured, false) AS featured,
      ts_rank(b.search_vector, q.tsq)::real AS score
    FROM public.businesses b
    CROSS JOIN query_data q
    LEFT JOIN public.business_types bt ON bt.id = b.business_type_id
    WHERE p_entity_type IN ('all', 'business')
      AND b.is_active = true
      AND b.deleted_at IS NULL
      AND b.business_status = 'approved'::public.business_status
      AND q.tsq IS NOT NULL
      AND b.search_vector @@ q.tsq
      AND (
        p_category_id IS NULL OR EXISTS (
          SELECT 1 FROM public.business_categories bc
          WHERE bc.business_id = b.id
            AND bc.category_id = p_category_id
            AND bc.is_active = true
        )
      )

    UNION ALL

    SELECT
      p.id,
      'product'::text,
      p.product_name,
      b.business_name,
      p.business_id,
      p.thumbnail_url,
      COALESCE(b.average_rating, 0)::numeric,
      COALESCE(b.is_featured, false),
      ts_rank(p.search_vector, q.tsq)::real
    FROM public.products p
    JOIN public.businesses b ON b.id = p.business_id
    CROSS JOIN query_data q
    WHERE p_entity_type IN ('all', 'product')
      AND p.is_active = true
      AND p.deleted_at IS NULL
      AND b.is_active = true
      AND b.deleted_at IS NULL
      AND b.business_status = 'approved'::public.business_status
      AND q.tsq IS NOT NULL
      AND p.search_vector @@ q.tsq
      AND (p_category_id IS NULL OR p.category_id = p_category_id)

    UNION ALL

    SELECT
      s.id,
      'service'::text,
      s.service_name,
      b.business_name,
      s.business_id,
      NULL::text,
      COALESCE(b.average_rating, 0)::numeric,
      COALESCE(b.is_featured, false),
      ts_rank(s.search_vector, q.tsq)::real
    FROM public.services s
    JOIN public.businesses b ON b.id = s.business_id
    CROSS JOIN query_data q
    WHERE p_entity_type IN ('all', 'service')
      AND s.is_active = true
      AND s.deleted_at IS NULL
      AND b.is_active = true
      AND b.deleted_at IS NULL
      AND b.business_status = 'approved'::public.business_status
      AND q.tsq IS NOT NULL
      AND s.search_vector @@ q.tsq
      AND (p_category_id IS NULL OR s.category_id = p_category_id)
  )
  SELECT r.id, r.entity_type, r.title, r.subtitle, r.business_id,
         r.thumbnail, r.rating, r.featured, r.score
  FROM results r
  ORDER BY r.featured DESC, r.score DESC, r.title
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 20), 1), 100)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
$function$;

REVOKE ALL ON FUNCTION public.get_public_search_results(text, text, integer, integer, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_public_search_results(text, text, integer, integer, uuid) TO anon, authenticated;
