"use client";
import { Check, CreditCard, Search, Undo2 } from "lucide-react";
import Link from "next/link";
import { useEffect, useMemo, useState } from "react";

import { Badge, Button, Card, cx, Empty, ErrorNote, Field, Input, Modal, PageHeader, Spinner, Stat, Table, Td, Toggle, useLoad, useToast } from "@/components/ui";
import { dt, inr, num } from "@/lib/format";
import { db, rpc } from "@/lib/supabase";
import type { Order } from "@/lib/types";

type Totals = { paid_count: number; paid_amount: number; waiting_count: number; waiting_amount: number; unfinished_count: number; revoked_count: number };
type Settings = { upi_enabled: boolean; upi_id: string; payee_name: string; order_prefix: string };
type Plan = { code: string; title: string; days: number; price_inr: number | null; active: boolean };

const FILTERS = [
  { key: "submitted", label: "To confirm" },
  { key: "paid", label: "Paid" },
  { key: "unfinished", label: "Not finished" },
  { key: "revoked", label: "Revoked" },
  { key: "all", label: "All" },
] as const;

const tone = (s: Order["status"]) => (s === "paid" ? "success" : s === "submitted" ? "accent" : s === "revoked" ? "danger" : s === "failed" ? "warning" : "neutral") as "success" | "accent" | "danger" | "warning" | "neutral";
const label = (s: Order["status"]) => ({ created: "Not paid", submitted: "To confirm", failed: "Failed", cancelled: "Cancelled", paid: "Paid", revoked: "Revoked" })[s];

