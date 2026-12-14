import type { Metadata } from "next";
import Link from "next/link";

import { PolicyPage } from "@/components/chrome";
import { site } from "@/lib/site";

export const metadata: Metadata = { title: "Contact Us" };

export default function Contact() {
  return (
    <PolicyPage title="Contact Us" intro="The quickest way to reach us is from the app: Profile > Help and support. We reply within 24 hours.">
      <table>
        <tbody>
          <tr><th>Support</th><td>{site.supportEmail}</td></tr>
          <tr><th>Privacy and data requests</th><td>{site.privacyEmail}</td></tr>
          <tr><th>Grievance Officer</th><td>{site.grievanceOfficer.name}, {site.grievanceOfficer.email}</td></tr>
          <tr><th>Operated by</th><td>{site.operator}</td></tr>
          <tr><th>Address</th><td>{site.address}</td></tr>
        </tbody>
      </table>
      <p>
        For payments, include your order number or Google Play order ID. For data deletion, see <Link href="/delete-account">Delete your account and
        data</Link>. For complaints, see <Link href="/grievance">Grievance Redressal</Link>.
      </p>
    </PolicyPage>
  );
}
