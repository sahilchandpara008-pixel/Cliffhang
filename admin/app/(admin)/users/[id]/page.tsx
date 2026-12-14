"use client";
import { ArrowLeft, Coins, LockOpen } from "lucide-react";
import Link from "next/link";
import { useParams } from "next/navigation";
import { useState } from "react";

import { Badge, Button, Card, ErrorNote, Field, Input, Modal, PageHeader, Spinner, Stat, Table, Td, useLoad, useToast, Empty } from "@/components/ui";
import { day, dt, num } from "@/lib/format";
import { db, rpc } from "@/lib/supabase";

type Detail = {
  user: { id: string; auth_type: string; phone: string | null; email: string | null; family_safe: boolean; created_at: string; last_seen_at: string; device_id: string | null } | null;
  balance: number; plan_active: boolean; unlocks_this_month: number;
  subscription: { product_id: string; status: string; current_period_end: string | null } | null;
  ledger: { id: number; delta: number; reason: string; note: string | null; created_at: string }[];
  unlocks: { episode_id: string; method: string; at: string; show: string; number: number }[];
  tickets: { id: number; message: string; status: string; created_at: string }[];
};

export default function UserDetail() {
  const { id } = useParams<{ id: string }>();
  const toast = useToast();
  const { data, loading, error, reload } = useLoad(() => rpc<Detail>("admin_user_detail", { p_user: id }), [id]);
  const [grant, setGrant] = useState(false);
  const [amount, setAmount] = useState(20);
  const [note, setNote] = useState("");
  const [unlock, setUnlock] = useState(false);
  const [showQ, setShowQ] = useState("");
  const [epNum, setEpNum] = useState(1);
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);

  if (loading && !data) return <Spinner />;
  if (!data?.user) return <ErrorNote error={error ?? "User not found"} />;
  const u = data.user;

  async function doGrant() {
    setBusy(true); setErr(null);
    try {
      await rpc("admin_grant_coins", { p_user: id, p_amount: amount, p_note: note });
      toast(`${amount > 0 ? "Gave" : "Took back"} ${Math.abs(amount)} coins`);
      setGrant(false); setNote(""); reload();
    } catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  }
  async function doUnlock() {
    setBusy(true); setErr(null);
    try {
      const { data: shows } = await db().from("shows").select("id,title").ilike("title", `%${showQ}%`).limit(1);
      if (!shows?.length) throw new Error("No show with that title");
      const { data: ep } = await db().from("episodes").select("id").eq("show_id", shows[0].id).eq("number", epNum).maybeSingle();
      if (!ep) throw new Error(`${shows[0].title} has no episode ${epNum}`);
      await rpc("admin_unlock_episode", { p_user: id, p_episode_id: ep.id });
      toast(`Unlocked ${shows[0].title} EP ${epNum}`);
      setUnlock(false); reload();
    } catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  }

  return (
    <>
      <Link href="/users" className="mb-4 inline-flex items-center gap-1.5 text-sm text-muted hover:text-text"><ArrowLeft className="size-4" /> All users</Link>
      <PageHeader
        title={`User ${u.id.slice(0, 8)}`}
        subtitle={<span className="font-mono text-xs">{u.id}</span>}
        actions={<>
          <Button variant="secondary" onClick={() => setUnlock(true)}><LockOpen className="size-4" /> Unlock an episode</Button>
          <Button onClick={() => setGrant(true)}><Coins className="size-4" /> Give or take coins</Button>
        </>}
      />
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <Stat label="Coins" value={num(data.balance)} tone="accent" />
        <Stat label="Unlocks this month" value={num(data.unlocks_this_month)} />
        <Stat label="Pass" value={data.plan_active ? "Active" : "None"} hint={data.subscription ? `${data.subscription.product_id} · until ${day(data.subscription.current_period_end)}` : undefined} tone={data.plan_active ? "primary" : undefined} />
        <Stat label="Account" value={u.auth_type} hint={`Joined ${day(u.created_at)} · seen ${dt(u.last_seen_at)}`} />
      </div>
      <div className="mt-6 grid gap-6 xl:grid-cols-2">
        <Card title="Coin ledger" pad={false}>
          <Table head={["When", "Change", "Reason", "Note"]} empty={!data.ledger.length && <Empty title="No coin activity" />}>
            {data.ledger.map((l) => (
              <tr key={l.id}>
                <Td className="text-muted">{dt(l.created_at)}</Td>
                <Td className={l.delta > 0 ? "font-bold text-accent tabular" : "font-bold tabular"}>{l.delta > 0 ? "+" : ""}{l.delta}</Td>
                <Td><Badge>{l.reason}</Badge></Td>
                <Td className="text-muted">{l.note ?? ""}</Td>
              </tr>
            ))}
          </Table>
        </Card>
        <div className="space-y-6">
          <Card title="Unlocked episodes" pad={false}>
            <Table head={["Show", "EP", "How", "When"]} empty={!data.unlocks.length && <Empty title="No unlocks yet" />}>
              {data.unlocks.map((x) => (
                <tr key={x.episode_id}><Td>{x.show}</Td><Td className="tabular">{x.number}</Td><Td><Badge tone={x.method === "admin" ? "primary" : "neutral"}>{x.method}</Badge></Td><Td className="text-muted">{dt(x.at)}</Td></tr>
              ))}
            </Table>
          </Card>
          <Card title="Support messages" pad={false}>
            <Table head={["Message", "Status", "When"]} empty={!data.tickets.length && <Empty title="No messages" />}>
              {data.tickets.map((t) => (
                <tr key={t.id}><Td className="max-w-xs truncate">{t.message}</Td><Td><Badge tone={t.status === "open" ? "accent" : "neutral"}>{t.status}</Badge></Td><Td className="text-muted">{dt(t.created_at)}</Td></tr>
              ))}
            </Table>
          </Card>
        </div>
      </div>

      <Modal open={grant} onClose={() => setGrant(false)} title="Give or take coins" footer={<><Button variant="ghost" onClick={() => setGrant(false)}>Cancel</Button><Button loading={busy} onClick={doGrant}>Save</Button></>}>
        <Field label="Coins" hint="Use a minus number to take coins back, e.g. -20."><Input type="number" value={amount} onChange={(e) => setAmount(Number(e.target.value))} /></Field>
        <Field label="Reason (saved in the ledger)"><Input value={note} onChange={(e) => setNote(e.target.value)} placeholder="e.g. Ad coins did not arrive, ticket 42" /></Field>
        <ErrorNote error={err} />
      </Modal>
      <Modal open={unlock} onClose={() => setUnlock(false)} title="Unlock an episode" footer={<><Button variant="ghost" onClick={() => setUnlock(false)}>Cancel</Button><Button loading={busy} onClick={doUnlock}>Unlock</Button></>}>
        <p className="text-sm text-muted">Free for the viewer, and it does not count toward their monthly limit.</p>
        <Field label="Show title"><Input value={showQ} onChange={(e) => setShowQ(e.target.value)} /></Field>
        <Field label="Episode number"><Input type="number" min={1} value={epNum} onChange={(e) => setEpNum(Number(e.target.value))} /></Field>
        <ErrorNote error={err} />
      </Modal>
    </>
  );
}
