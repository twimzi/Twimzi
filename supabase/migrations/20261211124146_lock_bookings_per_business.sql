-- Serialize all service bookings for a business/date before checking overlapping time.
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
  v_timezone text;
  v_local_now timestamp without time zone;
  v_hours record;
  v_booking_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;
  IF p_booking_date IS NULL THEN
    RAISE EXCEPTION 'Choose a valid booking date.';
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

  SELECT COALESCE(up.timezone, 'Asia/Kolkata')
  INTO v_timezone
  FROM public.user_preferences up
  WHERE up.profile_id = v_service.owner_profile_id
    AND up.is_active = true
    AND up.deleted_at IS NULL;

  IF v_timezone IS NULL OR NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_timezone_names tz WHERE tz.name = v_timezone
  ) THEN
    v_timezone := 'Asia/Kolkata';
  END IF;
  v_local_now := now() AT TIME ZONE v_timezone;

  IF p_booking_date < v_local_now::date
    OR (p_booking_date = v_local_now::date AND p_start_time <= v_local_now::time) THEN
    RAISE EXCEPTION 'Choose a future booking date and time.';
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

  IF v_branch_id IS NULL THEN
    RAISE EXCEPTION 'The business has no active head-office branch configured.';
  END IF;

  IF v_branch_id IS NOT NULL THEN
    SELECT bh.* INTO v_hours
    FROM public.business_hours bh
    WHERE bh.branch_id = v_branch_id
      AND bh.day_of_week = EXTRACT(ISODOW FROM p_booking_date)::smallint
      AND bh.is_active = true
      AND bh.deleted_at IS NULL
    LIMIT 1;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'The business has not configured opening hours for the selected day.';
    END IF;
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

  -- Serialize booking attempts for the same business and date so different services
  -- cannot concurrently claim overlapping time on a business without staff selection.
  PERFORM pg_advisory_xact_lock(hashtext(v_service.business_id::text), hashtext(p_booking_date::text));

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

REVOKE ALL ON FUNCTION public.create_service_booking(uuid, date, time, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.create_service_booking(uuid, date, time, text) TO authenticated;
