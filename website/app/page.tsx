import Link from "next/link";

import { PlayButton } from "@/components/chrome";
import { site } from "@/lib/site";

const c = site.coins;

function Phone() {
  return (
    <div className="relative mx-auto w-[260px] rounded-[42px] border border-line bg-black p-3 shadow-[0_40px_120px_-30px_rgba(109,74,255,0.55)]">
      <div className="relative h-[520px] overflow-hidden rounded-[32px] bg-gradient-to-b from-[#3a2d5c] via-[#1a1428] to-[#07050c]">
        <div className="absolute inset-x-0 top-0 flex items-center justify-between px-4 pt-4 text-xs font-semibold">
          <span>For You</span>
          <span className="rounded-full bg-black/40 px-2 py-1 text-accent">⚡ 140</span>
        </div>
        <div className="absolute right-3 bottom-28 flex flex-col items-center gap-4 text-[10px] text-white/80">
          {["♥", "▣", "☰", "↗"].map((i) => (
            <span key={i} className="grid size-9 place-items-center rounded-full bg-black/40 text-base">{i}</span>
          ))}
        </div>
        <div className="absolute inset-x-0 bottom-0 p-4">
          <div className="flex gap-2 text-[10px] font-semibold">
            <span className="rounded-full bg-accent px-2 py-1 text-[#0b1f1c]">Drama</span>
            <span className="rounded-full bg-white/15 px-2 py-1">Episode 3 · Free</span>
          </div>
          <p className="mt-2 text-lg font-bold">Aakhri Chitthi</p>
          <p className="mt-1 text-xs text-white/70">A letter that should never have arrived, and a family secret that won&rsquo;t stay buried.</p>
          <div className="mt-3 h-1 rounded-full bg-white/15"><div className="h-1 w-2/5 rounded-full bg-accent" /></div>
        </div>
      </div>
    </div>
  );
}

const features = [
  { t: `First ${c.freeEpisodes} episodes free`, d: "Start every show without paying or watching an ad. Most stories hook you in the first minute." },
  { t: "Coins you earn, never buy", d: `Get ${c.perAd} coins for a short ad, ${c.perCheckin} a day for checking in and ${c.day7} on day 7. One locked episode costs ${c.unlockCost} coins.` },
  { t: "No ads during episodes", d: "Ads only ever show between episodes, never in the middle of a scene." },
  { t: "Passes from ₹49", d: "Want everything at once? A 7-day pass is ₹49 and a 30-day pass is ₹149. No coin limits, no ads." },
];

const steps = [
  { n: "1", t: "Open and watch", d: "No sign-up. The app opens straight into a story." },
  { n: "2", t: "Swipe for the next", d: "Episodes are 2 to 5 minutes, made for your phone." },
  { n: "3", t: "Unlock your way", d: `Use coins you earned (up to ${c.monthlyUnlockCap} unlocks a month) or get a pass.` },
];

const faqs = [
  { q: "Is Cliffhang free?", a: `Yes. The first ${c.freeEpisodes} episodes of every show are free, and you can unlock more with coins you earn by checking in daily or watching a short ad. Passes are optional.` },
  { q: "Can I buy coins?", a: "No. Coins are only earned, never sold, so nobody can pay to get ahead of the story. You can see every coin you earned and spent in the app." },
  { q: "Why is there a monthly unlock limit?", a: `Coin unlocks are capped at ${c.monthlyUnlockCap} a month so the rewards stay fair for everyone. The limit resets on the 1st of every month, and a pass removes it.` },
  { q: "How do I cancel a pass?", a: "Passes bought through Google Play can be cancelled any time in Google Play > Payments & subscriptions. Passes paid with UPI never renew by themselves, so there is nothing to cancel." },
  { q: "Is Cliffhang safe for my family?", a: "Every show carries an age rating. Turn on Family-safe mode in Profile to hide shows rated 16+ and A." },
  { q: "How do I delete my account?", a: "In the app, go to Profile > Delete my account, or follow the steps on our account deletion page." },
];

