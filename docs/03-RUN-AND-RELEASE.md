# Cliffhang: how to run, build and release

Everything here is done on your own computer. Nothing in this file costs money unless a step says so.

What's already live in your Supabase project `scefwcqacstzrfayjjsh`:
- The database (all tables, rules and functions, tested with 74 checks).
- The `cliffhang-art` storage bucket for posters and banners.
- Six server functions: `video-playback`, `video-upload`, `video-webhook` (Bunny Stream), `admob-ssv`, `revenuecat-webhook`, `process-deletion`. They're waiting for their keys (see `04-KEYS-CHECKLIST.md`).
- Pass prices (₹49 a week, ₹149 a month) and UPI payments to 2728412a@bandhan, both changeable in the admin panel.

## 1. Tools to install once

1. **Flutter** (stable): https://docs.flutter.dev/get-started/install. Run `flutter doctor` until Android shows a tick.
2. **Android Studio** (for the Android SDK and an emulator).
3. **Node.js 20 or newer** (for the admin panel): https://nodejs.org.

## 2. Make yourself the first admin

1. Supabase dashboard > **Authentication > Users > Add user > Create new user**. Use your email and a strong password. Tick "Auto confirm".
2. Supabase dashboard > **SQL Editor**, run this with your email:

```sql
insert into public.admins (user_id)
select id from auth.users where email = 'YOUR-EMAIL-HERE';
```

After that, you can add more admins from the admin panel's **Admins** page.

## 3. Run the admin panel

```bash
cd admin
npm install
npm run dev
```

Open http://localhost:3000 and sign in with the admin email and password.

**Online:** the admin panel is live at https://ch-studio-x7q4m9.vercel.app/login (Vercel project `ch-studio-x7q4m9`, built from the `admin` folder of the GitHub repository Cliffhang). The old address cliffhang-admin.vercel.app now sends people to the public website. Keep the admin address private. Vercel asks you to sign in to your Vercel account before showing it, which keeps strangers out. To publish changes, open the project in Vercel and press Redeploy, or connect the repository under Settings > Git so every push deploys by itself.

## 3b. Public website

The public website with every policy is live at https://cliffhang-app.vercel.app (Vercel project `cliffhang`, built from the `website` folder). All business details (name, address, emails, grievance officer) live in one file, `website/lib/site.ts`; fill them in there, push, and press Redeploy in Vercel. The app opens these pages from Profile > Policies and from the passes screen.

Use these addresses in Google Play Console and Meta:
- Privacy policy: https://cliffhang-app.vercel.app/privacy
- Terms: https://cliffhang-app.vercel.app/terms
- Account and data deletion: https://cliffhang-app.vercel.app/delete-account (Play's "delete account URL" and Meta's "data deletion instructions URL")
- Website / support: https://cliffhang-app.vercel.app and https://cliffhang-app.vercel.app/contact
- app-ads.txt: https://cliffhang-app.vercel.app/app-ads.txt (add your AdMob line in `website/public/app-ads.txt`)

## 4. Run the app on a phone or emulator

```bash
cd app
flutter pub get
flutter run --dart-define-from-file=env.json
```

Without keys for AdMob, RevenueCat and Firebase the app still runs: Google's test ads show, passes say "Coming soon", and push notifications are off.

## 5. Build the two Android versions

There are two builds of the same app, because Google Play doesn't allow UPI payments for digital content inside a Play Store app:

| Build | For | Payments | Setting in env.json |
|---|---|---|---|
| Play build | Google Play Store | Google Play Billing (through RevenueCat) | `"PAYMENT_MODE": "play"` |
| UPI build | Your website / direct APK download | Any UPI app; you confirm each payment in the admin's Payments page | `"PAYMENT_MODE": "upi"` |

```bash
# Play Store bundle (upload this .aab to Play Console)
flutter build appbundle --release --dart-define-from-file=env.json

# UPI APK (env.upi.json is the same as env.json with "PAYMENT_MODE": "upi")
flutter build apk --release --dart-define-from-file=env.upi.json
```

Files appear in `app/build/app/outputs/bundle/release/` and `app/build/app/outputs/flutter-apk/`.

## 6. Release signing (once)

Google needs every release signed with your own key. Keep the key file safe and backed up: if you lose it, you can't update the app.

```bash
keytool -genkey -v -keystore ~/cliffhang-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias cliffhang
```

Then create `app/android/key.properties` (it is never committed):

```
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=cliffhang
storeFile=/full/path/to/cliffhang-release.jks
```

## 7. Add a show and episodes (admin panel)

1. **Shows > New show**: title, synopsis, genres, rating, upload poster (2:3) and banner (16:9), set status to Live when ready.
2. On the show page, **Add episodes** (for example 60), then upload each video with **Upload** on its row. Bunny Stream processes it and the row turns Ready by itself (needs the Bunny keys and webhook).
3. **Free up to**: first 10 by default. Each episode also has its own lock switch and coin price.
4. **Home rows** decides what appears on Discover.

## 8. Checks I ran

- Database rules: `supabase/tests` (74 checks pass on a local Postgres copy).
- App: `flutter analyze` clean, `flutter test` passes (models, theme contrast, and screenshots of every main screen in light and dark).
- Admin: `npm run build` and `npx eslint .` both clean.
- Server functions: type-checked; the AdMob signature helper has its own test.

What I could not test from here: anything that needs the real keys (video playback, ads, Play purchases, push) and a real Android phone.
