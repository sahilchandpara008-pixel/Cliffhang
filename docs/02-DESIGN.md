# Cliffhang: design system and screens

Theme: **Cinematic black** (chosen 15 Dec 2026, replaces Midnight Violet; the colour table below is out of date, `app/lib/core/theme.dart` is the source of truth: near-black background, red `#E3243B` for actions, gold `#F5C14B` for coins, Inter for text, Anton for show titles, 8 to 12 px corners, red tile icon with a white "C" and play mark). Patterns studied in DramaBox, VibeShort and NetShort: guest-first entry straight into a story, a vertical swipe feed, a right-hand action rail, an episode grid with lock badges, a bottom unlock sheet, a daily check-in strip and a pass screen. Cliffhang uses the patterns, not their names, art or layouts, and has a fairer model: no coin store, a visible monthly limit and clear pass terms.

Screenshots of every screen in light and dark are in `app/test/screens/goldens/`. Regenerate them with `flutter test test/screens --update-goldens`.

## 1. Colours

| Token | Dark | Light | Use |
|---|---|---|---|
| Background | `#0E0B1A` | `#F7F5FF` | Page |
| Surface 1 | `#1B1630` | `#FFFFFF` | Cards, sheets |
| Surface 2 | `#251E42` | `#EFEBFF` | Chips, inputs, locked tiles |
| Line | `#332A5C` | `#E0D9FA` | Borders, dividers |
| Text | `#F4F1FF` | `#16112B` | Main text |
| Muted | `#B9B2D6` | `#5E5780` | Secondary text |
| Primary (violet) | `#6D4AFF` | `#5B3BF0` | Main buttons, selected states |
| Accent (mint) | `#5EEAD4` | `#0E9F8A` | Coins, progress, active tab, highlights |
| Success | `#8FE3A8` | `#1F9D55` | Done states |
| Danger | `#FF9AA8` | `#D6334A` | Errors, delete |

All text colours pass contrast checks in both themes (`test/theme_test.dart`).

**Theme setting:** Profile > Appearance offers Device default (the default), Light and Dark. Video screens and their sheets are always dark.

## 2. Type, shape and motion

- **Font:** Sora, bundled in the app (`assets/fonts`, Open Font License). Headings 700, body 400/500.
- **Shape:** pill buttons and chips; 22 to 28 px corners on cards and sheets.
- **Motion:** 180 to 250 ms eases; coin balance refreshes after a reward; like has a small pop.
- **Icons:** rounded Material icons. Lock badge on locked episodes.
- **Logo:** lower-case "cliffhang" wordmark with a mint dot; app icon is a white "c" with a mint dot on a violet gradient (`docs/assets/play-store-icon-512.png` for the Play listing).
- **Copy:** short and warm, and always says exactly what a tap costs.

## 3. Navigation

Bottom bar with five tabs: **For You** (opens here), **Discover**, **Rewards**, **My List**, **Profile**. The bar turns dark on For You.

Full-screen pages on top: Player, Show, Search, Passes, UPI payment status, Coin history, Help, Grievance officer, Appearance.

## 4. Screens

- **Splash:** wordmark on the dark background while a silent guest sign-in runs. Friendly retry if offline.
- **For You:** one show per page, playing the episode this viewer should watch next. Right rail: like, save, episodes, share. Bottom left: genre chip, "Episode 3 · Free", title, two-line synopsis. A one-time swipe hint. On first open, Android's own notification permission box appears straight away, with no screen of ours before it.
- **Player:** one page per episode, auto-advances. Locked episodes show the **Unlock sheet**: coin price, coins left this month, "Unlock for 20 coins", and "Get a pass". Optional auto-unlock (Profile). Interstitial ads only between episodes, never during one, and skipped right after a rewarded ad.
- **Discover:** search bar, genre chips, featured carousel, continue watching (with progress bar), trending with big rank numbers, and admin-made rows.
- **Show:** banner, title, rating and genre chips, synopsis, Play/Continue button, save button, episode grid (locks on locked episodes, "first 10 free" line).
- **Rewards:** coin balance card, 7-day check-in strip (20 a day, 100 on day 7; a missed day starts again), watch-an-ad card (+20), this month's unlock meter (10 a month, resets on the 1st), recent coin history, "how coins work".
- **My List:** Saved and Continue watching tabs.
- **Passes:** weekly and monthly pass cards, what a pass gives. Play build buys through Google Play; UPI build pays with any UPI app and then shows the order status.
- **Profile:** account card (guest ID, tap to copy), pass status, "Turn on notifications" row (opens phone settings), Appearance, Family-safe mode, Auto-unlock, Coin history, Help and support (FAQ and tickets), Grievance officer, Privacy, Terms, Delete my account.

## 5. Admin panel

Same palette and Sora, with its own light/dark/system switch. Left sidebar: Dashboard, Shows, Home rows, Users, Payments, Support, Deletions, Settings, Admins. Tables with filters, modals for anything that changes money or coins, and toasts for results.