export default function Home() {
  return (
    <main>
      <section className="relative overflow-hidden">
        <div className="pointer-events-none absolute -top-40 left-1/2 size-[900px] -translate-x-1/2 rounded-full bg-[radial-gradient(closest-side,rgba(109,74,255,0.35),transparent)]" />
        <div className="relative mx-auto grid max-w-6xl items-center gap-14 px-5 py-20 md:grid-cols-[1.15fr_1fr] md:py-28">
          <div>
            <p className="inline-flex rounded-full border border-line bg-surface px-3 py-1 text-xs font-semibold text-accent">Original Hindi short dramas</p>
            <h1 className="mt-5 text-5xl font-extrabold leading-[1.05] tracking-tight sm:text-6xl">
              Real stories.<br />Fair price.
            </h1>
            <p className="mt-6 max-w-lg text-lg text-muted">
              Love, revenge, family secrets and twists you won&rsquo;t see coming, told in 2 to 5 minute episodes made for your phone.
              The first {c.freeEpisodes} episodes of every show are free.
            </p>
            <div className="mt-8 flex flex-wrap items-center gap-4">
              <PlayButton />
              <Link href="#how-it-works" className="text-sm font-semibold text-muted hover:text-text">How it works →</Link>
            </div>
          </div>
          <Phone />
        </div>
      </section>

      <section className="mx-auto max-w-6xl px-5">
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {features.map((f) => (
            <div key={f.t} className="rounded-3xl border border-line bg-surface p-6">
              <p className="font-semibold">{f.t}</p>
              <p className="mt-2 text-sm leading-relaxed text-muted">{f.d}</p>
            </div>
          ))}
        </div>
      </section>

      <section id="how-it-works" className="mx-auto max-w-6xl scroll-mt-24 px-5 pt-24">
        <h2 className="text-3xl font-bold tracking-tight sm:text-4xl">How it works</h2>
        <div className="mt-10 grid gap-6 md:grid-cols-3">
          {steps.map((s) => (
            <div key={s.n} className="rounded-3xl bg-gradient-to-br from-[#2a1a80] to-[#140f26] p-7">
              <span className="grid size-10 place-items-center rounded-full bg-accent font-bold text-[#0b1f1c]">{s.n}</span>
              <p className="mt-5 text-lg font-semibold">{s.t}</p>
              <p className="mt-2 text-sm text-muted">{s.d}</p>
            </div>
          ))}
        </div>
      </section>

      <section className="mx-auto max-w-6xl px-5 pt-24">
        <div className="rounded-[32px] border border-line bg-surface p-8 sm:p-12">
          <h2 className="text-3xl font-bold tracking-tight">Passes</h2>
          <p className="mt-2 text-muted">Every episode, no ads, no monthly limit.</p>
          <div className="mt-8 grid gap-4 sm:grid-cols-2">
            {site.passes.map((p) => (
              <div key={p.name} className="rounded-3xl border border-line bg-bg p-6">
                <p className="font-semibold">{p.name}</p>
                <p className="mt-2 text-4xl font-extrabold">{p.price}</p>
                <p className="mt-1 text-sm text-muted">{p.days} days of everything</p>
              </div>
            ))}
          </div>
          <p className="mt-6 text-xs text-faint">
            Prices are in Indian rupees (INR). See the <Link href="/coins-and-passes" className="underline">Coins, Rewards and Passes</Link> rules and the{" "}
            <Link href="/refunds" className="underline">Refund and Cancellation Policy</Link>.
          </p>
        </div>
      </section>

      <section id="faq" className="mx-auto max-w-3xl scroll-mt-24 px-5 pt-24">
        <h2 className="text-3xl font-bold tracking-tight sm:text-4xl">Questions</h2>
        <div className="mt-8 divide-y divide-line border-y border-line">
          {faqs.map((f) => (
            <details key={f.q} className="group py-5">
              <summary className="flex cursor-pointer list-none items-center justify-between font-semibold">
                {f.q}
                <span className="text-accent transition group-open:rotate-45">+</span>
              </summary>
              <p className="mt-3 text-muted">{f.a}</p>
            </details>
          ))}
        </div>
      </section>

      <section className="mx-auto max-w-6xl px-5 pt-24 text-center">
        <h2 className="text-3xl font-bold tracking-tight sm:text-4xl">Your next story is one swipe away.</h2>
        <div className="mt-8 flex justify-center"><PlayButton /></div>
      </section>
    </main>
  );
}
