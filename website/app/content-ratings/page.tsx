import type { Metadata } from "next";
import Link from "next/link";

import { PolicyPage } from "@/components/chrome";

export const metadata: Metadata = { title: "Content Ratings and Parental Controls" };

export default function ContentRatings() {
  return (
    <PolicyPage
      title="Content Ratings and Parental Controls"
      intro="Every Cliffhang show is rated before release, following the Code of Ethics for online curated content under India's IT Rules, 2021."
    >
      <h2>1. Ratings</h2>
      <table>
        <thead><tr><th>Rating</th><th>Meaning</th></tr></thead>
        <tbody>
          <tr><td>U</td><td>Suitable for all ages.</td></tr>
          <tr><td>U/A 7+</td><td>Suitable for viewers aged 7 and above, with parental guidance for younger children.</td></tr>
          <tr><td>U/A 13+</td><td>Suitable for viewers aged 13 and above, with parental guidance for younger children.</td></tr>
          <tr><td>U/A 16+</td><td>Suitable for viewers aged 16 and above, with parental guidance for younger viewers.</td></tr>
          <tr><td>A</td><td>Adults only (18+).</td></tr>
        </tbody>
      </table>
      <p>
        The rating appears on each show&rsquo;s page in the app, together with content descriptors where they apply (for example violence, strong
        language, mature themes or substance use). Ratings consider themes, violence, language, sex and nudity, drug and substance use, and horror,
        judged against the context of the story.
      </p>

      <h2>2. Family-safe mode</h2>
      <p>
        Turn on <strong>Profile &gt; Family-safe mode</strong> to hide every show rated U/A 16+ and A from the feed, Discover, search and lists on that
        device. Parents should keep an eye on what children watch and use Family-safe mode on phones children use.
      </p>

      <h2>3. What we don&rsquo;t publish</h2>
      <p>
        We don&rsquo;t publish content that is prohibited by Indian law, including content that threatens the sovereignty and integrity of India,
        promotes violence against any community, is obscene under the law, or involves children in any sexual or harmful way.
      </p>

      <h2>4. Complaints about content</h2>
      <p>
        If you think a show is wrongly rated or breaks the law or these standards, tell us through <Link href="/grievance">Grievance Redressal</Link>.
        We acknowledge complaints within 24 hours and decide within 15 days.
      </p>
    </PolicyPage>
  );
}
