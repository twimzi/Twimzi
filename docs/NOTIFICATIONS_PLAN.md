# Twimzi Notifications — Free-tier app and integration plan

Owner: **Ravinder Singh Channay**

## Existing app-side notifications (implemented contract only)

The mobile app already has an in-app notifications feed reading the existing `notifications` table fields:
- `id`, `notification_type`, `title`, `message`, `is_read`, `created_at`
- `reference_type`, `reference_id`, `image_url`, `priority`
- Single notification mark-as-read and mark-all-as-read updates.
- Pull-to-refresh, signed-out state, empty state and retry on fetch failure.

This remains the free baseline. No local notification library is installed in `pubspec.yaml`; no new dependency is added. No preferences table/storage provider is present, so this batch adds no notification preference toggles.

## Free push option — Firebase Cloud Messaging (FCM)

FCM is a potential no-cost transport option subject to Firebase project configuration, platform support and current Firebase terms/limits. The app repository does not prove that production FCM/APNs registration, token storage or server-side delivery has been configured. No push-delivery claim should be made until the approvals and implementation below are complete.

### Required approvals from Ravinder Singh Channay
1. Confirm/authorize the Firebase project and Android/iOS app registrations for Twimzi.
2. Approve exact notification event types and payload keys; do not send phone, email, OTP, private chat text or sensitive profile data in payloads.
3. Approve device token persistence, ownership, rotation, deletion on logout/account deletion and access control.
4. Approve server-side dispatch architecture and triggers for each event. This may involve backend/Edge Function changes, which are expressly outside Batch 6 and require separate authorization.
5. Approve permission rationale, prompt timing, opt-out controls and privacy policy disclosure before runtime prompts are added.
6. Authorize platform testing, delivery monitoring and failure/retry behavior.

### Proposed staged rollout after separate approval
- Stage A: keep in-app notification feed as source of truth.
- Stage B: add FCM device registration/token lifecycle only after the app and backend contract is approved.
- Stage C: send non-sensitive event notifications from approved server-side triggers.
- Stage D: deep-link to existing approved app routes; safely handle deleted or unauthorized targets.
- Stage E: optional local display of remote notifications only if package/platform implementation is separately approved and fully tested.

## Current capability constants
See `lib/core/constants/notification_plan.dart`. The flags deliberately keep FCM and local notification capability false until verified.

No paid messaging service, account, backend endpoint, schema, data, or Edge Function is created or changed by this plan.
