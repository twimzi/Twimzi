# Twimzi FCM push delivery

The Android app now registers its FCM token in `public.device_tokens`, and the database queues eligible notifications in `public.push_queue`.

## Required Supabase Edge Function secret

Set `FIREBASE_SERVICE_ACCOUNT_JSON` to the full JSON key for a Firebase service account with the Firebase Cloud Messaging API enabled. Do not commit this key to GitHub.

The function also requires the standard Supabase Edge Function environment variables:
- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`

## Deploy

Deploy the `process-push-queue` Edge Function after setting the secret. Keep JWT verification enabled. Invoke it with the Supabase service-role key as the bearer token.

## Schedule

Configure a Supabase Cron job to POST to:

`https://<project-ref>.supabase.co/functions/v1/process-push-queue`

Run it once per minute with the service-role key stored in Supabase Vault/Cron secrets, not in the repository or mobile app.

The worker retries transient failures up to five attempts and disables tokens reported by FCM as unregistered/invalid. Notifications remain available in the in-app notification centre if push permission is denied or no device token exists.
