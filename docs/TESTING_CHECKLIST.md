# Twimzi Mobile — Full Testing Checklist (Batches 1–6)

Owner/reviewer: **Ravinder Singh Channay**

Mark each row Pass/Fail/Blocked and record build/device/date in the Notes column. Run against a clean install and an upgrade install.

| ID | Area | Steps | Expected result | Pass/Fail | Notes |
|---|---|---|---|---|---|
| T01 | Install/launch | Install debug build on a supported Android device and launch | App starts without crash and shows approved splash/first-run flow | ☐ | |
| T02 | Splash/onboarding | Complete first launch, close/reopen app | Onboarding is not repeated unexpectedly; existing session routing is respected | ☐ | |
| T03 | Authentication guard | Open a protected route signed out | Login route retains the original destination in the return parameter | ☐ | |
| T04 | Authentication guard | Sign in and return from login | Requested route is restored after successful auth | ☐ | |
| T05 | Authentication guard | Use unverified account | Email-verification route is shown until verified | ☐ | |
| T06 | Five-tab shell | Tap Home, Explore, Create, Community and Business | Correct destination/action opens; five approved tabs remain in order | ☐ | |
| T07 | Discovery/search | Search businesses, products and services with varied case/spacing | Query is trimmed, correct entity filter applies, shared cards render | ☐ | |
| T08 | Discovery/search | Test no results, API error, retry, clear and pull-to-refresh | No crash; each state has actionable feedback; stale results are not shown as current | ☐ | |
| T09 | Discovery navigation | Open business/product/service search results | Business/product detail opens; unsupported public service detail shows explicit availability notice | ☐ | |
| T10 | Owner dashboard | Sign in as owner and non-owner | Owned-business summaries or create-business state is correct; no fake metrics | ☐ | |
| T11 | Owner dashboard | Simulate offline/error and retry; pull to refresh | Retry/refresh works and state recovers | ☐ | |
| T12 | Social | Save/unsave supported business/product; follow/unfollow business | Existing repository updates once; UI rolls back and reports failure if request fails | ☐ | |
| T13 | Social | Repeat action signed out | Login opens with current destination preserved | ☐ | |
| T14 | Community | Load posts/stories, create an allowed post and inspect empty/error states | Only persisted data appears; missing like/comment/review actions are not simulated | ☐ | |
| T15 | Chat | Open Messages with no conversations, with conversations, and offline | Empty/loading/error/retry states are clear | ☐ | |
| T16 | Chat | Open thread, send text, simulate send/stream failure | Message send loading/error behavior is clear; retry is available for stream failure | ☐ | |
| T17 | Leads/contact | Open business contact actions | Existing phone/email/website/chat destinations work; no fake owner lead inbox appears | ☐ | |
| T18 | Share | Share business/product/profile/post/service text and copy to clipboard | Correct known in-app route is copied; no invented public host is emitted | ☐ | |
| T19 | Content hubs | Open Explore, B2B, Blog & News and About | Live discovery routes work; Blog & News shows editorial empty state until real feed content exists | ☐ | |
| T20 | Legal | Open Legal from Profile, Settings and auth registration links | All entries reach Legal hub; unavailable policies are clearly marked; support route works | ☐ | |
| T21 | Legal | Review approved policy URLs/text once supplied | Canonical approved documents open; no placeholder remains before public release | ☐ | |
| T22 | i18n | Resolve every AppStrings key using English | English key set is complete and produces non-empty text | ☐ | |
| T23 | i18n | Request unknown locale and unknown key | Deterministic English fallback/key fallback occurs without crash | ☐ | |
| T24 | i18n | Inspect Hindi/Punjabi coverage when human translations are supplied | Every English key has a reviewed translation; untranslated keys are tracked, never machine-filled | ☐ | |
| T25 | Notifications | Load notifications signed in/signed out, mark one/all read, refresh | Existing in-app feed behaves correctly and does not invent unread totals | ☐ | |
| T26 | Notifications | Inspect push/local settings | No local notification or FCM delivery is assumed enabled without platform/backend approvals | ☐ | |
| T27 | Offline/error/empty | Toggle airplane mode across Home, Explore, Chat, Notifications, Profile and Settings | Loading/error/empty/retry states are consistent; app remains usable | ☐ | |
| T28 | Accessibility | TalkBack through tabs, lists, forms, contact/share actions and legal links | Controls have meaningful labels, focus order and adequate touch targets | ☐ | |
| T29 | Accessibility | Increase Android font size/display size and enable high contrast | Text remains readable; no critical overflow/cut-off | ☐ | |
| T30 | Performance | Cold/warm launch; scroll long lists; search rapidly; open image-rich cards | No severe jank, unbounded loading or repeated API calls | ☐ | |
| T31 | Android screen sizes | Test compact phone, common 6–6.7 inch phone, large display/tablet and landscape where supported | Layout remains usable; no clipped actions or overflow | ☐ | |
| T32 | Android OS | Test minimum supported Android API and current target Android versions | Permissions, app lifecycle and navigation behave correctly | ☐ | |
| T33 | Upgrade/install | Install previous build, retain app data, upgrade to candidate build | App opens and existing data/session behavior remains valid | ☐ | |
| T34 | Release build | Build release variant using approved production signing configuration | Reproducible release APK/AAB; no debug signing; no embedded secrets | ☐ | |
| T35 | Privacy/data safety | Compare data collection, SDK behavior, permissions and privacy notice against actual release build | Play Data safety and privacy disclosures accurately reflect observed behavior and approved policy | ☐ | |
| T36 | Store assets | Inspect icon, splash, screenshots, feature graphic, listing copy and contact/policy metadata | All assets meet current Play requirements; factual content approved by owner | ☐ | |
| T37 | Internal testing | Upload approved signed AAB to internal testing track and invite testers | Install/update/feedback flow works for test cohort; no production rollout | ☐ | |
| T38 | Final sign-off | Review all blocked items and CI results | Ravinder Singh Channay explicitly approves legal, release signing, store declarations and rollout separately | ☐ | |

## CI gate required for each final candidate
- [ ] Flutter analyze passes.
- [ ] Complete Flutter test suite passes.
- [ ] Android Dart analysis and Flutter tests pass.
- [ ] Android debug APK builds successfully.
- [ ] APK artifact upload is present and downloadable.
- [ ] Changed-file audit confirms app-only scope.
- [ ] PR remains unmerged until explicit approval.

## Known contractual limitations to test as visible gaps
- No app-side post likes/comments write provider or public review submission flow.
- No app-side leads/enquiries capture repository or owner leads inbox.
- No unread chat count computation.
- No public service details route or canonical share domain/universal links.
- No local notification package or notification-preferences storage.
- FCM setup and server-side push triggers require separate approval.