export default function PaymentsPage() {
  const toast = useToast();
  const [filter, setFilter] = useState<(typeof FILTERS)[number]["key"]>("submitted");
  const [q, setQ] = useState("");
  const [act, setAct] = useState<{ o: Order; kind: "pay" | "revoke" } | null>(null);
  const [note, setNote] = useState("");
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);

  const totals = useLoad(() => rpc<Totals>("admin_payment_totals", { p_days: 30 }));
  const orders = useLoad(async () => {
    let qb = db().from("payment_orders").select("*").order("created_at", { ascending: false }).limit(200);
    if (filter === "unfinished") qb = qb.in("status", ["created", "cancelled", "failed"]);
    else if (filter !== "all") qb = qb.eq("status", filter);
    const { data, error } = await qb;
    if (error) throw error;
    return data as Order[];
  }, [filter]);

  const rows = useMemo(() => {
    const s = q.trim().toLowerCase();
    return (orders.data ?? []).filter((o) => !s || o.ref.toLowerCase().includes(s) || (o.utr ?? "").includes(s) || o.user_id.startsWith(s) || (o.upi_txn_id ?? "").toLowerCase().includes(s));
  }, [orders.data, q]);

  async function confirm() {
    if (!act) return;
    setBusy(true); setErr(null);
    try {
      if (act.kind === "pay") await rpc("activate_payment", { p_order_id: act.o.id, p_note: note || null });
      else await rpc("admin_revoke_payment", { p_order_id: act.o.id, p_note: note });
      toast(act.kind === "pay" ? `Pass started for ${act.o.ref}` : `${act.o.ref} revoked`);
      setAct(null); setNote("");
      orders.reload(); totals.reload();
    } catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  }

  const t = totals.data;
  return (
    <>
      <PageHeader title="Payments" subtitle="UPI passes from the direct-download app. Check your bank or UPI app, then mark the order paid. Nothing starts a pass until you do." />
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <Stat label="To confirm" value={num(t?.waiting_count)} hint={inr(t?.waiting_amount)} tone="accent" />
        <Stat label="Paid (30 days)" value={inr(t?.paid_amount)} hint={`${num(t?.paid_count)} orders`} tone="primary" />
        <Stat label="Not finished" value={num(t?.unfinished_count)} hint="Opened UPI but did not pay" />
        <Stat label="Revoked" value={num(t?.revoked_count)} />
      </div>

      <Card className="mt-6" pad={false}>
        <div className="flex flex-wrap items-center gap-3 border-b border-line p-4">
          <div className="flex flex-wrap gap-1 rounded-full bg-surface2 p-1">
            {FILTERS.map((f) => (
              <button key={f.key} onClick={() => setFilter(f.key)} className={cx("rounded-full px-4 py-1.5 text-xs font-semibold", filter === f.key ? "bg-surface text-text shadow-sm" : "text-muted")}>{f.label}</button>
            ))}
          </div>
          <div className="relative ml-auto w-full sm:w-72">
            <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-faint" />
            <Input className="pl-9" placeholder="Reference, UTR or user ID" value={q} onChange={(e) => setQ(e.target.value)} />
          </div>
        </div>
        {orders.loading ? <Spinner /> : orders.error ? <div className="p-5"><ErrorNote error={orders.error} /></div> : (
          <Table head={["Order", "Pass", "Amount", "Status", "UTR / UPI ref", "Created", ""]} empty={!rows.length && <Empty icon={<CreditCard className="size-6" />} title="No orders here" text={filter === "submitted" ? "Nothing is waiting for you." : undefined} />}>
            {rows.map((o) => (
              <tr key={o.id} className="hover:bg-surface2/40">
                <Td><p className="font-mono text-xs font-semibold">{o.ref}</p><Link className="text-xs text-faint hover:text-primary-hi" href={`/users/${o.user_id}`}>user {o.user_id.slice(0, 8)}</Link></Td>
                <Td>{o.plan_code === "weekly" ? "Weekly" : "Monthly"} · {o.days}d</Td>
                <Td className="font-semibold tabular">{inr(o.amount_inr)}</Td>
                <Td><Badge tone={tone(o.status)}>{label(o.status)}</Badge>{o.app_reported && <p className="mt-1 text-[11px] text-faint">App said: {o.app_reported}</p>}</Td>
                <Td><p className="font-mono text-xs">{o.utr ?? "—"}</p>{o.upi_txn_id && <p className="font-mono text-[11px] text-faint">{o.upi_txn_id}</p>}</Td>
                <Td className="text-muted">{dt(o.created_at)}{o.paid_at && <p className="text-[11px] text-success">paid {dt(o.paid_at)}</p>}</Td>
                <Td>
                  <div className="flex justify-end gap-2">
                    {o.status !== "paid" && o.status !== "revoked" && <Button size="sm" onClick={() => setAct({ o, kind: "pay" })}><Check className="size-3.5" /> Mark paid</Button>}
                    {o.status !== "revoked" && <Button size="sm" variant="danger" onClick={() => setAct({ o, kind: "revoke" })}><Undo2 className="size-3.5" /> Revoke</Button>}
                  </div>
                </Td>
              </tr>
            ))}
          </Table>
        )}
      </Card>

      <div className="mt-6 grid gap-6 xl:grid-cols-2">
        <UpiSettings />
        <PassPrices />
      </div>

      <Modal open={!!act} onClose={() => setAct(null)} title={act?.kind === "pay" ? "Mark this order paid?" : "Revoke this order?"}
        footer={<><Button variant="ghost" onClick={() => setAct(null)}>Cancel</Button><Button variant={act?.kind === "pay" ? "primary" : "danger"} loading={busy} onClick={confirm}>{act?.kind === "pay" ? "Yes, start the pass" : "Revoke"}</Button></>}>
        {act && (
          <>
            <div className="rounded-2xl bg-surface2 p-4 text-sm">
              <p><span className="text-muted">Reference:</span> <b className="font-mono">{act.o.ref}</b></p>
              <p><span className="text-muted">Amount:</span> <b>{inr(act.o.amount_inr)}</b> for {act.o.days} days</p>
              {act.o.utr && <p><span className="text-muted">UTR:</span> <b className="font-mono">{act.o.utr}</b></p>}
            </div>
            <p className="text-sm text-muted">
              {act.kind === "pay"
                ? "Only do this after you see the money in your bank or UPI app. The viewer's pass starts (or is extended) straight away."
                : act.o.status === "paid" ? "The pass days from this order are taken back." : "The order is closed and can no longer be marked paid."}
            </p>
            <Field label={act.kind === "pay" ? "Note (optional)" : "Reason (required)"}><Input value={note} onChange={(e) => setNote(e.target.value)} placeholder={act.kind === "pay" ? "e.g. seen in HDFC statement" : "e.g. money never arrived"} /></Field>
            <ErrorNote error={err} />
          </>
        )}
      </Modal>
    </>
  );
}

