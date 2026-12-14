import type { Metadata } from "next";
import Link from "next/link";

import { PolicyPage } from "@/components/chrome";
import { site } from "@/lib/site";

export const metadata: Metadata = { title: "Coins, Rewards and Passes" };

export default function CoinsAndPasses() {
  const c = site.coins;
  return (
    <PolicyPage title="Coins, Rewards and Passes" intro="Exactly how free episodes, coins, the monthly unlock limit and passes work.">
      <h2>1. Free episodes</h2>
      <p>
        The first {c.freeEpisodes} episodes of a show are usually free and have no ads during playback. Some shows may have a different number of free
        episodes; the app always marks which episodes are locked before you watch.
      </p>

      <h2>2. Earning coins</h2>
      <table>
        <thead><tr><th>How</th><th>Coins</th></tr></thead>
        <tbody>
          <tr><td>Watch a rewarded ad to the end</td><td>{c.perAd}</td></tr>
          <tr><td>Daily check-in, days 1 to 6</td><td>{c.perCheckin} a day</td></tr>
          <tr><td>Daily check-in, day 7</td><td>{c.day7}</td></tr>
        </tbody>
      </table>
      <ul>
        <li>Missing a day starts the check-in streak again from day 1. Days follow India time (IST).</li>
        <li>Rewarded-ad coins are given only after the ad network confirms you watched the whole ad. How many rewarded ads are available depends on the ad network.</li>
        <li>Coins are added by our servers. If coins don&rsquo;t appear after a reward, wait a minute and reopen Rewards; if they still don&rsquo;t, contact support.</li>
      </ul>

      <h2>3. Spending coins</h2>
      <ul>
        <li>Unlocking a locked episode costs {c.unlockCost} coins unless the app shows a different price. Once unlocked, it stays unlocked for your account.</li>
        <li>You can unlock up to <strong>{c.monthlyUnlockCap} episodes a month</strong> with coins. The limit resets on the 1st of each month (IST). You can keep earning coins after reaching the limit; they wait in your balance.</li>
        <li>With Auto-unlock on (Profile), the app spends coins on the next locked episode without asking, as long as you have enough coins and unlocks left.</li>
      </ul>

      <h2>4. What coins are not</h2>
      <ul>
        <li>Coins are a free promotional reward. They are <strong>not money</strong>, cannot be bought, sold, transferred, gifted or exchanged for cash or anything outside the app.</li>
        <li>Coins are tied to your account. They are lost if you delete your account, and may be removed if earned by cheating (see the <Link href="/terms">Terms of Use</Link>).</li>
        <li>Coins don&rsquo;t expire today. If we ever introduce expiry or change coin amounts, we will tell you in the app at least 30 days before.</li>
      </ul>

      <h2>5. Passes</h2>
      <table>
        <thead><tr><th>Pass</th><th>Length</th><th>Price</th></tr></thead>
        <tbody>
          {site.passes.map((p) => (
            <tr key={p.name}><td>{p.name}</td><td>{p.days} days</td><td>{p.price}</td></tr>
          ))}
        </tbody>
      </table>
      <ul>
        <li>A pass unlocks every episode, removes all ads and has no monthly unlock limit while it is active.</li>
        <li><strong>Google Play passes</strong> renew automatically until cancelled in Google Play.</li>
        <li><strong>UPI passes</strong> are one-time and do not renew. Buying another adds its days to the end of your current pass.</li>
        <li>Prices may change. A new price never applies to a period you already paid for, and Google Play will tell you before a renewal price changes.</li>
        <li>Cancellations and refunds are covered by the <Link href="/refunds">Refund and Cancellation Policy</Link>.</li>
      </ul>
    </PolicyPage>
  );
}
