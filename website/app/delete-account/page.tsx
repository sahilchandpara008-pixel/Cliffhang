import type { Metadata } from "next";
import Link from "next/link";

import { PolicyPage } from "@/components/chrome";
import { site } from "@/lib/site";

export const metadata: Metadata = { title: "Delete Your Account and Data" };

export default function DeleteAccount() {
  return (
    <PolicyPage
      title="Delete Your Account and Data"
      intro="You can delete your Cliffhang account and its data at any time, from the app or by writing to us. This page also serves as our data deletion instructions for Google Play and Meta."
    >
      <h2>1. Delete from the app (fastest)</h2>
      <ol>
        <li>Open Cliffhang.</li>
        <li>Go to <strong>Profile</strong> and scroll to the bottom.</li>
        <li>Tap <strong>Delete my account</strong> and confirm.</li>
      </ol>
      <p>Your request reaches us straight away and your account is deleted within 30 days. You can keep using the app until then; after deletion, opening the app starts a brand-new guest account.</p>

      <h2>2. Delete without the app</h2>
      <p>
        If you no longer have the app, email <strong>{site.privacyEmail}</strong> with the subject &ldquo;Delete my Cliffhang account&rdquo;. Include
        your account ID if you have it (Profile, tap to copy), or the Google Play order ID or UPI order number of any pass you bought, so we can find
        the right account. We confirm by email and delete within 30 days.
      </p>

      <h2>3. What gets deleted</h2>
      <ul>
        <li>Your guest account and installation ID</li>
        <li>Watch history, progress, likes, saved shows and settings</li>
        <li>Coin balance and history, check-ins and unlocked episodes</li>
        <li>Notification tokens and support messages</li>
      </ul>

      <h2>4. What we keep, and for how long</h2>
      <ul>
        <li>Records of pass purchases and payments, for up to 8 years, because tax and accounting laws require it. They are kept separately and used only for that purpose.</li>
        <li>Records we must keep to handle an open dispute, grievance or legal claim, until it is resolved.</li>
        <li>Data held by Google, Meta or other providers under their own policies; you can also delete your advertising ID in your phone&rsquo;s Google settings.</li>
      </ul>

      <h2>5. Before you delete</h2>
      <p>
        Deleting ends any active pass and removes your coins, and this can&rsquo;t be undone. Cancel a Google Play subscription in Google Play
        separately so you aren&rsquo;t charged again. See the <Link href="/refunds">Refund and Cancellation Policy</Link>.
      </p>
    </PolicyPage>
  );
}
