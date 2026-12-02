# Khotwa (خطوة) — Doctor Experience, Steps 1–3

This build adds the doctor side on top of the existing patient prototype and
wires both roles to **one shared reactive store**, so the two experiences sync
live. It covers Steps 1, 2 and 3 of the brief:

- **Step 1 — shared state:** `KhotwaStore` (ChangeNotifier) with the models,
  sample patients, exercise library, plans and session history. The patient app
  now reads the same store, so doctor actions reach the patient instantly.
- **Step 2 — doctor dashboard, doctor code card, connection requests**, with
  live approval syncing to the patient app, a role switcher and responsive
  layouts.
- **Step 3 — My Patients and the detailed patient profile**: search and the four
  filters, patient cards, and a profile with three tabs (active plan, session
  history, progress analytics) plus Edit plan, Pause/Resume and Approve next
  level.

Everything runs on mock data in memory, exactly like the patient prototype. No
backend, no Firebase yet.

## Run

```bash
flutter pub get
flutter run                  # Android / iOS device or emulator
flutter run -d chrome        # web (tablet / desktop layout)
```

Web demo deep link: `http://localhost:<port>/?role=doctor` opens the doctor
console directly, `?role=doctor&tab=1` opens Connection Requests.

## Demo path (both roles, one session)

1. Patient side: splash → onboarding → demo login → enter code `KH-4092` →
   add an optional note → **Send Connection Request**. You land on the pending
   screen.
2. Tap **Switch to Doctor View** (or the Patient/Doctor pill in any header).
   The request is already in **Requests** with the patient's note.
3. **Accept & unlock app**. Switch back to Patient View: the pending screen is
   gone and the patient dashboard is open, with a "Connection approved"
   notification in the bell.
4. On the dashboard: **Pending level approvals** shows the seeded patients
   waiting on you. **Approve & unlock** advances the plan in the store and adds
   a "Level approved" notification to the patient side.
5. Doctor console → **Patients**. Search for a name, switch the filters, then
   open **Mona Adel**: her profile opens on **Active plan** with her levels,
   exercises, sets and reps, and the amber banner saying Level 2 is waiting for
   your approval.
6. **Approve & unlock Level 3** (banner or action row) → the plan advances in
   the store. **Pause plan** → the patient app's My Plan shows "Treatment plan
   paused by doctor"; **Resume plan** clears it. **Edit plan** changes the
   title, weekly schedule or progression rule and sends the patient a
   "Treatment plan updated by doctor" alert.
7. **Session history** lists every session with Completed / Missed / Interrupted,
   correct against incorrect reps and any pain note; **Progress analytics**
   charts six weeks of accuracy and attendance.
8. Patient side, Profile → **Doctor view** tile is a second way back.

Reject works too: **Reject** → optional reason → the patient's pending screen
becomes a "declined" screen showing the reason, with "Try another code".

## What is in this build

**Shared layer (`lib/core/`)**

| File | Purpose |
| --- | --- |
| `khotwa_store.dart` | The single source of truth: doctor, patients, requests, library, plans, sessions, notifications, patient progress. All doctor and patient actions live here. |
| `sample_data.dart` | Seeded story: Dr. Tarek, 6 connected patients, 2 pending requests, 1 rejected, 20-exercise library, 6 plans, ~7 weeks of session logs. |
| `models/` | `Doctor`, `Patient`, `ConnectionRequest`, `LibraryExercise`, `TreatmentPlan` (+ levels and prescribed exercises), `SessionLog`, `AppNotification`, doctor insights (KPIs, attention, level approvals). |
| `formatters.dart`, `l10n.dart` | Date/percent formatting and the `context.tr(en, ar)` helper. |

**Doctor experience (`lib/doctor/`)**

- `doctor_shell.dart` — header (profile, role switcher, language, notifications
  bell with unread badge) and navigation: rail on ≥900 px, bottom bar on phones.
- `dashboard_screen.dart` — greeting, doctor code card, 4 KPI cards, weekly
  session completion chart (`fl_chart`), adherence donut + plan completion,
  patients requiring attention, pending level approvals, quick actions.
- `connection_requests_screen.dart` — Pending / Accepted / Rejected tabs, cards
  with name, age, gender, condition and note, accept, reject with reason, empty
  states.
- `patients_screen.dart` — My Patients: search over name, diagnosis and plan
  title, filters with live counts (All / Active / Needs attention / Paused
  plan), one or two column card grid, and empty states for "no patients",
  "no search match" and "nothing in this filter".
- `patient_profile_screen.dart` — the detailed profile: summary header plus
  Active plan, Session history and Progress analytics tabs.
- `widgets/patient_card.dart`, `widgets/patient_profile_header.dart` — the card
  (avatar, diagnosis, plan, level badge, adherence, attention chips, completion
  bar) and the header (total points, adherence, completion, connection and plan
  status).
- `widgets/active_plan_tab.dart` — every level with its exercises, sets/reps and
  points, the "waiting for your approval" banner, and the Edit plan /
  Pause / Resume / Approve next level actions.
