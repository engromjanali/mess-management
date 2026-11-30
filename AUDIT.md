# Mess Pilot audit: app and backend

Date: 2026-11-30. Covers the Flutter app (this repo) and the Django backend (`mm_backend`). No code was changed by the audit.

**What the system does:** Mess Pilot is a Flutter app (phone, tablet and web) with a Django REST backend on Vercel and Postgres. People who share a mess log meals, deposits and costs. The manager also runs seasons, polls, notices and members.

**Load assumed:** many small messes of 5 to 30 people each, up to a few thousand users in total, with the backend open to the whole internet.

**Checks run:** the backend's 313 tests pass on SQLite. `flutter analyze` shows 6 errors, all in test files (see finding 15).

Each finding below has a number, so you can refer to it as "fix 2 and 5".

## Must fix

### 1. Anyone can take over an account through password reset
`mm_backend/AuthManagement/views.py:236-262`

- **What this is:** `change-password` takes only a 6-digit reset code and a new password. It does not ask which account the code belongs to.
- **Problem:** Nothing limits how many guesses a caller can make. A script can try all 1,000,000 codes. Any account with an unused code from the last 10 minutes gets the attacker's password. Sign-in has no limit on attempts either.
- **Fix:** Add DRF's built-in request rate limit (`AnonRateThrottle`) to sign-in, forgot-password and change-password, for example 10 per minute. Also require the email or phone in change-password, and check the code against that user only.
- **If we skip it:** Any user who asks for a reset can lose their account and their mess's money records.

### 2. Login tokens can be forged if one setting is missing
`mm_backend/mm_backend/settings.py:33-37`

- **What this is:** Login tokens are JWTs (signed login tokens), signed with `SECRET_KEY`.
- **Problem:** If `DJANGO_SECRET_KEY` is missing on Vercel, the code quietly uses a key written in the source code. Anyone who reads that key can make a valid token for any user ID, including admins.
- **Fix:** When not in DEBUG and not in the build step, stop with `ImproperlyConfigured` if the key is missing.
- **If we skip it:** One missed environment variable leaves every account open.

### 3. A stolen token is enough to take over an account for good
`mm_backend/AuthManagement/serializers.py:34,105-112`

- **What this is:** The profile update endpoint accepts `password` and `email` with no check of the current password.
- **Problem:** Someone with a 24-hour access token (from a shared phone or a leaked log) can change the password and email and lock the owner out. The app never sends `password` to this endpoint.
- **Fix:** Remove `password` from `UserProfileSerializer`. Require the current password to change the email.
- **If we skip it:** A short-lived leak becomes a permanent takeover.

### 4. Records land on the wrong day between midnight and 6 AM in Bangladesh
`TIME_ZONE='UTC'` in settings is used by `default=timezone.localdate` in `DepositManagement/models.py:18`, CostManagement, FundManagement and `MessManagement/season_views.py:138,206`.

- **What this is:** A deposit, cost or fund entry saved without a date gets "today". "End season" and "new season" also use "today".
- **Problem:** "Today" is taken from UTC (world time), which is 6 hours behind Dhaka. The cron jobs already use Dhaka time through `mess_today()`, so the same rule gives two answers. A deposit made at 1 AM Dhaka time is saved on the day before, and can fall before the start of the season.
- **Fix:** One line, `TIME_ZONE = 'Asia/Dhaka'`, or use `mess_today` everywhere.
- **If we skip it:** Money records get wrong dates, and "end season" ends on the wrong day.

### 5. Account deletion is promised but never happens
`mm_backend/AuthManagement/views.py:303-324`

- **What this is:** The app tells the user "Your account will be deleted on X."
- **Problem:** No job ever deletes anything. App stores and privacy law (GDPR) expect the deletion to really happen. And if it is added naively, deleting a user also deletes all their deposits and costs, because the database links are set to `CASCADE` (deleting a record deletes everything that points to it). Every other member's meal rate would then change.
- **Fix:** Add a nightly cron job that anonymizes users past their date: blank the name, email, phone and photo, and set `is_active=False`. Change `performed_by` to `PROTECT` so the books can never be deleted by accident.
- **If we skip it:** We break a promise to users and risk losing money data later.

### 6. A deposit of 1,000 or more cannot be edited
`lib/features/deposit/presentation/widgets/deposit_form_sheet.dart:71`

