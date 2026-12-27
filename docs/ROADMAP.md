# Twimzi mobile roadmap

## Batch 1 — Brand, routing and product hubs
**Status: Implemented on `feat/batch-1-brand-hubs-router`; awaiting PR CI and review.**

- Apply the purple + cyan on navy brand palette through the shared Material theme.
- Keep debug banner disabled and router diagnostics disabled by default; use a stable error screen and unknown-route fallback.
- Add Explore, B2B, Blog & News, About and Legal hub destinations in the existing GoRouter setup.
- Reuse current businesses, products, services, offers, community and support destinations. Keep editorial/backend-dependent content explicitly empty rather than inventing records or API calls.
- Centralize route paths, brand tokens and hub labels/metadata.
- Add tests for theme tokens, default debug behavior, route fallback and hub navigation/presence.

## Batch 2 — Five-tab shell and authentication guard
**Status: Planned; not implemented.**

- Introduce the agreed five-tab application shell using the existing navigation architecture and destinations.
- Add an authentication guard that preserves intended destinations, separates public and signed-in routes, and handles expired sessions consistently.
- Add route-guard and tab-navigation tests.
- Validate signed-in and signed-out flows on Android before considering this batch complete.

## Batch 2 — Five-tab shell and authentication guard
**Status: Implemented on `feat/batch-2-five-tab-auth-guard`; awaiting PR CI and review.**

- Reworks the app shell to five destinations: Home, Explore, Community, Products and Profile.
- Connects tab selection to the existing GoRouter paths and reuses existing screen implementations.
- Adds a route-level auth redirect: guests are sent to Login with a preserved return path; unverified accounts are sent to Email Verification; verified accounts are directed to Home after sign-in.
- Updates splash routing so a session without verified email does not enter authenticated app routes.
- Adds tests for public/private route access, preserved destination redirects and five-tab destinations.

## Release verification
- Run Flutter analysis, all Flutter tests and Android debug APK build.
- Review GitHub Actions checks on each batch PR.
- Do not merge either batch until explicitly approved.
