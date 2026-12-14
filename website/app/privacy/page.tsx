import type { Metadata } from "next";
import Link from "next/link";

import { PolicyPage } from "@/components/chrome";
import { site } from "@/lib/site";

export const metadata: Metadata = { title: "Privacy Policy" };

export default function Privacy() {
  const g = site.grievanceOfficer;
  return (
    <PolicyPage
      title="Privacy Policy"
      intro="This policy explains what information the Cliffhang app and website collect, why, who we share it with, and the choices and rights you have."
    >
      <p>
        Cliffhang (&ldquo;Cliffhang&rdquo;, &ldquo;we&rdquo;, &ldquo;us&rdquo;) is operated by <strong>{site.operator}</strong>, {site.address}. We are the
        data fiduciary for the personal data described here under India&rsquo;s Digital Personal Data Protection Act, 2023 (&ldquo;DPDP Act&rdquo;) and
        the Information Technology Act, 2000 and its rules. This policy covers the Cliffhang Android app (package {site.packageName}) and this website.
      </p>

      <h2>1. The short version</h2>
      <ul>
        <li>You can watch without creating an account. We give your phone an anonymous guest account.</li>
        <li>We collect what we need to run the app: what you watch, your coins, your passes and payments, and basic device information.</li>
        <li>We use advertising and measurement tools from Google and Meta, which use your phone&rsquo;s advertising ID. You can reset or delete that ID in your phone&rsquo;s settings.</li>
        <li>We never sell your personal data.</li>
        <li>You can delete your account and data at any time from the app or by writing to us.</li>
      </ul>

      <h2>2. Information we collect</h2>
      <h3>Information the app creates when you use it</h3>
      <ul>
        <li><strong>Guest account:</strong> an anonymous account ID and a random ID created for your installation of the app. We don&rsquo;t ask for your name, email or phone number to watch.</li>
        <li><strong>Viewing activity:</strong> shows and episodes you open, how far you watched, likes, saved shows, searches, and settings such as Family-safe mode and your theme.</li>
        <li><strong>Coins and rewards:</strong> your coin balance and history, daily check-ins, rewarded ads you completed, and episodes you unlocked.</li>
        <li><strong>Passes and payments:</strong> which pass you bought, when it started and ends, and the payment status. For Google Play purchases we receive a purchase record from Google Play through RevenueCat; we never see your card or bank details. For UPI payments we record the order number, amount, the result your UPI app reports and the 12-digit UPI reference (UTR) you enter; we never see your UPI PIN or bank account details.</li>
        <li><strong>Support messages:</strong> what you write to us and any contact detail you choose to give.</li>
      </ul>
      <h3>Information from your device</h3>
      <ul>
        <li><strong>Device and app information:</strong> phone model, Android version, app version, language, approximate location derived from IP address (country or city level), and network information.</li>
        <li><strong>Advertising ID:</strong> the resettable Android advertising ID, used by Google AdMob and Meta for ads and to measure which ads led to app installs.</li>
        <li><strong>Notification token:</strong> if you allow notifications, a token from Firebase Cloud Messaging so we can send you new-episode and check-in reminders.</li>
        <li><strong>Diagnostics:</strong> crash reports and performance data through Firebase Crashlytics.</li>
      </ul>
      <h3>Information on this website</h3>
      <p>This website does not use advertising cookies and has no login. Our hosting provider records standard server logs (IP address, browser type, pages visited) for security.</p>

      <h2>3. Why we use your information</h2>
      <table>
        <thead><tr><th>Purpose</th><th>Information used</th></tr></thead>
        <tbody>
          <tr><td>Run the app: play episodes, remember where you stopped, show your saved shows</td><td>Guest account, viewing activity, device information</td></tr>
          <tr><td>Run coins, check-ins, unlocks and the monthly unlock limit, and prevent fraud</td><td>Coins and rewards, rewarded-ad confirmations, guest account</td></tr>
          <tr><td>Sell and verify passes, and handle refunds</td><td>Passes and payments</td></tr>
          <tr><td>Show ads between episodes and rewarded ads you choose to watch</td><td>Advertising ID, device information, approximate location</td></tr>
          <tr><td>Measure our own advertising, for example on Facebook and Instagram, and learn which ads bring people to the app</td><td>Advertising ID, app install and in-app events (such as app opens, episodes watched and pass purchases)</td></tr>
          <tr><td>Send notifications you allowed</td><td>Notification token</td></tr>
          <tr><td>Fix bugs and improve the app</td><td>Diagnostics, viewing activity in summary form</td></tr>
          <tr><td>Answer support requests and grievances</td><td>Support messages, guest account</td></tr>
          <tr><td>Meet legal duties, such as tax, accounting and responding to lawful requests</td><td>Payments and records the law requires us to keep</td></tr>
        </tbody>
      </table>
      <p>
        By installing and using the app you consent to this processing. Where the law lets us rely on a legitimate use instead of consent (for example
        to provide a service you asked for or to meet a legal duty), we do so. You can withdraw consent at any time as described in section 7; this
        does not affect processing that already happened.
      </p>

      <h2>4. Who we share information with</h2>
      <p>We share information only with service providers who process it for us under contract, and only what each needs:</p>
      <table>
        <thead><tr><th>Provider</th><th>What they do</th></tr></thead>
        <tbody>
          <tr><td>Supabase</td><td>Database, guest accounts and server functions (servers in Mumbai, India)</td></tr>
          <tr><td>Bunny.net (BunnyWay d.o.o.)</td><td>Video hosting and delivery</td></tr>
          <tr><td>Google (Firebase, AdMob, Google Play)</td><td>Analytics, crash reports, notifications, ads, app distribution and Play purchases</td></tr>
          <tr><td>Meta Platforms (Meta SDK)</td><td>Measuring and improving our ads on Facebook and Instagram</td></tr>
          <tr><td>RevenueCat</td><td>Managing Google Play pass purchases</td></tr>
          <tr><td>Your UPI app and bank</td><td>Processing UPI payments you start (we only receive the result)</td></tr>
          <tr><td>Vercel</td><td>Hosting this website and our admin tools</td></tr>
        </tbody>
      </table>
      <p>
        Google and Meta may also use data they collect through their tools under their own policies. See{" "}
        <a href="https://policies.google.com/technologies/partner-sites">how Google uses information from apps that use its services</a> and{" "}
        <a href="https://www.facebook.com/privacy/policy/">Meta&rsquo;s Privacy Policy</a>.
      </p>
      <p>
        We may also disclose information when required by law, court order or a lawful request from a government authority, to protect the rights,
        safety and property of our users or the public, or as part of a merger or sale of the business (in which case this policy continues to apply).
        <strong> We do not sell personal data.</strong>
      </p>

      <h2>5. Where your data is stored</h2>
      <p>
        Our main database is in India. Some providers (Google, Meta, Bunny.net, RevenueCat, Vercel) may process data on servers outside India. We use
        providers who protect data with industry-standard security, and we transfer data only as permitted by Indian law.
      </p>

      <h2>6. How long we keep it</h2>
      <ul>
        <li>Account, viewing and coin data: while your account exists. When you delete your account, we delete it within 30 days.</li>
        <li>Payment and pass records: up to 8 years, because tax and accounting laws require it, even after account deletion.</li>
        <li>Support messages and grievances: up to 3 years after they are closed.</li>
        <li>Crash and analytics data: as set by Google and Meta, usually up to 14 to 26 months.</li>
        <li>Guest accounts that are never used again may be deleted after 24 months of inactivity.</li>
      </ul>

      <h2>7. Your choices and rights</h2>
      <p>Under the DPDP Act you have the right to:</p>
      <ul>
        <li>get a summary of the personal data we hold about you and how we use it;</li>
        <li>have inaccurate data corrected or completed;</li>
        <li>have your data erased, which you can do yourself in the app under Profile &gt; Delete my account (see <Link href="/delete-account">Delete your account and data</Link>);</li>
        <li>withdraw consent, which you can do by deleting your account, turning off notifications in your phone settings, and resetting or deleting your advertising ID in your phone&rsquo;s Google settings;</li>
        <li>nominate another person to exercise these rights if you die or become unable to; and</li>
        <li>raise a grievance with us, and if you are not satisfied, complain to the Data Protection Board of India.</li>
      </ul>
      <p>
        <strong>Ads choices:</strong> on Android, open Settings &gt; Google &gt; Ads (or Settings &gt; Privacy &gt; Ads) to reset or delete your
        advertising ID. After you delete it, ads are no longer personalised using that ID. You can also manage ads you see on Facebook and Instagram in
        Meta&rsquo;s Ad Preferences.
      </p>
      <p>To use any of these rights, write to <strong>{site.privacyEmail}</strong> from the app&rsquo;s Help screen so we can match your guest account. We reply within 30 days.</p>

      <h2>8. Children</h2>
      <p>
        Cliffhang is meant for adults. If you are under 18, you may use the app only with the consent and supervision of a parent or guardian, and we
        do not knowingly use the data of anyone under 18 for personalised advertising or behavioural tracking. If you believe a child has used
        Cliffhang without a parent&rsquo;s consent, write to us and we will delete the account. Parents can turn on Family-safe mode, see{" "}
        <Link href="/content-ratings">Content Ratings and Parental Controls</Link>.
      </p>

      <h2>9. Security</h2>
      <p>
        Data is encrypted in transit (HTTPS). Coins, unlocks and passes are decided only on our servers, access to our systems is limited to staff who
        need it, and video links for locked episodes expire after a few hours. No system is perfectly secure; if a breach affects you, we will tell you
        and the Data Protection Board of India as the law requires.
      </p>

      <h2>10. Changes to this policy</h2>
      <p>We may update this policy. We will post the new version here with a new effective date, and tell you in the app if the change is important.</p>

      <h2>11. Contact and grievance officer</h2>
      <p>
        Questions about privacy: <strong>{site.privacyEmail}</strong>.<br />
        Grievance Officer: <strong>{g.name}</strong>, {g.email}, {g.address}. We acknowledge grievances within 24 hours and resolve them within 15
        days. See <Link href="/grievance">Grievance Redressal</Link>.
      </p>
    </PolicyPage>
  );
}
