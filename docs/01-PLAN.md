# Cliffhang: product and build plan

**Positioning:** Real stories, fair price. Original Hindi vertical short dramas (2 to 5 minute episodes), all made in-house.
**Platform at launch:** Android (Flutter). Admin panel on the web (Next.js on Vercel). Backend on Supabase (Mumbai).

---

## 1. Confirmed product rules (from your decisions)

| Rule | How it is built |
|---|---|
| Silent guest login | App signs in anonymously on first open (Supabase anonymous auth). No sign-up screen. |
| Reels-style feed | "For You" tab is a full-screen vertical swipe feed, one show per swipe. |
| First 10 episodes free | Database trigger sets `is_locked` for episode numbers above the show's free count (default 10). Admin can toggle any single episode. |
| Coins are earned, never sold | There is no coin store in the app and no coin product in Play. Coins come only from rewarded ads and check-ins. |
| Rewarded ad = 20 coins | Credited only after Google's server-to-server ad verification reaches our server. The app cannot add coins. |
| Check-in streak | 20 coins on days 1 to 6, 100 on day 7. A missed day resets to day 1. |
| Locked episode = 20 coins | `start_episode` on the server charges and unlocks in one transaction, never twice. |
| 10 coin unlocks a month | Counted in India time, resets on the 1st. After the cap, only a plan unlocks more. |
| Weekly and monthly INR plans | Google Play Billing through RevenueCat. Prices are placeholders until you set them in Play. |
| No ads during an episode | Ads only appear between episodes (free users) or when the viewer chooses a rewarded ad. |
| All coin, unlock and plan logic on the server | Postgres functions + edge functions. The app only asks and displays. |

**Defaults I used for the three open questions (all changeable in Admin > Settings):**
1. *Coins piling up past the cap* - kept as is; the Rewards tab shows the monthly unlock meter and explains the cap in plain words.
2. *Rewarded ad followed by an interstitial* - the between-episode ad is skipped right after a rewarded ad (`skip_interstitial_after_rewarded = true`).
3. *Unlock method* - a single `coins` method is recorded (ads and check-in coins are one balance).

## 2. Stack

| Layer | Choice |
|---|---|
| App | Flutter 3.50, Riverpod for state, go_router for navigation |
| Video | Bunny Stream (HLS, signed playback). Upload from the admin panel straight to Bunny. |
| Backend | Supabase: Postgres + row-level security + edge functions (Deno) |
| Plans | RevenueCat + Google Play Billing (UPI Autopay supported by Play in India) |
| Ads | Google AdMob: rewarded + interstitial, with server-side verification |
| Analytics, crashes, push | Firebase Analytics, Crashlytics, Cloud Messaging (added last; keys only) |
| Admin | Next.js 16 (App Router) + Tailwind, deployed on Vercel |
| Art (posters, banners) | Supabase Storage public bucket `cliffhang-art` |

## 3. How the pieces talk

```
Android app ──(anon key + user JWT)──> Supabase RPCs: get_feed, get_home, get_show,
     │                                   start_episode, claim_checkin, toggle_like ...
     ├──> edge fn  video-playback  (checks start_episode, signs a Bunny link)
     ├──> AdMob ──(server-side verify)──> edge fn admob-ssv ──> credit_ad_reward
     └──> Play ──> RevenueCat ──(webhook)──> edge fn revenuecat-webhook ──> apply_subscription_event

Admin panel ──(admin login)──> same tables (admins only by RLS) + admin_* RPCs
     ├──> edge fn video-upload  (creates the Bunny video; browser uploads the file to Bunny)
     └──> Bunny ──(webhook)──> edge fn video-webhook (marks episode ready, saves playback id)
```

## 4. Build phases and status

| # | Phase | Status |
|---|---|---|
| 1 | Database schema, security rules, core functions | Done by the earlier chat, live on Supabase |
| 2 | Remaining server functions (feed, check-in, likes, webhooks, admin) | Written and tested locally (60 checks). **Waiting to apply** |
| 3 | Edge functions (Bunny video, AdMob, RevenueCat, deletion) | Deployed, waiting for keys |
| 4 | Android app: all screens | Written in this build |
| 5 | Admin panel: all sections | Written in this build |
| 6 | Accounts and keys (Bunny, AdMob, RevenueCat, Firebase, Play) | You, using `docs/04-KEYS-CHECKLIST.md` |
| 7 | Content upload, closed testing on Play | After keys |
| 8 | Phone / Google sign-in to save a guest account | Button is in the app behind a config switch; turned on later |
| 9 | Launch | Store listing, privacy policy, grievance officer details |

## 5. What is deliberately left out of v1

- iOS build (Flutter code is ready for it, but billing/ads keys are Android-only for now)
- Downloads for offline viewing
- Comments (moderation cost; likes and shares only)
- Coin purchases (against the rules)
