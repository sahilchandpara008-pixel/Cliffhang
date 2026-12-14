"use client";
import { Save } from "lucide-react";
import { useEffect, useState } from "react";

import { Button, Card, ErrorNote, Field, Input, PageHeader, Spinner, Textarea, Toggle, useLoad, useToast } from "@/components/ui";
import { dt } from "@/lib/format";
import { db } from "@/lib/supabase";
import type { ConfigRow } from "@/lib/types";

/** Every rule the app and server read from app_config, grouped and labelled. */
const GROUPS: { title: string; note?: string; keys: { key: string; label: string; kind: "int" | "bool" | "rewards" | "text" | "plan" | "grievance"; hint?: string }[] }[] = [
  {
    title: "Coins and unlocks",
    note: "Coins are earned only. These change the app straight away, with no update needed.",
    keys: [
      { key: "episode_price", label: "Default price of a locked episode (coins)", kind: "int", hint: "New episodes get this price. You can change single episodes on the show page." },
      { key: "default_free_episodes", label: "Free episodes for a new show", kind: "int" },
      { key: "monthly_unlock_cap", label: "Coin unlocks allowed per month", kind: "int", hint: "Counted in India time, resets on the 1st. Passes have no limit." },
      { key: "coins_per_ad", label: "Coins for one rewarded ad", kind: "int" },
      { key: "checkin_rewards", label: "Check-in coins, days 1 to 7", kind: "rewards" },
      { key: "checkin_reset_on_miss", label: "Missing a day restarts the streak", kind: "bool" },
    ],
  },
  {
    title: "Ads",
    note: "There are never ads during an episode, and never for viewers with a pass.",
    keys: [
      { key: "interstitial_every_n", label: "Show a between-episode ad every N locked episodes", kind: "int", hint: "0 turns these ads off." },
      { key: "skip_interstitial_after_rewarded", label: "Skip that ad right after a rewarded ad", kind: "bool" },
    ],
  },
  {
    title: "Google Play plans",
    note: "Real prices come from Google Play. These labels only show while Play products are not set up.",
    keys: [
      { key: "plan_weekly", label: "Weekly plan", kind: "plan" },
      { key: "plan_monthly", label: "Monthly plan", kind: "plan" },
    ],
  },
  {
    title: "Video",
    keys: [{ key: "playback_token_ttl_sec", label: "How long a video link works (seconds)", kind: "int", hint: "21600 = 6 hours." }],
  },
  {
    title: "Help and legal",
    keys: [
      { key: "support_email", label: "Support email shown in the app", kind: "text" },
      { key: "grievance_officer", label: "Grievance officer (IT Rules 2021)", kind: "grievance" },
    ],
  },
];

export default function SettingsPage() {
  const toast = useToast();
  const { data, loading, error, reload } = useLoad(async () => {
    const { data, error } = await db().from("app_config").select("*");
    if (error) throw error;
    return Object.fromEntries((data as ConfigRow[]).map((r) => [r.key, r])) as Record<string, ConfigRow>;
  });
  const [vals, setVals] = useState<Record<string, unknown>>({});
  const [saving, setSaving] = useState(false);
  useEffect(() => { if (data) setVals(Object.fromEntries(Object.entries(data).map(([k, r]) => [k, r.value]))); }, [data]);

  if (loading && !data) return <Spinner />;
  if (!data) return <ErrorNote error={error} />;
  const changed = Object.keys(vals).filter((k) => JSON.stringify(vals[k]) !== JSON.stringify(data[k]?.value));
  const set = (k: string, v: unknown) => setVals((x) => ({ ...x, [k]: v }));

  async function save() {
    setSaving(true);
    for (const k of changed) {
      const { error } = await db().from("app_config").update({ value: vals[k], updated_at: new Date().toISOString() }).eq("key", k);
      if (error) { setSaving(false); return toast(`${k}: ${error.message}`, "error"); }
    }
    setSaving(false);
    toast(`Saved ${changed.length} setting${changed.length === 1 ? "" : "s"}`);
    reload();
  }

  return (
    <>
      <PageHeader title="Settings" subtitle="The rules the app follows. Changes apply to everyone the next time they open the app."
        actions={<Button disabled={!changed.length} loading={saving} onClick={save}><Save className="size-4" /> Save {changed.length ? `(${changed.length})` : ""}</Button>} />
      <div className="space-y-6">
        {GROUPS.map((g) => (
          <Card key={g.title} title={g.title}>
            {g.note && <p className="-mt-1 mb-5 text-sm text-muted">{g.note}</p>}
            <div className="grid gap-5 md:grid-cols-2">
              {g.keys.filter((k) => k.key in vals).map((k) => (
                <div key={k.key} className={k.kind === "rewards" || k.kind === "grievance" ? "md:col-span-2" : ""}>
                  <Editor def={k} value={vals[k.key]} onChange={(v) => set(k.key, v)} />
                  <p className="mt-1 text-[11px] text-faint">Last changed {dt(data[k.key]?.updated_at)}</p>
                </div>
              ))}
            </div>
          </Card>
        ))}
      </div>
    </>
  );
}

