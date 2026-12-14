import type { Metadata } from "next";
import { Sora } from "next/font/google";
import "./globals.css";

import { Footer, Header } from "@/components/chrome";
import { site } from "@/lib/site";

const sora = Sora({ variable: "--font-sora", subsets: ["latin"], weight: ["400", "500", "600", "700", "800"] });

export const metadata: Metadata = {
  metadataBase: new URL(site.url),
  title: { default: "Cliffhang: Hindi short dramas, real stories at a fair price", template: "%s | Cliffhang" },
  description:
    "Watch original Hindi vertical short dramas in 2 to 5 minute episodes. The first 10 episodes of every show are free, and you earn coins instead of buying them.",
  openGraph: {
    title: "Cliffhang: Hindi short dramas",
    description: "Original Hindi vertical dramas. First 10 episodes free. Coins you earn, never buy.",
    url: site.url,
    siteName: "Cliffhang",
    locale: "en_IN",
    type: "website",
  },
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="en" className={`${sora.variable}`}>
      <body className="min-h-screen">
        <Header />
        {children}
        <Footer />
      </body>
    </html>
  );
}