- `widgets/session_history_tab.dart` — chronological log with a status filter,
  correct against incorrect reps, form accuracy and pain reports.
- `widgets/analytics_tab.dart` — six weeks of form accuracy (line) and session
  attendance (bars), with accuracy, attendance, session and rep tiles.
- `widgets/edit_plan_sheet.dart` — edits the plan title (EN/AR), weekly schedule
  and progression rule; levels and exercises belong to the Step 4 builder.
- `widgets/` (Step 1–2) — code card (copy + share), KPI card, charts, attention
  and level-approval feeds, notifications sheet, plan-builder teaser, "coming in
  Step N" placeholder.

**Patient side changes**

- `main.dart` — `MultiProvider` with the store; `RootRouter` switches roles and
  derives the unlocked state: a pending patient whose request is accepted
  renders the home dashboard.
- `mock_data.dart` — `AppState` keeps the prototype's API (`points`, `done`,
  `progress`, `notifications`, …) as a thin façade over the store and forwards
  store changes, so the existing patient screens rebuild on doctor actions.
- `auth_screens.dart` — code validation against the store's doctor, optional
  note, real pending screen with "Switch to Doctor View", declined state with
  reason.
- `home_screen.dart`, `plan_screens.dart`, `progress_profile_screens.dart` —
  role switcher in the header, live level number, Level 3 unlocks when the
  doctor approves, "Doctor view" tile in Profile.

## Sync contract (what is live today)

| Trigger | Effect |
| --- | --- |
| Patient sends a request | Appears in doctor Requests + doctor notification, same frame |
| Doctor accepts | Patient status accepted → patient app leaves the pending screen, added to connected patients, patient notification |
| Doctor rejects | Patient sees the declined screen with the reason |
| Doctor approves a level | Plan advances, patient notification, Level 3 unlocks in My Plan |
| Doctor pauses/resumes a plan from the profile | Plan status changes, patient gets "Treatment plan updated by doctor", and the patient's My Plan shows or clears the paused banner |
| Doctor edits a plan (title, schedule, progression rule) | Same "Treatment plan updated by doctor" alert, with the new values |
| Doctor approves the next level from the profile | Same as the dashboard approval: the plan advances, the patient is notified and the next level unlocks in My Plan |
| Patient completes the last exercise of a level | Doctor gets "Level approval required" (doctor-approval plans) |
| Patient reports pain | Doctor notification + attention feed reason |

`store.publishPlan(plan)` is implemented and pushes a plan to the patient with
a notification; the builder that calls it is Step 4.

## Not in this build

- Screen 1 doctor registration form (the doctor is seeded as Dr. Tarek; the code
  card is here).
- Step 4: the 5-step plan builder and exercise library modal (the dashboard CTA
  explains this in a sheet; the store methods it needs already exist). The
  profile's Edit plan covers the plan header only — adding, reordering or
  deleting levels and exercises is the builder's job.
- The profile's "Create treatment plan" empty state opens the same Step 4
  placeholder.
- Step 6: Sessions & Schedule and the full notifications centre (bell sheet is
  here).
- No backend. State resets on app restart; `Reset Demo` in the patient Profile
  restores the seed.

## Verification

Run on Flutter 3.35.1 / Dart 3.9.0 (stable, Linux).

- `flutter analyze`: no errors, no warnings, no infos.
- `flutter test`: **39 tests pass**.
  - `khotwa_store_test.dart` (7) — seed integrity, code validation,
    accept/reject handshake, level progression and approval, analytics.
  - `step3_store_test.dart` (9) — per-patient points, six-week analytics
    buckets, session counts and rep totals, the needs-attention filter matching
    the dashboard feed, plan edits and pause/resume reaching the patient, and
    approval advancing the level.
  - `doctor_layout_test.dart` (7) — the doctor console at 1280×900, 834×1112 and
    390×844 (plus Arabic on a phone), the connection requests screen, the
    patient screens, and the full "doctor accepts → patient app unlocks" flow.
  - `patient_profile_layout_test.dart` (12) — the roster, search by name and by
    diagnosis, the paused and needs-attention filters, the three profile tabs,
    desktop / tablet / phone / Arabic layouts, approving from the profile, and
    pausing from the profile showing up on the patient side.
- `flutter build web --release` compiles.
- Layout was reviewed from rendered screenshots of the roster (desktop and
  Arabic phone) and the profile (desktop and phone).
- **Not tested on a physical device.** The camera and ML Kit screens are
  untouched but still need a real Android run. Text glyphs render as blocks in
  the test environment, so typography was judged by layout, not by pixel.

## Notes

- Ahmed Hassan's plan is seeded so the patient app has content before the
  doctor publishes anything; it only counts toward the doctor's numbers once
  his request is accepted.
- No new dependencies were added. `pubspec.lock` was re-resolved by Flutter
  3.35.1's pub, which pinned a few transitive packages to versions that SDK
  supports; run `flutter pub get` on your machine and it will settle on your
  SDK's versions.
- Patient points now live in the store per patient (`pointsFor`), so the doctor
  profile and the patient's Total Points read the same number.
