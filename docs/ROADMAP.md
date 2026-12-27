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
**Status: Implemented on `feat/batch-3-discovery-parity`; PR review and CI pending.**

- Align Home, Explore and Search around one search field, shared category chips, labels and unified search state.
- Use the existing global `search_all` discovery source and a single result card for business, product and service results.
- Standardize query trimming/case handling, entity filtering, result loading/empty/error/retry/clear states and pull-to-refresh.
- Reuse existing business and product detail routes. Public service detail pages are not present in the app; service results display an explicit availability notice rather than opening the owner-only service manager.
- The current `search_all` interface accepts a query and entity type, but not a category ID. Entity chips apply server-side entity filters; live category chips use the category label as a shared text query until category-ID facets exist in the already-approved backend contract. The existing app-side search use case returns no records for a blank query, so clearing filters returns the discovery prompt rather than an unfiltered cross-entity feed; enabling that feed requires a separately approved search contract change.
- Existing discovery ordering is backend relevance score; there are no pre-existing user-facing sort controls to standardize in this app slice. Keep that default rather than inventing sort semantics.
- Add deterministic/offline tests for query policy, filter retention/reset, chips, shared card, route navigation and empty/error/retry actions.
- No backend, Supabase schema/config/data or Edge Function changes are included.

## Batches 4–6 — Upcoming
**Status: Not started.** Their detailed scope remains to be scheduled from the approved project roadmap; no implementation is included in Batch 3.

## Release verification
- Run Flutter analysis, all Flutter tests and Android debug APK build for each PR.
- Review GitHub Actions checks on each batch PR.
- Do not merge any batch PR until explicitly approved.
