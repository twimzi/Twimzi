# Twimzi mobile roadmap

## Batch 1 — Brand, routing and product hubs
**Status: Implemented; PR #15 open and not merged. CI passed.**

- Apply the purple + cyan on navy brand palette through the shared Material theme.
- Keep the debug banner disabled and router diagnostics disabled by default; use a stable error screen and unknown-route fallback.
- Add Explore, B2B, Blog & News, About and Legal hub destinations in the existing GoRouter setup.
- Reuse current businesses, products, services, offers, community and support destinations. Keep editorial/backend-dependent content explicitly empty rather than inventing records or API calls.
- Centralize route paths, brand tokens and hub labels/metadata.
- Add tests for theme tokens, dark appearance, route fallback and hub navigation/presence.

## Batch 2 — Five-tab shell and authentication guard
**Status: Implemented on `feat/batch-2-five-tab-auth-guard`; PR #16 open and awaiting final Android CI completion/review.**

- Reuse the five destinations from the existing mobile navigation pattern: Home, Explore, Create, Community and Business.
- Connect navigable tabs to the existing GoRouter paths and reuse existing screen implementations; Create opens the existing create-action sheet.
- Add an authentication guard that preserves intended destinations, routes unverified sessions to Email Verification, and protects authenticated app routes.
- Share the Riverpod provider container between the app widget tree and router refresh listener.
- Add route-guard and five-tab configuration tests.
- Complete the Android debug APK and signed-in/signed-out device verification before merging.

## Release verification
- Run Flutter analysis, all Flutter tests and Android debug APK build for each PR.
- Review GitHub Actions checks on each batch PR.
- Do not merge either batch until explicitly approved.
