"use client";
import { LifeBuoy, Send } from "lucide-react";
import Link from "next/link";
import { useEffect, useState } from "react";

import { Badge, Button, Card, cx, Empty, ErrorNote, PageHeader, Spinner, Textarea, useLoad, useToast } from "@/components/ui";
import { dt } from "@/lib/format";
import { db } from "@/lib/supabase";
import type { Ticket } from "@/lib/types";

export default function SupportPage() {
  const toast = useToast();
  const [status, setStatus] = useState<"open" | "answered" | "closed">("open");
  const [sel, setSel] = useState<Ticket | null>(null);
  const [reply, setReply] = useState("");
  const [busy, setBusy] = useState(false);
  const { data, loading, error, reload } = useLoad(async () => {
    const { data, error } = await db().from("support_tickets").select("*").eq("status", status).order("created_at", { ascending: status !== "open" ? false : true }).limit(200);
    if (error) throw error;
    return data as Ticket[];
  }, [status]);
  useEffect(() => { setSel(null); }, [status]);
  useEffect(() => { setReply(sel?.reply ?? ""); }, [sel]);

  async function save(next: Ticket["status"]) {
    if (!sel) return;
    setBusy(true);
    const { error } = await db().from("support_tickets").update({ reply: reply || null, status: next, updated_at: new Date().toISOString() }).eq("id", sel.id);
    setBusy(false);
    if (error) return toast(error.message, "error");
    toast(next === "answered" ? "Reply sent. The viewer sees it in Help." : "Closed");
    setSel(null);
    reload();
  }

  return (
    <>
      <PageHeader title="Support" subtitle="Messages from Help and support in the app. Replies show to the viewer under their message." />
      <div className="mb-4 flex gap-1 rounded-full bg-surface2 p-1 sm:w-fit">
        {(["open", "answered", "closed"] as const).map((s) => (
          <button key={s} onClick={() => setStatus(s)} className={cx("rounded-full px-5 py-1.5 text-sm font-semibold capitalize", status === s ? "bg-surface text-text shadow-sm" : "text-muted")}>{s}</button>
        ))}
      </div>
      <div className="grid gap-6 lg:grid-cols-[380px_1fr]">
        <Card pad={false}>
          {loading ? <Spinner /> : error ? <div className="p-5"><ErrorNote error={error} /></div> : !data?.length ? (
            <Empty icon={<LifeBuoy className="size-6" />} title={status === "open" ? "Inbox zero" : `No ${status} messages`} />
          ) : (
            <ul className="max-h-[70vh] divide-y divide-line overflow-y-auto">
              {data.map((t) => (
                <li key={t.id}>
                  <button onClick={() => setSel(t)} className={cx("w-full px-5 py-4 text-left hover:bg-surface2/50", sel?.id === t.id && "bg-surface2")}>
                    <div className="mb-1 flex items-center justify-between text-xs text-faint"><span>#{t.id}</span><span>{dt(t.created_at)}</span></div>
                    <p className="line-clamp-2 text-sm">{t.message}</p>
                  </button>
                </li>
              ))}
            </ul>
          )}
        </Card>
        <Card>
          {!sel ? <Empty title="Pick a message" text="Choose a message on the left to read and reply." /> : (
            <div className="space-y-4">
              <div className="flex flex-wrap items-center gap-2 text-sm">
                <Badge tone={sel.status === "open" ? "accent" : "neutral"}>{sel.status}</Badge>
                <span className="text-faint">#{sel.id} · {dt(sel.created_at)}</span>
                <Link href={`/users/${sel.user_id}`} className="ml-auto text-xs font-semibold text-primary-hi">Open user {sel.user_id.slice(0, 8)} →</Link>
              </div>
              <p className="whitespace-pre-wrap rounded-2xl bg-surface2 p-4 text-sm leading-relaxed">{sel.message}</p>
              {sel.contact && <p className="text-sm text-muted">Contact given: <b className="text-text">{sel.contact}</b></p>}
              <Textarea rows={6} value={reply} onChange={(e) => setReply(e.target.value)} placeholder="Write a short, friendly reply…" />
              <div className="flex justify-end gap-2">
                <Button variant="ghost" loading={busy} onClick={() => save("closed")}>Close without reply</Button>
                <Button loading={busy} disabled={!reply.trim()} onClick={() => save("answered")}><Send className="size-4" /> Send reply</Button>
              </div>
            </div>
          )}
        </Card>
      </div>
    </>
  );
}
