import type { Metadata } from "next";
import Link from "next/link";

import { PolicyPage } from "@/components/chrome";
import { site } from "@/lib/site";

export const metadata: Metadata = { title: "Terms of Use" };

export default function Terms() {
  return (
    <PolicyPage title="Terms of Use" intro="These terms are the agreement between you and Cliffhang when you use the Cliffhang app or website. Please read them; by using Cliffhang you agree to them.">
      <p>
        Cliffhang is operated by <strong>{site.operator}</strong>, {site.address} (&ldquo;Cliffhang&rdquo;, &ldquo;we&rdquo;, &ldquo;us&rdquo;). These
        terms include our <Link href="/privacy">Privacy Policy</Link>, <Link href="/coins-and-passes">Coins, Rewards and Passes</Link> rules,{" "}
        <Link href="/refunds">Refund and Cancellation Policy</Link> and <Link href="/content-ratings">Content Ratings and Parental Controls</Link>.
      </p>

      <h2>1. Who can use Cliffhang</h2>
      <p>
        You must be at least 18 years old, or use Cliffhang with the consent and supervision of a parent or guardian who accepts these terms for you.
        You must be able to enter a binding contract under Indian law. Cliffhang is offered for use in India.
      </p>

      <h2>2. Your account</h2>
      <ul>
        <li>When you open the app, we create an anonymous guest account linked to your installation. Your coins, passes and history live in that account.</li>
        <li>If you uninstall the app, clear its data or change phones, a guest account may not be recoverable. Keep your account ID (Profile, tap to copy) and share it with support if you need help.</li>
        <li>You are responsible for what happens on your device and account. Tell us at once if you think someone else is using it.</li>
      </ul>

      <h2>3. The service</h2>
      <ul>
        <li>Cliffhang streams original Hindi short dramas that we produce or license. Some episodes are free, others are locked and can be unlocked with earned coins or a pass.</li>
        <li>We may add, change or remove shows, episodes, features, prices, the number of free episodes, coin amounts and limits. Changes that affect a pass you already paid for will not reduce what you paid for during that pass period.</li>
        <li>Streaming needs an internet connection; your mobile operator may charge for data.</li>
        <li>We try to keep Cliffhang available but don&rsquo;t promise it will be uninterrupted or error-free.</li>
      </ul>

      <h2>4. Coins and passes</h2>
      <p>
        Coins are a free reward with no money value; they cannot be bought, sold, transferred or exchanged for cash. Passes give access to all episodes
        for a set time. Full rules are in <Link href="/coins-and-passes">Coins, Rewards and Passes</Link>, and refunds are covered by our{" "}
        <Link href="/refunds">Refund and Cancellation Policy</Link>.
      </p>

      <h2>5. Ads</h2>
      <p>
        Free use of Cliffhang is supported by ads. Ads may show between episodes and when you choose to watch a rewarded ad. Ads are provided by third
        parties such as Google AdMob, and we are not responsible for their content or for products they advertise.
      </p>

      <h2>6. Content and intellectual property</h2>
      <ul>
        <li>All shows, episodes, artwork, names, logos and the app itself belong to Cliffhang or its licensors and are protected by copyright and trademark law.</li>
        <li>We give you a personal, non-exclusive, non-transferable, revocable licence to stream content in the app for your own non-commercial viewing.</li>
        <li>You must not record, download (other than as the app allows), copy, re-upload, share links to locked content, sell, broadcast or publicly show any content.</li>
        <li>Shows are fiction. Characters and events are made up, and any resemblance to real people or events is coincidental unless stated.</li>
      </ul>

      <h2>7. Things you must not do</h2>
      <ul>
        <li>Cheat the coin or reward system, for example with scripts, emulators, multiple fake accounts, ad-blocking tricks or by faking ad views.</li>
        <li>Reverse engineer, modify, or interfere with the app, our servers or our security.</li>
        <li>Use Cliffhang for anything unlawful or to harm anyone, including by submitting false payment details or false UTR numbers.</li>
        <li>Use anyone else&rsquo;s account without permission.</li>
      </ul>
      <p>If you break these rules we may remove coins gained unfairly, cancel unlocks, and suspend or close the account. Where the law allows, we may do this without notice.</p>

      <h2>8. Feedback</h2>
      <p>If you send us ideas or suggestions, we may use them freely without paying you.</p>

      <h2>9. Disclaimers and limits on liability</h2>
      <p>
        Cliffhang is provided &ldquo;as is&rdquo;. To the extent the law allows, we are not liable for indirect or consequential loss, lost data or lost
        coins, and our total liability to you for any claim is limited to the amount you paid us in the 3 months before the claim. Nothing in these terms
        limits rights you have under the Consumer Protection Act, 2019 or other law that cannot be excluded.
      </p>

      <h2>10. Ending your use</h2>
      <p>
        You can stop using Cliffhang and delete your account at any time (see <Link href="/delete-account">Delete your account and data</Link>).
        Deleting your account removes your coins and any remaining pass time; see the <Link href="/refunds">Refund Policy</Link> first if you have an active
        pass. We may close accounts that break these terms or stay unused for 24 months.
      </p>

      <h2>11. Changes to these terms</h2>
      <p>We may update these terms. We will post the new version here and tell you in the app about important changes. Continuing to use Cliffhang after that means you accept them.</p>

      <h2>12. Law and disputes</h2>
      <p>
        These terms are governed by the laws of India. Please contact us first so we can try to solve any problem (see{" "}
        <Link href="/grievance">Grievance Redressal</Link>). Subject to that, the courts at {site.jurisdiction} have jurisdiction, without affecting your
        right to approach a consumer commission.
      </p>

      <h2>13. Contact</h2>
      <p>{site.operator}, {site.address}. Email: {site.supportEmail}.</p>
    </PolicyPage>
  );
}
