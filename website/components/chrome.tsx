import Link from "next/link";

import { policies, site } from "@/lib/site";

export function Wordmark({ className = "" }: { className?: string }) {
  return (
    <span className={`inline-flex items-end gap-1 font-bold tracking-tight ${className}`}>
      cliffhang<span className="mb-[0.32em] inline-block size-[0.32em] rounded-full bg-accent" />
    </span>
  );
}

export function PlayButton({ className = "" }: { className?: string }) {
  return (
    <a
      href={site.playStoreUrl}
      className={`inline-flex items-center gap-3 rounded-full bg-primary px-6 py-3.5 font-semibold text-white transition hover:bg-primary-hi ${className}`}
    >
      <svg viewBox="0 0 24 24" className="size-5" fill="currentColor" aria-hidden="true">
        <path d="M3.6 2.2a1.5 1.5 0 0 0-.6 1.2v17.2c0 .5.2.9.6 1.2L13.4 12 3.6 2.2Zm11.2 8.4 2.7-2.7L5.4 1.1l9.4 9.5Zm0 2.8-9.4 9.5 12.1-6.8-2.7-2.7Zm5.6-3.2-2.4-1.4-3 3 3 3 2.4-1.4c.9-.5.9-1.7 0-2.2Z" />
      </svg>
      Get it on Google Play
    </a>
  );
}

export function Header() {
  return (
    <header className="sticky top-0 z-30 border-b border-line/60 bg-bg/80 backdrop-blur">
      <div className="mx-auto flex max-w-6xl items-center justify-between px-5 py-4">
        <Link href="/" aria-label="Cliffhang home"><Wordmark className="text-2xl" /></Link>
        <nav className="flex items-center gap-6 text-sm text-muted">
          <Link href="/#how-it-works" className="hidden hover:text-text sm:inline">How it works</Link>
          <Link href="/#faq" className="hidden hover:text-text sm:inline">FAQ</Link>
          <Link href="/contact" className="hidden hover:text-text sm:inline">Contact</Link>
          <a href={site.playStoreUrl} className="rounded-full bg-primary px-4 py-2 font-semibold text-white hover:bg-primary-hi">Get the app</a>
        </nav>
      </div>
    </header>
  );
}

export function Footer() {
  return (
    <footer className="mt-24 border-t border-line">
      <div className="mx-auto grid max-w-6xl gap-10 px-5 py-14 sm:grid-cols-[1.2fr_2fr]">
        <div>
          <Wordmark className="text-2xl" />
          <p className="mt-3 max-w-xs text-sm text-muted">{site.tagline} Original Hindi short dramas, made in-house.</p>
          <p className="mt-6 text-xs text-faint">Operated by {site.operator}</p>
        </div>
        <div className="grid gap-x-8 gap-y-2 text-sm sm:grid-cols-2">
          {policies.map((p) => (
            <Link key={p.href} href={p.href} className="text-muted hover:text-text">{p.title}</Link>
          ))}
        </div>
      </div>
      <div className="border-t border-line py-6 text-center text-xs text-faint">
        © 2026 Cliffhang. All rights reserved. Google Play and the Google Play logo are trademarks of Google LLC.
      </div>
    </footer>
  );
}

export function PolicyPage({ title, intro, children }: { title: string; intro?: string; children: React.ReactNode }) {
  return (
    <main className="mx-auto max-w-3xl px-5 py-14">
      <p className="text-sm font-semibold uppercase tracking-widest text-accent">Cliffhang policies</p>
      <h1 className="mt-3 text-3xl font-bold tracking-tight sm:text-4xl">{title}</h1>
      <p className="mt-3 text-sm text-faint">Effective from {site.effectiveDate}</p>
      {intro && <p className="mt-6 text-lg text-muted">{intro}</p>}
      <div className="prose-ch mt-6">{children}</div>
    </main>
  );
}
