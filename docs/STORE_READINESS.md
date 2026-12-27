# Twimzi Android Store Readiness — App-side checklist

Owner: **Ravinder Singh Channay**

This is a preparation document only. No store submission, account creation, paid service, signing-key generation or deployment is included.

## App metadata audit

| Item | Current finding | Required action | Status |
|---|---|---|---|
| Android application ID | `com.twimzi.app` | Confirm package ownership/availability before publishing | Owner approval |
| App label | `Twimzi` (updated) | Verify launcher label on physical devices | Candidate |
| Launcher icon | Existing mipmap density assets present | Check foreground/background, adaptive icon, round icon and Play icon exports at current Play dimensions | Review |
| Splash | Existing Flutter animated logo and Android launch drawable/styles | Verify brand mark, launch transition and dark/light system modes on devices | Review |
| Version | `pubspec.yaml` `1.0.0+1`; Gradle reads Flutter versionName/versionCode | Increase version/build for every release candidate using the single pubspec source | Before release |
| Target/min SDK | Flutter-managed `flutter.minSdkVersion` / `flutter.targetSdkVersion` | Confirm values against Play requirements and SDK support at submission time | Verify |
| Release signing | Current Gradle release build uses debug signing config | Replace with a protected production signing configuration in the authorized release environment; never commit signing keys/passwords | **Blocker** |
| Permissions | Main manifest declares no runtime notification/location/media permission directly; plugins may contribute merged manifest entries | Inspect merged release manifest and request only required permissions with user-facing rationale | Verify |
| Data safety | Not declared in app source | Complete Play Data safety declaration from actual SDK/data-flow audit and approved privacy notice | **Blocker** |

## Permission rationale and privacy review

- Audit merged manifest from the release variant, not only `src/main/AndroidManifest.xml`.
- Identify camera/gallery/media permissions introduced by image picker and whether Android Photo Picker limits scope.
- Identify network, notification, location and other permissions from merged manifests/plugins; record why each is needed.
- Do not request notification permission until push delivery is approved/configured and the user understands its purpose.
- Confirm account deletion, support/contact and retention behavior against actual deployed capabilities.
- No permission or SDK data disclosure may exceed the actual app behavior and approved policy.

## Store listing draft (factual feature scope; subject to owner/legal review)

**Title (draft):** Twimzi — Local Business Discovery

**Short description (draft):** Discover local businesses, products, services and offers. Connect with businesses and manage your business presence.

**Full description (draft):**

Twimzi brings local business discovery and business tools together in one mobile app.

Discover businesses, products, services and offers. Search by keyword and explore business listings. Save businesses and products, follow businesses, and view business contact information.

Connect through the in-app messages area where a conversation is available. Share business, product and profile information using the app’s available share text and copy-link fallback. Browse community updates and notifications.

Business owners can access their business dashboard and manage the business information, products and services currently supported in the app.

Feature availability depends on the business profile and the app capabilities enabled for your account. Some areas, including editorial news feeds, public service detail pages, lead management, and post engagement features, are not currently available in the mobile app.

**Keywords (draft):** local business, business directory, business discovery, products, services, offers, B2B, small business, MSME, business profile

All claims, title, short/full description and keywords require review by Ravinder Singh Channay before store use.

## Screenshots and feature graphic checklist

- [ ] Phone screenshots captured from the final signed release candidate (not mockups).
- [ ] Home/discovery: live listings only; no demo records.
- [ ] Business detail: actual verified/available fields; redact personal test data.
- [ ] Product detail and save action.
- [ ] Community feed with published data only.
- [ ] Owner dashboard with real metrics only.
- [ ] Messages/notifications with test accounts and non-sensitive sample content.
- [ ] Legal hub screenshot only after policy links/content are approved, or show pending screen only in internal test.
- [ ] Feature graphic uses approved Twimzi artwork and current Play dimensions.
- [ ] All images reviewed for PII, test phone numbers, emails, OTPs and private messages.

## Internal testing track checklist

- [ ] Google Play developer account and app registration are owned/authorized by Ravinder Singh Channay (not created by this task).
- [ ] Package name `com.twimzi.app` confirmed.
- [ ] Production upload key generated and stored outside Git in approved secure custody.
- [ ] App signing configuration set in release environment; validate signed AAB.
- [ ] Privacy policy URL and Data safety declarations approved.
- [ ] App access/test credentials and reviewer instructions prepared without sharing production credentials.
- [ ] Internal testers and countries configured.
- [ ] Test install, first launch, login, upgrade and feedback verified.
- [ ] No production rollout is selected until written approval.

## Release blockers

1. Legal owner/counsel approval and canonical policy URLs/text (Privacy, Terms, Refund, Community Guidelines, Grievance).
2. Production signing configuration and secure signing-key custody.
3. Final merged-manifest permission review and Play Data safety declarations.
4. Approved store listing assets and screenshots.
5. App package/version/target SDK and current Play Console requirement re-check immediately before submission.
6. Internal test verification and explicit release authorization.

No paid services, store accounts, signing keys, credentials or app submission were created by this work.