- **What this is:** The edit sheet fills in the amount with a thousands comma, for example "1,500".
- **Problem:** The check at line 158 runs `double.tryParse("1,500")`, which returns null, so the form says "Amount must be positive" and won't save.
- **Fix:** Fill in the plain number, as `fund_form_sheet.dart:49` already does.
- **If we skip it:** Large deposits must be deleted and entered again.

### 7. A failed deposit save wipes the deposits page
`lib/features/deposit/presentation/bloc/deposit_bloc.dart:200-204`

- **What this is:** After an add, edit or delete fails, the bloc emits only an error state.
- **Problem:** The screen replaces the whole list with a full-page error. The form has already closed, so the typed entry is lost.
- **Fix:** Copy the pattern in `fund_bloc.dart:108-113`: emit the error, then emit the previous loaded state again with `saving: false`.
- **If we skip it:** Any refusal from the backend looks like a crash.

### 8. Fast filter changes can show the wrong member's deposits
`lib/features/deposit/presentation/bloc/deposit_bloc.dart:84-118`; the same problem is in `fund_bloc.dart:45-62`.

- **What this is:** Filter events run at the same time, in parallel.
- **Problem:** If you pick member A and then quickly member B, and A's answer arrives last, the screen says "B" but lists A's money.
- **Fix:** Register the filter events with `transformer: restartable()` from `bloc_concurrency`, which is already a dependency. It drops the older request when a new one starts.
- **If we skip it:** The manager reads the wrong person's balance.

### 9. A database with password hashes is committed to git
`mm_backend/db.sqlite3`, plus `mm_backend/__pycache__/*.pyc`

- **What this is:** A local SQLite database with 2 users, one of them a superuser, stored with password hashes.
- **Problem:** Anyone with access to the repo can try to crack those passwords offline.
- **Fix:** Run `git rm -r --cached db.sqlite3 mm_backend/__pycache__` and add `db.sqlite3` to `.gitignore`. If that admin password is used anywhere real, change it.
- **If we skip it:** The hashes stay in git history.

## Should fix

### 10. Old API routes nobody uses are still live
`/api/v1/mess/`, `/api/v1/notice/` and `/api/v1/meal/` in `mm_backend/mm_backend/urls.py`. Their views are in `MessManagement/views.py` and `MealManagement/views.py:107-338`.

- **What this is:** An older second set of endpoints that use `Session-ID` headers. The app doesn't call any of them.
- **Problem:** They are extra ways into the system with their own permission rules. For example, they never check whether a season is disabled. Every fix has to be made twice.
- **Fix:** Delete the routes, their views and their tests, about 600 lines.
- **If we skip it:** The two sets of rules keep drifting apart.

### 11. Running backend tests can touch the real Postgres database
`load_dotenv` in `mm_backend/mm_backend/settings.py`

- **What this is:** `manage.py test` uses the `DATABASE_URL` from `.env`.
- **Problem:** During the audit, a test run tried to create and drop a test database on that remote server, and asked whether to delete an existing one.
- **Fix:** In settings, use SQLite when `'test' in sys.argv`.
- **If we skip it:** One wrong keypress drops a database on that server.

### 12. Every 403 error shows the same generic message
`lib/core/errors/user_error_message.dart:10`

- **What this is:** Every 403 (forbidden) error becomes the same text.
- **Problem:** A specific message such as "Only active members of this season can vote." turns into "You do not have permission…". This breaks the CLAUDE.md rule that errors must give the specific reason.
- **Fix:** Show the backend's message unless it is DRF's default one. Line 19 already detects the default.
- **If we skip it:** Users don't know why they were blocked.

### 13. Tokens sit in plain storage and go into Android backups
`lib/core/network/api_client.dart:120,139` and `AndroidManifest.xml`

- **What this is:** The access and refresh tokens are kept in SharedPreferences, the plain app storage.
- **Problem:** `allowBackup` is on by default, so the 30-day refresh token goes into Google backup and can be restored on another device.
- **Fix:** Set `android:allowBackup="false"`. A fuller fix is to keep the two tokens in `flutter_secure_storage`.
- **If we skip it:** Anyone with the backup gets 30 days of access.

### 14. Admin-only routes have no guard in the app
`lib/config/route/app_router.dart:288-349`

- **What this is:** `/meals/entry`, `/mess/edit` and `/mess/leadership` don't check the user's role on the client.
- **Problem:** A member who opens the URL sees the manager's forms, and every action fails with a 403. The backend still blocks the actions.
- **Fix:** Add a route `redirect` to home when `RoleCubit.state.canManage` is false.
- **If we skip it:** Members land on confusing screens that only show errors.

