import type { Metadata } from "next";
import Link from "next/link";

import { PolicyPage } from "@/components/chrome";
import { site } from "@/lib/site";

export const metadata: Metadata = { title: "Refund and Cancellation Policy" };

export default function Refunds() {
  return (
    <PolicyPage title="Refund and Cancellation Policy" intro="How to cancel a pass, when you can get your money back, and how long refunds take.">
      <h2>1. What you can pay for</h2>
      <p>
        The only thing you can pay for in Cliffhang is a pass: {site.passes.map((p) => `${p.name} (${p.days} days, ${p.price})`).join(" or ")}. Coins
        cannot be bought, so there are no coin refunds. Prices are in Indian rupees.
      </p>

      <h2>2. Passes bought through Google Play</h2>
      <ul>
        <li><strong>Renewal:</strong> Google Play passes are subscriptions that renew automatically at the end of each period until you cancel.</li>
        <li><strong>Cancelling:</strong> open Google Play &gt; Profile &gt; Payments &amp; subscriptions &gt; Subscriptions &gt; Cliffhang &gt; Cancel. You keep access until the end of the period you already paid for. Uninstalling the app does not cancel.</li>
        <li><strong>Refunds:</strong> Google processes payments made through Google Play. Within 48 hours of a charge you can request a refund directly from Google Play. After that, write to us at {site.supportEmail} with your Google Play order number and we will review it; where we approve a refund, Google returns the money to your original payment method.</li>
      </ul>

      <h2>3. Passes paid with UPI (Cliffhang app from our website)</h2>
      <ul>
        <li><strong>No auto-renewal:</strong> UPI passes are one-time payments for a fixed number of days. They never renew or charge you again, so there is nothing to cancel.</li>
        <li><strong>Activation:</strong> after you pay, we check the payment and turn the pass on. This usually happens within a few hours and at most within 48 hours.</li>
        <li><strong>Money debited but pass not active:</strong> if your bank shows the payment but your pass isn&rsquo;t on within 48 hours, write to us with your order number (shown in the app) and 12-digit UTR. If we cannot confirm and activate the pass, we refund the full amount.</li>
        <li><strong>Duplicate or wrong amount:</strong> if you were charged twice for the same order or more than the price shown, we refund the extra amount in full.</li>
        <li><strong>Change of mind:</strong> once a pass is active, it is not refundable for change of mind or unused days, except where required by law or where a technical problem on our side stopped you from watching for a large part of the pass period.</li>
      </ul>

      <h2>4. How long refunds take</h2>
      <p>
        Approved UPI refunds are sent back to the same UPI account within 5 to 7 working days. Google Play refunds follow Google&rsquo;s timelines
        for your payment method. If a refund is approved, the related pass days are removed.
      </p>

      <h2>5. Deleting your account</h2>
      <p>Deleting your account ends any active pass immediately without a refund for the remaining days. Cancel a Google Play subscription separately in Google Play so you are not charged again.</p>

      <h2>6. How to ask</h2>
      <p>
        In the app, open Profile &gt; Help and support, or email {site.supportEmail}. Include your account ID (Profile, tap to copy), the order
        number or Google Play order ID, and the UTR for UPI payments. If you are unhappy with our answer, see{" "}
        <Link href="/grievance">Grievance Redressal</Link>.
      </p>
    </PolicyPage>
  );
}
