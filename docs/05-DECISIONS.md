# Cliffhang: every choice I made overnight

You asked me to make the calls and list them at the end. Any of these can be changed.

## Product
1. **Free episodes:** the first 10 of every show are free by default. Admin can change the number per show ("Free up to") or lock any single episode.
2. **Coins are only earned, never sold:** 20 per rewarded ad; check-in pays 20 a day on days 1 to 6 and 100 on day 7; a missed day starts the streak again.
3. **Unlocking:** a locked episode costs 20 coins; at most 10 coin unlocks a month, reset on the 1st (India time).
4. **Coins can pile up past the monthly limit.** The limit is on unlocks, not on earning, and the app explains it on the Rewards screen and in the unlock sheet.
5. **No interstitial straight after a rewarded ad**, and never an ad during an episode.
6. **Unlocks are recorded with one method, "coins"**, whether the coins came from ads or check-ins.
7. **Passes:** weekly (7 days, ₹49) and monthly (30 days, ₹149) give every episode, no ads and no limit. Both prices can be changed in admin.
8. **Auto-unlock** is off by default; viewers can turn it on in Profile.
9. **Family-safe mode** hides shows rated 16+ and A.
10. **Guests:** everyone starts as a silent guest. Signing in with Google is left for a later version (switch `ACCOUNT_LINKING`).

## Payments
11. **Two Android builds.** Google Play doesn't allow UPI for digital content inside a Play Store app, so the Play build uses Google Play Billing through RevenueCat, and a separate UPI APK (for your website) takes UPI.
12. **UPI is never trusted from the phone.** The phone can only mark an order "Submitted" with a 12-digit UTR. Only an admin pressing **Mark as paid** gives the pass; **Revoke** takes the days back.

## Design
13. **Theme:** Midnight Violet (the option B you picked), with violet for actions and mint for coins and highlights.
14. **Light, Dark and Device default**, with Device default as the starting choice. Video screens and their sheets always stay dark.
15. **Font:** Sora, bundled inside the app so it never downloads fonts.
16. **Tabs:** For You, Discover, Rewards, My List, Profile. The app opens on For You.
17. **Notifications:** Android's own permission box shows straight away on first open. Profile has a "Turn on notifications" row that opens phone settings.
18. **App icon:** a white "c" with a mint dot on a violet gradient. A 512 px Play Store version is in `docs/assets`.

## Tech
19. **Videos on Bunny Stream** (your choice over Mux) with signed links that expire after 6 hours, so locked episodes can't be shared by link. Uploads go straight from the admin panel to Bunny.
20. **Ads reward through AdMob's server check**, so coins can't be faked from the phone.
21. **Admin panel in Next.js**, to host on Vercel. Every action that touches coins, passes or admins runs as a checked database function.
22. **Security:** signed-out visitors can't call any app function; internal helpers can't be called at all.

## Website, policies and ads
23. **Admin address** moved to ch-studio-x7q4m9.vercel.app, which is hard to guess. Vercel's own sign-in sits in front of it as a second lock.
24. **Public website** at cliffhang-app.vercel.app (cliffhang.vercel.app was already taken by someone else): home page plus Privacy, Terms, Refunds and Cancellation, Coins Rewards and Passes, Content Ratings, Delete Account, Grievance and Contact.
25. **Policies** written for Indian law and for Google Play and Meta's requirements, with business details left as [brackets] until you give them.
26. **Age:** the app is for adults; under-18s only with a parent's consent, and no personalised ads for them.
27. **Refunds:** Play refunds go through Google; UPI refunds only when a pass didn't activate, a duplicate charge, or a technical failure on our side; refunds within 5 to 7 working days.
28. **Meta ads:** Meta's SDK is in the app but stays off until you add the Meta App ID; it measures installs, opens, first account, episode views and pass purchases.

## Left as they were
- Your Supabase project is still named "Kinovault". Old Kinovault server functions (delete-account, upi-webhook, bunny-*, cloud-*, play-report) and storage buckets (media, public, cloud, downloads) are still there. I didn't delete them, since deleting can't be undone. You can remove them in the Supabase dashboard if you don't need them.
- Three Mux server functions I deployed before you chose Bunny (mux-playback-token, mux-upload, mux-webhook) are still on Supabase but nothing uses them; you can delete them in the dashboard.
- Supabase also notes that the pg_net extension sits in the public schema; that came with the old setup and is harmless for now.
