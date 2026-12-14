"use client";
import { Clapperboard, Coins, CreditCard, LifeBuoy, Users } from "lucide-react";
import Link from "next/link";
import { useState } from "react";

import { Card, cx, PageHeader, Select, Spinner, Stat, Table, Td, useLoad, ErrorNote, Empty } from "@/components/ui";
import { num } from "@/lib/format";
import { rpc } from "@/lib/supabase";

type Daily = { day: string; new_users: number; active_users: number; episode_starts: number; coin_unlocks: number; ad_rewards: number; checkins: number; new_plans: number };
type Dash = {
  users_total: number; active_plans: number; open_tickets: number; pending_deletions: number; coins_in_wallets: number;
  daily: Daily[]; top_shows: { show_id: string; title: string; starts: number }[];
};

const METRICS: { key: keyof Daily; label: string }[] = [
  { key: "active_users", label: "Active users" },
  { key: "new_users", label: "New users" },
  { key: "episode_starts", label: "Episode plays" },
  { key: "coin_unlocks", label: "Coin unlocks" },
  { key: "ad_rewards", label: "Rewarded ads" },
  { key: "checkins", label: "Check-ins" },
  { key: "new_plans", label: "New Play plans" },
];

export default function Dashboard() {
  const [days, setDays] = useState(14);
  const [metric, setMetric] = useState<keyof Daily>("active_users");
  const { data, loading, error } = useLoad(() => rpc<Dash>("admin_dashboard", { p_days: days }), [days]);

  if (loading && !data) return <Spinner />;
  if (!data) return <ErrorNote error={error} />;
  const sum = (k: keyof Daily) => data.daily.reduce((a, d) => a + Number(d[k] ?? 0), 0);
  const today = data.daily.at(-1);
  const max = Math.max(1, ...data.daily.map((d) => Number(d[metric] ?? 0)));

  return (
    <>
      <PageHeader
        title="Dashboard"
        subtitle="How Cliffhang is doing. Days are counted in India time."
        actions={
          <Select value={days} onChange={(e) => setDays(Number(e.target.value))} className="w-36">
            <option value={7}>Last 7 days</option>
            <option value={14}>Last 14 days</option>
            <option value={30}>Last 30 days</option>
          </Select>
        }
      />
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <Stat label="Users" value={num(data.users_total)} hint={`${num(today?.new_users)} new today`} />
        <Stat label="Active today" value={num(today?.active_users)} hint={`${num(today?.episode_starts)} episode plays`} tone="primary" />
        <Stat label="Active passes" value={num(data.active_plans)} hint="Play plans and UPI passes" tone="accent" />
        <Stat label="Coins in wallets" value={num(data.coins_in_wallets)} hint={`${num(sum("coin_unlocks"))} unlocks in ${days} days`} />
      </div>

      <div className="mt-6 grid gap-6 xl:grid-cols-[1fr_340px]">
        <Card
          title="Trend"
          action={
            <Select value={metric} onChange={(e) => setMetric(e.target.value as keyof Daily)} className="w-44 py-1.5">
              {METRICS.map((m) => <option key={m.key} value={m.key}>{m.label}</option>)}
            </Select>
          }
        >
          <div className="flex h-56 items-end gap-1.5" role="img" aria-label={`${METRICS.find((m) => m.key === metric)?.label} per day`}>
            {data.daily.map((d) => {
              const v = Number(d[metric] ?? 0);
              return (
                <div key={d.day} className="group flex flex-1 flex-col items-center gap-1.5">
                  <span className="text-[10px] font-semibold text-muted opacity-0 transition group-hover:opacity-100 tabular">{v}</span>
                  <div className="w-full rounded-t-lg bg-primary/85 transition group-hover:bg-accent" style={{ height: `${Math.max(2, (v / max) * 180)}px` }} />
                  <span className="text-[10px] text-faint">{new Date(d.day).getDate()}</span>
                </div>
              );
            })}
          </div>
          <div className="mt-5 grid grid-cols-2 gap-3 border-t border-line pt-4 sm:grid-cols-4">
            {METRICS.slice(2, 6).map((m) => (
              <div key={m.key}>
                <p className="text-xs text-faint">{m.label}</p>
                <p className="text-lg font-bold tabular">{num(sum(m.key))}</p>
              </div>
            ))}
          </div>
        </Card>

        <div className="space-y-6">
          <Card title="Needs attention">
            <ul className="space-y-1">
              {[
                { href: "/payments", icon: CreditCard, label: "Payments to confirm", n: null as number | null },
                { href: "/support", icon: LifeBuoy, label: "Open support messages", n: data.open_tickets },
                { href: "/deletions", icon: Users, label: "Deletion requests", n: data.pending_deletions },
              ].map((x) => (
                <li key={x.href}>
                  <Link href={x.href} className="flex items-center gap-3 rounded-xl px-2 py-2.5 hover:bg-surface2">
                    <x.icon className="size-4 text-muted" />
                    <span className="flex-1 text-sm">{x.label}</span>
                    {x.n != null && <span className={cx("text-sm font-bold tabular", x.n > 0 ? "text-accent" : "text-faint")}>{x.n}</span>}
                  </Link>
                </li>
              ))}
            </ul>
          </Card>
          <Card title="Top shows" pad={false}>
            {data.top_shows.length === 0 ? (
              <Empty icon={<Clapperboard className="size-6" />} title="No plays yet" text="Shows will rank here once people start watching." />
            ) : (
              <Table head={["Show", "Plays"]}>
                {data.top_shows.map((s, i) => (
                  <tr key={s.show_id}>
                    <Td><Link className="font-medium hover:text-primary-hi" href={`/shows/${s.show_id}`}><span className="mr-2 text-faint">{i + 1}</span>{s.title}</Link></Td>
                    <Td className="tabular">{num(s.starts)}</Td>
                  </tr>
                ))}
              </Table>
            )}
          </Card>
        </div>
      </div>
      <p className="mt-6 flex items-center gap-2 text-xs text-faint"><Coins className="size-3.5" /> Coins are earned only (ads and check-ins), never sold.</p>
    </>
  );
}
