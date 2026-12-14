import type { MetadataRoute } from "next";

import { policies, site } from "@/lib/site";

export default function sitemap(): MetadataRoute.Sitemap {
  return [{ url: site.url, priority: 1 }, ...policies.map((p) => ({ url: `${site.url}${p.href}`, priority: 0.5 }))];
}