### 15. Two test files don't compile
`test/core/widgets/app_snackbar_test.dart:5` and `test/features/cost/cost_bloc_test.dart:27`

- **What this is:** These are the 6 analyzer errors. One file imports a file that was renamed. The other uses an old `getCosts` signature.
- **Problem:** The cost bloc test checks nothing. The deposit bloc, the router redirect, the error parser and the membership cubit have no tests at all.
- **Fix:** Fix the import and the fake's signature. Add one deposit bloc test that covers findings 7 and 8.
- **If we skip it:** The money screens can break without any test failing.

### 16. English text shows in Bengali and Arabic
`lib/features/meal/presentation/screens/meal_screen.dart:302-305`, the fallback messages in `membership_cubit.dart` and `mess_details_cubit.dart`, and a sentence joined with `+` in `mess_leadership_screen.dart:70`.

- **What this is:** "My Meals", "My Cost" and "Avg / Day" are written into the code. Some error fallbacks are English strings. One sentence is built by joining two translated sentences.
- **Problem:** Users see English in 2 of the app's 3 languages, and the joined sentence has the wrong word order in Arabic.
- **Fix:** Add ARB keys. Let `userErrorMessage` choose the translated fallback. Use one key with placeholders for the sentence.
- **If we skip it:** The app looks unfinished in Bengali and Arabic.

### 17. The deposit member picker can be empty with no error
`lib/features/deposit/presentation/bloc/deposit_bloc.dart:64`

- **What this is:** If loading the member list fails, the list is quietly set to empty.
- **Problem:** The manager can't pick anyone and isn't told why.
- **Fix:** Show the failure in a snack bar, the same way the other failures are shown.
- **If we skip it:** No deposits can be added, and nobody knows why.

## Nice to have

### 18. Dead files in the app
The mock `*_local_data_source_impl.dart` files (deposit, cost, fund, notice, season, meal), `printer.dart`, `date_converter.dart`, `price_converter_helper.dart`, `app_page_transitions.dart`, `stat_card_grid.dart` and `auto_create_day_sheet.dart`.

- **What this is:** Files that nothing in `lib/` or `test/` imports.
- **Problem:** People still edit them, which is wasted work.
- **Fix:** Delete them, about 800 lines.
- **If we skip it:** More code to read and maintain.

### 19. Unused packages and five copies of one money formatter
`pubspec.yaml`, and the `taka()` function in 4 formatter classes.

- **What this is:** `hydrated_bloc`, `logger`, `pretty_dio_logger` and `path_provider` are never imported. `taka()` and `plainAmount()` are copied across the Dashboard, Deposit, Cost and Fund formatters.
- **Problem:** Two of the `taka()` copies quietly drop the minus sign. That is how finding 6 happened.
- **Fix:** Remove the 4 packages and keep one money formatter in `core`. Also declare `google_sign_in_web`, which is imported but not listed.
- **If we skip it:** A bigger build, and money formats that drift apart.

### 20. Small leftovers in the backend
`mm_backend/mm_backend/settings.py` and `mm_backend/mm_backend/urls.py`

- **What this is:** In settings, `CORS_ALLOW_HEADERS` is set twice, so the first list does nothing. In urls, `testfunc` is defined twice and is live at `/`.
- **Problem:** Readers think the first CORS list matters.
- **Fix:** Delete the first list and the duplicate `testfunc`.
- **If we skip it:** Only confusion.

About 6 smaller items were left out. These include 2 unawaited futures in `auth_bloc`, stale lint rules in `analysis_options.yaml`, poll votes that are deleted when a temporary member's records are moved, and a `member_id` filter that returns a 500 error when it isn't a number.

## Summary

**Verdict:** Fix 1, 2 and 3 first, because each one can hand an attacker someone's account. Then fix 4 and 6 to 8, which put wrong data on the money screens.

**Lean:** about 1,400 lines and 4 dependencies can be removed.

**Not checked:**
- **Backend:** the poll, feedback and content views; serializers outside auth; the full Firebase push flow; performance with real data.
- **App:** most screen bodies; the meal, home, season, poll and notice blocs; FCM; the Google sign-in flow; iOS and web config.
- **Not run:** `flutter test`, and the tablet and desktop layouts were not checked by eye.
- **Unverified:** the home dashboard cache may not be tied to one mess or season, so it may briefly show the previous mess's numbers after a switch.
