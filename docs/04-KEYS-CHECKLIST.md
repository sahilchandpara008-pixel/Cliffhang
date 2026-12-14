# Cliffhang: keys and settings to add at the end

Never paste a key into a chat. Put each one in the file or dashboard named below.

Server function secrets go in: **Supabase dashboard > Edge Functions > Secrets** (project `scefwcqacstzrfayjjsh`). `SUPABASE_URL`, `SUPABASE_ANON_KEY` and `SUPABASE_SERVICE_ROLE_KEY` are filled in by Supabase automatically.

## 1. Supabase (already done)

- [x] The app and admin panel already have the Supabase public key (`app/env.json`, `app/env.upi.json`, `admin/.env.local`, and the Vercel project). It's a public key, safe to be in the app.
- [ ] **Turn on anonymous sign-ins** (guests use them): Supabase > Authentication > Sign In / Providers > "Allow anonymous sign-ins".

## 2. Bunny Stream (video hosting)

Create a Video Library in the Bunny dashboard (Stream > Add Video Library). Then add these as Supabase secrets:
- [ ] `BUNNY_LIBRARY_ID`: the library's ID (Stream > your library > API).
- [ ] `BUNNY_API_KEY`: the library's API key (same page; not your account API key).
- [ ] `BUNNY_READONLY_API_KEY`: the library's Read-Only API key (same page). Bunny signs its webhook messages with it.
- [ ] `BUNNY_CDN_HOST`: the library's CDN hostname, like `vz-xxxxxxxx-xxx.b-cdn.net` (same page).
- [ ] Webhook: in the library's settings, set the webhook URL to `https://scefwcqacstzrfayjjsh.supabase.co/functions/v1/video-webhook`. This turns each episode to "Ready" after Bunny finishes processing.
- [ ] **Protect locked episodes:** in the library's Security settings turn on "CDN token authentication", then copy the token authentication key into the secret `BUNNY_TOKEN_KEY`. Without it videos still play, but a copied link would keep working.
- [ ] After adding the token key, play one episode in the app to confirm it plays. If it doesn't, remove `BUNNY_TOKEN_KEY` (videos then play without the lock) and tell me.

## 3. AdMob (ads)

- [ ] **App ID** (looks like `ca-app-pub-…~…`): put in `app/android/local.properties` as `admob.appId=…`.
- [ ] **Rewarded ad unit**: `ADMOB_REWARDED_ID` in `app/env.json`.
- [ ] **Interstitial ad unit**: `ADMOB_INTERSTITIAL_ID` in `app/env.json`.
- [ ] **Server-side verification** on the rewarded unit: AdMob > the rewarded ad unit > Server-side verification > callback URL `https://scefwcqacstzrfayjjsh.supabase.co/functions/v1/admob-ssv`. This is what pays the 20 coins, so the app can't fake rewards. No secret is needed.
- [ ] Until then the app uses Google's test ad units, which are safe to tap.

## 4. Google Play + RevenueCat (Play build passes)

- [ ] In Play Console create two subscriptions: `cliffhang_weekly` and `cliffhang_monthly`, with your INR prices.
- [ ] In RevenueCat: add the Play app, an entitlement called `plus`, attach both products, and make an offering marked Current with a Weekly and a Monthly package.
- [ ] `REVENUECAT_GOOGLE_KEY` (the public Google API key from RevenueCat) in `app/env.json`.
- [ ] RevenueCat > Integrations > Webhooks: URL `https://scefwcqacstzrfayjjsh.supabase.co/functions/v1/revenuecat-webhook`, and set an Authorization header value of your choice. Put the same value in the Supabase secret `REVENUECAT_WEBHOOK_AUTH`.
- [x] The app shows ₹49 / week and ₹149 / month. If you change Play prices, change the labels in admin **Settings** too.

## 5. UPI passes (UPI APK only)

- [x] UPI is on, paying 2728412a@bandhan with payee name "Cliffhang". Change it any time in Admin > **Payments > UPI settings**.
- [x] Pass prices: ₹49 for 7 days and ₹149 for 30 days. Change them in Admin > **Payments > Pass prices**, and the labels in **Settings**.
- [ ] Each payment arrives as "Submitted" with the buyer's 12-digit UTR. Check it in your bank or UPI app, then press **Mark as paid**. Only that button gives a pass.

## 6. Firebase (push notifications and crash reports)

- [ ] Create a Firebase project, add an Android app with package `com.cliffhang.app`, download `google-services.json` and put it in `app/android/app/`.
- [ ] Set `"FIREBASE_ENABLED": true` in `app/env.json`.
- [ ] The build turns on Firebase and Crashlytics automatically when that file is present.

## 7. Meta (Facebook and Instagram app ads)

- [ ] At developers.facebook.com create an app (type: Business), add the Android platform with package `com.cliffhang.app` and your release key hash.
- [ ] Copy the **App ID** and **Client Token** (App settings > Advanced) into `app/android/local.properties` as `meta.appId=...` and `meta.clientToken=...`.
- [ ] Set `"META_ENABLED": true` in `app/env.json` and `app/env.upi.json`, then rebuild.
- [ ] In the Meta app settings put Privacy Policy URL `https://cliffhang-app.vercel.app/privacy` and Data Deletion Instructions URL `https://cliffhang-app.vercel.app/delete-account`.
- [ ] Link the Meta app to your ad account in Business Settings, then create an App Promotion (app installs) campaign pointing to the Play Store listing.
- [ ] The app sends: app installs and opens (automatic), first account creation, episode views, and UPI pass purchases. Google Play pass purchases are logged by Meta's SDK automatically.

## 8. Legal and support (before going live)

- [ ] Fill in your business name, address, support and privacy emails and grievance officer in `website/lib/site.ts` (they show as [brackets] until then), push, and redeploy the website.
- [ ] Admin > **Settings**: the same support email and grievance officer details (shown inside the app's Profile).
- [ ] Have a lawyer read the policies before launch. They're written for Indian law (DPDP Act 2023, IT Rules 2021, Consumer Protection E-Commerce Rules 2020) but I'm not a lawyer.
- [ ] As a publisher of online curated content, the IT Rules 2021 expect you to inform the Ministry of Information and Broadcasting and join a self-regulating body. Ask your lawyer or CA about this.
- [ ] Account deletion requests arrive in Admin > **Deletion requests**; process each within 30 days, as the policy promises.
- [x] Policy links in the app point to the website (`WEBSITE_URL` in `app/env.json`).
- [ ] `SHARE_BASE_URL` in `app/env.json`: the link people get when they share a show (your Play Store link is filled in already).

## 9. Optional later

- [ ] `ACCOUNT_LINKING`: leave `false` for now. It's for a later version where guests can attach a Google sign-in.
