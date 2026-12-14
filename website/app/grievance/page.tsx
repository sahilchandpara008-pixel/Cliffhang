import type { Metadata } from "next";

import { PolicyPage } from "@/components/chrome";
import { site } from "@/lib/site";

export const metadata: Metadata = { title: "Grievance Redressal" };

export default function Grievance() {
  const g = site.grievanceOfficer;
  return (
    <PolicyPage
      title="Grievance Redressal"
      intro="If you have a complaint about Cliffhang, its content, your data or a payment, here is who to contact and what happens next, as required by the Information Technology (Intermediary Guidelines and Digital Media Ethics Code) Rules, 2021, the Consumer Protection (E-Commerce) Rules, 2020 and the Digital Personal Data Protection Act, 2023."
    >
      <h2>1. Grievance Officer</h2>
      <table>
        <tbody>
          <tr><th>Name</th><td>{g.name}</td></tr>
          <tr><th>Designation</th><td>{g.designation}</td></tr>
          <tr><th>Email</th><td>{g.email}</td></tr>
          <tr><th>Address</th><td>{g.address}</td></tr>
          <tr><th>Operated by</th><td>{site.operator}</td></tr>
        </tbody>
      </table>

      <h2>2. How to raise a grievance</h2>
      <ul>
        <li>In the app: Profile &gt; Help and support &gt; write your complaint.</li>
        <li>By email to the Grievance Officer above.</li>
      </ul>
      <p>Please include your account ID (Profile, tap to copy), what happened, the show or episode if it is about content, and the order number or UTR if it is about a payment.</p>

      <h2>3. What happens next</h2>
      <ol>
        <li>We acknowledge your grievance within <strong>24 hours</strong> (48 hours for consumer complaints at the latest).</li>
        <li>We investigate and give you a decision within <strong>15 days</strong>.</li>
        <li>For complaints about content, if you are not satisfied, you may appeal to the self-regulating body for publishers under Rule 12, and then to the oversight mechanism of the Ministry of Information and Broadcasting, as set out in the IT Rules, 2021.</li>
        <li>For personal data complaints, if you are not satisfied, you may complain to the Data Protection Board of India.</li>
        <li>For consumer complaints you may also approach the National Consumer Helpline (1915) or a consumer commission.</li>
      </ol>
    </PolicyPage>
  );
}
