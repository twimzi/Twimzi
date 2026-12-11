-- Authenticated service booking workflows. Direct table access stays closed by RLS.
CREATE OR REPLACE FUNCTION public.create_service_booking(
  p_service_id uuid,
  p_booking_date date,
  p_start_time time,
  p_notes text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_service record;
  v_branch_id uuid;
  v_end_time time;
  v_hours record;
  v_booking_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;
  IF p_booking_date IS NULL OR p_booking_date < CURRENT_DATE THEN
    RAISE EXCEPTION 'Choose a valid future booking date.';
  END IF;
  IF p_start_time IS NULL THEN
    RAISE EXCEPTION 'Choose a booking start time.';
  END IF;

  SELECT s.id, s.business_id, s.service_name, s.price, s.duration_minutes,
         b.business_status, b.is_active, b.deleted_at, b.owner_profile_id
  INTO v_service
  FROM public.services s
  JOIN public.businesses b ON b.id = s.business_id
  WHERE s.id = p_service_id
    AND s.is_active = true
    AND s.deleted_at IS NULL
    AND b.is_active = true
    AND b.deleted_at IS NULL
    AND b.business_status = 'approved'::public.business_status;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'This service is not available for booking.';
  END IF;
  IF v_service.owner_profile_id = v_user_id THEN
    RAISE EXCEPTION 'You cannot book your own business service.';
  END IF;

  v_end_time := p_start_time + make_interval(mins => GREATEST(COALESCE(v_service.duration_minutes, 60), 15));
  IF v_end_time <= p_start_time THEN
    RAISE EXCEPTION 'This service duration cannot cross midnight. Choose an earlier time.';
  END IF;

  SELECT br.id INTO v_branch_id
  FROM public.business_branches br
  WHERE br.business_id = v_service.business_id
    AND br.is_head_office = true
    AND br.is_active = true
    AND br.deleted_at IS NULL
  ORDER BY br.created_at
  LIMIT 1;

  IF v_branch_id IS NOT NULL THEN
    SELECT bh.* INTO v_hours
    FROM public.business_hours bh
    WHERE bh.branch_id = v_branch_id
      AND bh.day_of_week = EXTRACT(ISODOW FROM p_booking_date)::smallint
      AND bh.is_active = true
      AND bh.deleted_at IS NULL
    LIMIT 1;

    IF FOUND THEN
      IF v_hours.is_closed THEN
        RAISE EXCEPTION 'The business is closed on the selected day.';
      END IF;
      IF NOT v_hours.is_24_hours AND (
        (v_hours.opening_time IS NOT NULL AND p_start_time < v_hours.opening_time)
        OR (v_hours.closing_time IS NOT NULL AND v_end_time > v_hours.closing_time)
      ) THEN
        RAISE EXCEPTION 'The selected time is outside business opening hours.';
      END IF;
      IF v_hours.break_start_time IS NOT NULL AND v_hours.break_end_time IS NOT NULL
        AND p_start_time < v_hours.break_end_time
        AND v_end_time > v_hours.break_start_time THEN
        RAISE EXCEPTION 'The selected time overlaps the business break.';
      END IF;
    END IF;
  END IF;

  -- Serialize booking attempts for the same service and date to prevent
  -- two concurrent customers from claiming the same time slot.
  PERFORM pg_advisory_xact_lock(hashtext(p_service_id::text), hashtext(p_booking_date::text));

  IF EXISTS (
    SELECT 1 FROM public.bookings bk
    WHERE bk.service_id = p_service_id
      AND bk.booking_date = p_booking_date
      AND bk.booking_status IN ('pending', 'confirmed')
      AND bk.start_time < v_end_time
      AND bk.end_time > p_start_time
  ) THEN
    RAISE EXCEPTION 'This time slot is already requested or booked. Choose another time.';
  END IF;

  INSERT INTO public.bookings(
    booking_number, service_id, customer_profile_id, business_id,
    booking_date, start_time, end_time, booking_status, amount, notes,
    created_at, updated_at
  )
  VALUES (
    'BK-' || to_char(now(), 'YYYYMMDDHH24MISS') || '-' || upper(substr(gen_random_uuid()::text, 1, 8)),
    p_service_id, v_user_id, v_service.business_id,
    p_booking_date, p_start_time, v_end_time, 'pending',
    COALESCE(v_service.price, 0), NULLIF(trim(p_notes), ''),
    now(), now()
  )
  RETURNING id INTO v_booking_id;

  INSERT INTO public.notifications(
    recipient_profile_id, notification_type, title, message,
    reference_type, reference_id, entity_type, entity_id,
    action_type, action_value, metadata
  )
  VALUES (
    v_service.owner_profile_id,
    'booking_request',
    'New service booking',
    'A customer requested ' || v_service.service_name || '.',
    'booking', v_booking_id, 'booking', v_booking_id,
    'open_booking', v_booking_id::text,
    jsonb_build_object('business_id', v_service.business_id, 'service_id', p_service_id)
  );

  RETURN v_booking_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_my_service_bookings(
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id uuid, booking_number text, service_id uuid, business_id uuid,
  booking_date date, start_time time, end_time time, booking_status text,
  amount numeric, notes text, service_name text, business_name text
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
  SELECT bk.id, bk.booking_number::text, bk.service_id, bk.business_id,
         bk.booking_date, bk.start_time, bk.end_time, bk.booking_status::text,
         bk.amount, bk.notes, s.service_name, b.business_name
  FROM public.bookings bk
  LEFT JOIN public.services s ON s.id = bk.service_id
  LEFT JOIN public.businesses b ON b.id = bk.business_id
  WHERE auth.uid() IS NOT NULL
    AND bk.customer_profile_id = auth.uid()
  ORDER BY bk.booking_date DESC, bk.start_time DESC
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 100)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
$function$;

CREATE OR REPLACE FUNCTION public.get_business_service_bookings(
  p_business_id uuid,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id uuid, booking_number text, service_id uuid, customer_profile_id uuid,
  booking_date date, start_time time, end_time time, booking_status text,
  amount numeric, notes text, service_name text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
BEGIN
  IF auth.uid() IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.businesses b
    WHERE b.id = p_business_id AND b.owner_profile_id = auth.uid()
  ) THEN
    RAISE EXCEPTION 'Business not found or access denied.';
  END IF;

  RETURN QUERY
  SELECT bk.id, bk.booking_number::text, bk.service_id, bk.customer_profile_id,
         bk.booking_date, bk.start_time, bk.end_time, bk.booking_status::text,
         bk.amount, bk.notes, s.service_name
  FROM public.bookings bk
  LEFT JOIN public.services s ON s.id = bk.service_id
  WHERE bk.business_id = p_business_id
  ORDER BY bk.booking_date DESC, bk.start_time DESC
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 100)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_business_booking_status(
  p_booking_id uuid,
  p_status text
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_customer_id uuid;
  v_service_name text;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Authentication required.'; END IF;
  IF p_status NOT IN ('confirmed', 'cancelled', 'completed') THEN
    RAISE EXCEPTION 'Invalid booking status.';
  END IF;
  UPDATE public.bookings bk
  SET booking_status = p_status, updated_at = now()
  FROM public.businesses b
  WHERE bk.id = p_booking_id
    AND b.id = bk.business_id
    AND b.owner_profile_id = auth.uid()
  RETURNING bk.customer_profile_id INTO v_customer_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Booking not found or access denied.'; END IF;

  SELECT s.service_name INTO v_service_name
  FROM public.bookings bk
  LEFT JOIN public.services s ON s.id = bk.service_id
  WHERE bk.id = p_booking_id;

  INSERT INTO public.notifications(
    recipient_profile_id, notification_type, title, message,
    reference_type, reference_id, entity_type, entity_id,
    action_type, action_value, metadata
  )
  VALUES (
    v_customer_id,
    'booking_status',
    'Booking ' || initcap(p_status),
    'Your service booking has been ' || p_status || '.',
    'booking', p_booking_id, 'booking', p_booking_id,
    'open_booking', p_booking_id::text,
    jsonb_build_object('service_name', v_service_name, 'status', p_status)
  );
  RETURN true;
END;
$function$;

CREATE OR REPLACE FUNCTION public.cancel_my_service_booking(p_booking_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_business_id uuid;
  v_service_id uuid;
  v_owner_id uuid;
  v_service_name text;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Authentication required.'; END IF;
  UPDATE public.bookings
  SET booking_status = 'cancelled', updated_at = now()
  WHERE id = p_booking_id
    AND customer_profile_id = auth.uid()
    AND booking_status = 'pending'
  RETURNING business_id, service_id INTO v_business_id, v_service_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Only your pending bookings can be cancelled.'; END IF;

  SELECT owner_profile_id INTO v_owner_id FROM public.businesses WHERE id = v_business_id;
  SELECT service_name INTO v_service_name FROM public.services WHERE id = v_service_id;
  INSERT INTO public.notifications(
    recipient_profile_id, notification_type, title, message,
    reference_type, reference_id, entity_type, entity_id,
    action_type, action_value, metadata
  )
  VALUES (
    v_owner_id,
    'booking_cancelled',
    'Booking cancelled',
    'A customer cancelled a booking for ' || COALESCE(v_service_name, 'a service') || '.',
    'booking', p_booking_id, 'booking', p_booking_id,
    'open_booking', p_booking_id::text,
    jsonb_build_object('business_id', v_business_id, 'service_id', v_service_id)
  );
  RETURN true;
END;
$function$;

REVOKE ALL ON FUNCTION public.create_service_booking(uuid, date, time, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_my_service_bookings(integer, integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_business_service_bookings(uuid, integer, integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.update_business_booking_status(uuid, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.cancel_my_service_booking(uuid) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.create_service_booking(uuid, date, time, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_my_service_bookings(integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_business_service_bookings(uuid, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_business_booking_status(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.cancel_my_service_booking(uuid) TO authenticated;