function UpiSettings() {
  const toast = useToast();
  const { data, reload } = useLoad(async () => {
    const { data, error } = await db().from("payment_settings").select("*").eq("id", 1).single();
    if (error) throw error;
    return data as Settings;
  });
  const [f, setF] = useState<Settings | null>(null);
  useEffect(() => { if (data) setF(data); }, [data]);
  if (!f) return <Card title="UPI settings"><Spinner /></Card>;
  async function save() {
    const { error } = await db().from("payment_settings").update({ ...f, updated_at: new Date().toISOString() }).eq("id", 1);
    if (error) return toast(error.message, "error");
    toast("UPI settings saved");
    reload();
  }
  return (
    <Card title="UPI settings" action={<Button size="sm" onClick={save}>Save</Button>}>
      <div className="space-y-4">
        <div className="flex items-center justify-between rounded-2xl bg-surface2 p-4">
          <div><p className="text-sm font-semibold">Take UPI payments</p><p className="text-xs text-muted">Only the direct-download app shows UPI. The Play Store app uses Google Play.</p></div>
          <Toggle checked={f.upi_enabled} onChange={(v) => setF({ ...f, upi_enabled: v })} label="Take UPI payments" />
        </div>
        <Field label="UPI ID (VPA)" hint="Where the money goes, e.g. yourname@okhdfcbank"><Input value={f.upi_id} onChange={(e) => setF({ ...f, upi_id: e.target.value.trim() })} /></Field>
        <Field label="Payee name" hint="Shown in the app and in the UPI app"><Input value={f.payee_name} onChange={(e) => setF({ ...f, payee_name: e.target.value })} /></Field>
        <Field label="Order reference prefix"><Input value={f.order_prefix} maxLength={4} onChange={(e) => setF({ ...f, order_prefix: e.target.value.toUpperCase() })} /></Field>
      </div>
    </Card>
  );
}

function PassPrices() {
  const toast = useToast();
  const { data, reload } = useLoad(async () => {
    const { data, error } = await db().from("pass_plans").select("*").order("sort");
    if (error) throw error;
    return data as Plan[];
  });
  async function patch(p: Plan, v: Partial<Plan>) {
    const { error } = await db().from("pass_plans").update(v).eq("code", p.code);
    if (error) return toast(error.message, "error");
    toast(`${p.title} updated`);
    reload();
  }
  return (
    <Card title="UPI pass prices" pad={false}>
      <Table head={["Pass", "Days", "Price (₹)", "On sale"]}>
        {(data ?? []).map((p) => (
          <tr key={p.code}>
            <Td className="font-semibold">{p.title}</Td>
            <Td className="tabular">{p.days}</Td>
            <Td>
              <input type="number" min={1} step="1" defaultValue={p.price_inr ?? ""} placeholder="Not set"
                onBlur={(e) => { const v = e.target.value ? Number(e.target.value) : null; if (v !== p.price_inr) patch(p, { price_inr: v }); }}
                className="w-28 rounded-lg border border-line bg-surface2/60 px-2.5 py-1.5 tabular outline-none focus:border-primary" />
            </Td>
            <Td><Toggle checked={p.active} onChange={(v) => patch(p, { active: v })} label={`${p.title} on sale`} /></Td>
          </tr>
        ))}
      </Table>
      <p className="px-5 pb-5 text-xs text-faint">Play Store prices are set in Google Play Console, not here.</p>
    </Card>
  );
}
