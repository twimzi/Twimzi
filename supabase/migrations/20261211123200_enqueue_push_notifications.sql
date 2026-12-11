-- Queue push delivery only for users who have enabled push notifications.
CREATE OR REPLACE FUNCTION public.enqueue_notification_for_push()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
BEGIN
  IF NEW.deleted_at IS NULL
    AND COALESCE((
      SELECT up.receive_push_notifications
      FROM public.user_preferences up
      WHERE up.profile_id = NEW.recipient_profile_id
        AND up.is_active = true
        AND up.deleted_at IS NULL
      LIMIT 1
    ), true) = true
  THEN
    INSERT INTO public.push_queue(
      profile_id, notification_id, scheduled_at, status, retry_count, created_at
    )
    VALUES (
      NEW.recipient_profile_id, NEW.id, now(), 'pending', 0, now()
    );
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_enqueue_notification_for_push ON public.notifications;
CREATE TRIGGER trg_enqueue_notification_for_push
AFTER INSERT ON public.notifications
FOR EACH ROW
EXECUTE FUNCTION public.enqueue_notification_for_push();
