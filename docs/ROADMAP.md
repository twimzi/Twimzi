# Twimzi mobile roadmap

## Batch 1 — Brand, routing and product hubs
**Status: Merged into `main` (merge commit `8b657ca`).**

- Apply the purple + cyan on navy brand palette through the shared Material theme.
- Keep debug banner disabled and router diagnostics disabled by default; use a stable error screen and unknown-route fallback.
- Add Explore, B2B, Blog & News, About and Legal hub destinations.
- Centralize route paths, brand tokens and hub metadata.
- Add tests for theme tokens, debug defaults, route fallback and hub navigation.

## Batch 2 — Five-tab shell and authentication guard
**Status: Merged into `main` (merge commit `f278ce8`).**

- Use the existing five navigation destinations: Home, Explore, Create, Community and Business.
- Add route-level auth redirects, preserved return destinations and email-verification handling.
- Share the app Riverpod container with the router refresh listener.
- Add route-guard and five-tab configuration tests.

## Batch 3 — Discovery parity
**Status: Merged into `main` (merge commit `82f9d53`).**

- Align Home, Explore and Search around one search field, shared category chips, labels and unified search state.
- Use the existing global `search_all` discovery source and a single result card for business, product and service results.
- Standardize query trimming/case handling, entity filtering, result loading/empty/error/retry/clear states and pull-to-refresh.
- Reuse existing business and product detail routes. Public service detail pages are not present in the app; service results display an explicit availability notice rather than opening the owner-only service manager.
- The current `search_all` interface accepts a query and entity type, but not a category ID. Entity chips apply server-side entity filters; live category chips use the category label as a shared text query until category-ID facets exist in the already-approved backend contract. The existing app-side search use case returns no records for a blank query, so clearing filters returns the discovery prompt rather than an unfiltered cross-entity feed; enabling that feed requires a separately approved search contract change.
- Existing discovery ordering is backend relevance score; there are no pre-existing user-facing sort controls to standardize in this app slice. Keep that default rather than inventing sort semantics.
- Add deterministic/offline tests for query policy, filter retention/reset, chips, shared card, route navigation and empty/error/retry actions.
- No backend, Supabase schema/config/data or Edge Function changes are included.

## Batch 4 — Owner dashboard parity
**Status: Merged into `main` (merge commit `df9d21a`).**

- Centralize owner dashboard, owner products, business dashboard, business edit/products and services route paths.
- Add shared owner landing entry points from Business, Profile and Home.
- Reuse owned-business, per-business product and owner-service providers; do not add backend calls.
- Standardize loading, empty, error/retry and refresh states while preserving existing create/edit/delete actions.
- Leads/enquiries and consolidated analytics are not exposed through the current app repositories; the app must not fabricate metrics.
- No backend, Supabase project/config/data/schema or Edge Function changes.

## Batch 5 — Social, chat, leads and viral share
**Status: Merged into `main` (merge commit `e9b6db2`).**

- Reuse existing favourite and business-follow repositories for supported business/product save and follow actions with optimistic UI and rollback.
- Add reusable share text templates using existing app routes only, plus copy-to-clipboard fallback. No public host is assumed because no share/deep-link domain or share package is configured.
- Add shared contact entry points for existing phone, email, website and message inbox actions.
- Expose Chat, Saved and Notifications entry points from Profile, Home drawer and owner dashboard while preserving the approved five primary tabs.
- Existing chat inbox and thread send/stream behavior remains the source for messages; unread badges are not added because the current inbox code does not calculate unread message counts from participant read markers.
- Existing app does not expose post-like/comment writes, public review submission, a leads/enquiries repository or a dedicated owner leads inbox. These remain explicit gaps requiring a separate app/backend contract approval; no fabricated counters or actions are added.
- No backend, Supabase project/config/data/schema/RPC/migration or Edge Function changes.

## Batch 6 — Content, legal, i18n and store readiness
**Status: In progress on `feat/batch-6-content-legal-i18n-store-readiness`; PR and CI pending.**

- Audit and refine Explore, B2B, Blog & News, About and Legal. Blog & News remains an explicit editorial empty state until an approved feed/content source exists; do not show sample articles.
- Add a Legal hub with Privacy, Terms, Refund, Community Guidelines and Grievance entries. No approved policy text/URL or grievance officer details exist in this app repository, so each is marked pending owner/counsel review and routes to existing Help & Support rather than inventing legal claims.
- Add English-first app string catalogue with deterministic English fallback and key parity helpers. No existing ARB/localization framework or approved Hindi/Punjabi translation files exist; locale persistence and unreviewed translations are not invented.
- Add Settings app version/build display from the existing `package_info_plus` dependency and correct Android launcher label to `Twimzi`; retain existing icon/splash assets and document required device/store validation.
- Existing in-app notification feed remains the supported implementation. No local-notification package or preference persistence exists; FCM setup and any server trigger/token contract require separate owner approval and backend scope approval.
- Add `docs/TESTING_CHECKLIST.md` with end-to-end steps for Batches 1–6; add store readiness and notification plan documents; no store account, paid service, signing key or submission is created.
- Add deterministic offline tests for content hubs, legal route/policy availability, localization key/fallback behavior and free notification capability flags.
- No backend, Supabase project/config/data/schema/RPC/migration or Edge Function changes.

### Remaining approval gates
- Ravinder Singh Channay and legal counsel must supply/approve canonical Privacy, Terms, Refund, Community Guidelines and Grievance content/URLs.
- Ravinder Singh Channay must approve translations and locale requirements before adding Hindi/Punjabi strings.
- Production signing configuration/key custody, merged-manifest permissions, Play Data safety and store listing assets require separate release approval.
- FCM requires Firebase app registration, token lifecycle/payload/event approval and authorized server-side delivery contract. Local notification dependencies/preferences require separate product approval.
- Missing post likes/comments, public reviews, leads inbox, public service detail/share URLs and unread counts remain documented app/backend capability gaps from earlier batches.

## Release verification
- Run Flutter analysis, all Flutter tests and Android debug APK build for each PR.
- Review GitHub Actions checks on each batch PR.
- Do not merge any batch PR until explicitly approved.
