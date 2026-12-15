# Cliffhang: handover (15 December 2026)

Everything built so far, where it lives, and what's left. Read this first when you continue on another computer or in another chat.

## Where everything is

| What | Where |
|---|---|
| All code and docs | GitHub repository `sahilchandpara008-pixel/Cliffhang` (branch `main`). Also `cliffhang.zip` in the Claude project folder. |
| Android app (Flutter) | `app/` |
| Admin panel (Next.js) | `admin/`, live at https://ch-studio-x7q4m9.vercel.app/login (Vercel project `ch-studio-x7q4m9`, team "Cs") |
| Public website and policies | `website/`, live at https://cliffhang-app.vercel.app (Vercel project `cliffhang`) |
| Database and server | Supabase project `scefwcqacstzrfayjjsh` (named "Kinovault", Mumbai). Migrations and tests in `supabase/` |
| Docs | `docs/01-PLAN`, `02-DESIGN`, `03-RUN-AND-RELEASE`, `04-KEYS-CHECKLIST`, `05-DECISIONS`, this file |

## What's done

- Database: 19 tables, all coin, unlock, pass and payment rules on the server; 74 automated checks pass (`supabase/tests`). Migrations 0001 to 0007 applied live.
- Server functions live: `video-playback`, `video-upload`, `video-webhook` (Bunny Stream), `admob-ssv`, `revenuecat-webhook`, `process-deletion`. Old `mux-*` functions are unused and can be deleted.
- Android app: Midnight Violet design, Device/Light/Dark theme, For You feed, Discover, show page, player with unlock sheet, Rewards (check-in, ads, monthly limit), My List, passes (Google Play build and UPI build), Profile with policies, Meta ad tracking (off until keys). `flutter analyze` clean, 25 tests pass. Supabase key filled in `app/env.json` and `app/env.upi.json`.
- Admin panel: dashboard, shows and episodes (Bunny upload), home rows, users, payments (Mark as paid, Revoke, UPI settings, pass prices), support, deletion requests, settings, admins.
- Prices: weekly pass ₹49 (7 days), monthly pass ₹149 (30 days). UPI on, paying 2728412a@bandhan, payee "Cliffhang". All changeable in admin.
- Website: home page plus Privacy, Terms, Refunds, Coins and Passes, Content Ratings, Delete Account, Grievance and Contact pages.

## What's left (in order)

1. Make the GitHub repository private: GitHub > Cliffhang > Settings > Danger Zone > Change visibility > Private.
2. Fill in business name, address, support email and grievance officer in `website/lib/site.ts` (they show as [brackets] on the live policies), push, redeploy the website in Vercel. Put the same details in Admin > Settings.
3. Make yourself admin: Supabase > Authentication > Add user (your email and a password), then in the SQL Editor run
   `insert into public.admins (user_id) select id from auth.users where email = 'YOUR-EMAIL';`
4. Supabase > Authentication > Sign In / Providers: turn on "Allow anonymous sign-ins" (guests need it).
5. Bunny Stream: create a video library and add its keys as Supabase secrets (see `04-KEYS-CHECKLIST.md` section 2).
6. Build the app on your PC (needs Flutter and Android Studio):
   ```
   cd app
   flutter pub get
   flutter run --dart-define-from-file=env.json
   flutter build appbundle --release --dart-define-from-file=env.json   # Play Store
   flutter build apk --release --dart-define-from-file=env.upi.json     # UPI APK for your website
   ```
   `env.json` and `env.upi.json` are not on GitHub (they're ignored); copy them from `cliffhang.zip` or from `env.example.json` with the Supabase key.
7. Later: AdMob, Firebase, Google Play billing with RevenueCat, Meta App ID (all in `04-KEYS-CHECKLIST.md`), a lawyer's review of the policies, and the IT Rules 2021 publisher steps.

## Not tested yet

Nothing that needs a key (video playback, ads, Play purchases, push, Meta events) and no run on a real phone. The Bunny signed-link format follows Bunny's docs but needs one real playback test.