function Editor({ def, value, onChange }: { def: (typeof GROUPS)[number]["keys"][number]; value: unknown; onChange: (v: unknown) => void }) {
  switch (def.kind) {
    case "int":
      return <Field label={def.label} hint={def.hint}><Input type="number" min={0} value={Number(value ?? 0)} onChange={(e) => onChange(Number(e.target.value))} /></Field>;
    case "bool":
      return (
        <div className="flex h-full items-center justify-between gap-4 rounded-2xl bg-surface2/60 px-4 py-3">
          <span className="text-sm font-medium">{def.label}</span>
          <Toggle checked={Boolean(value)} onChange={onChange} label={def.label} />
        </div>
      );
    case "text":
      return <Field label={def.label} hint={def.hint}><Input value={String(value ?? "")} onChange={(e) => onChange(e.target.value)} /></Field>;
    case "rewards": {
      const arr = Array.isArray(value) ? (value as number[]) : [20, 20, 20, 20, 20, 20, 100];
      return (
        <Field label={def.label} hint="Coins given on each day of the 7-day streak.">
          <div className="grid grid-cols-7 gap-2">
            {arr.map((v, i) => (
              <div key={i} className="text-center">
                <span className="mb-1 block text-[11px] font-semibold text-faint">Day {i + 1}</span>
                <Input type="number" min={0} className="px-2 text-center" value={v} onChange={(e) => onChange(arr.map((x, j) => (j === i ? Number(e.target.value) : x)))} />
              </div>
            ))}
          </div>
        </Field>
      );
    }
    case "plan": {
      const v = (value ?? {}) as { product_id?: string; display_price?: string };
      return (
        <div className="space-y-3 rounded-2xl bg-surface2/60 p-4">
          <p className="text-sm font-semibold">{def.label}</p>
          <Field label="Google Play product ID" hint="Must match the subscription ID in Play Console and RevenueCat."><Input value={v.product_id ?? ""} onChange={(e) => onChange({ ...v, product_id: e.target.value })} /></Field>
          <Field label="Price label"><Input value={v.display_price ?? ""} onChange={(e) => onChange({ ...v, display_price: e.target.value })} /></Field>
        </div>
      );
    }
    case "grievance": {
      const v = (value ?? {}) as { name?: string; email?: string; address?: string };
      return (
        <div className="grid gap-3 rounded-2xl bg-surface2/60 p-4 md:grid-cols-2">
          <p className="text-sm font-semibold md:col-span-2">{def.label}</p>
          <Field label="Name"><Input value={v.name ?? ""} onChange={(e) => onChange({ ...v, name: e.target.value })} /></Field>
          <Field label="Email"><Input type="email" value={v.email ?? ""} onChange={(e) => onChange({ ...v, email: e.target.value })} /></Field>
          <Field label="Postal address" className="md:col-span-2"><Textarea rows={2} value={v.address ?? ""} onChange={(e) => onChange({ ...v, address: e.target.value })} /></Field>
        </div>
      );
    }
  }
}
