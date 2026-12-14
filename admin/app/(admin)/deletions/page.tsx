"use client";
import { Trash2 } from "lucide-react";
import Link from "next/link";
import { useState } from "react";

import { Badge, Button, Card, Empty, ErrorNote, Modal, PageHeader, Spinner, Table, Td, useLoad, useToast } from "@/components/ui";
import { dt } from "@/lib/format";
import { db, edge } from "@/lib/supabase";

type Req = { user_id: string; requested_at: string; done_at: string | null };

export default function DeletionsPage() {
  const toast = useToast();
  const { data, loading, error, reload } = useLoad(async () => {
    const { data, error } = await db().from("deletion_requests").select("*").order("requested_at");
    if (error) throw error;
    return data as Req[];
  });
  const [sel, setSel] = useState<Req | null>(null);
  const [now] = useState(() => Date.now());
  const [busy, setBusy] = useState(false);

  async function run() {
    if (!sel) return;
    setBusy(true);
    try {
      await edge("process-deletion", { user_id: sel.user_id });
      toast("Account deleted");
      setSel(null);
      reload();
    } catch (e) {
      toast((e as Error).message, "error");
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <PageHeader title="Deletion requests" subtitle="Viewers who asked to delete their account in Profile. Google Play requires these to be handled; the app promises 7 days." />
      <Card pad={false}>
        {loading ? <Spinner /> : error ? <div className="p-5"><ErrorNote error={error} /></div> : (
          <Table head={["User", "Asked", "Waiting", ""]} empty={!data?.length && <Empty icon={<Trash2 className="size-6" />} title="No requests" />}>
            {(data ?? []).map((r) => {
              const daysWaiting = Math.floor((now - new Date(r.requested_at).getTime()) / 86400000);
              return (
                <tr key={r.user_id}>
                  <Td><Link className="font-mono text-xs font-semibold hover:text-primary-hi" href={`/users/${r.user_id}`}>{r.user_id}</Link></Td>
                  <Td className="text-muted">{dt(r.requested_at)}</Td>
                  <Td><Badge tone={daysWaiting >= 5 ? "danger" : "neutral"}>{daysWaiting} days</Badge></Td>
                  <Td className="text-right"><Button size="sm" variant="danger" onClick={() => setSel(r)}>Delete account</Button></Td>
                </tr>
              );
            })}
          </Table>
        )}
      </Card>
      <Modal open={!!sel} onClose={() => setSel(null)} title="Delete this account for good?" footer={<><Button variant="ghost" onClick={() => setSel(null)}>Cancel</Button><Button variant="danger" loading={busy} onClick={run}>Delete</Button></>}>
        <p className="text-sm text-muted">The login, coins, unlocks, history, payments and support messages of <span className="font-mono">{sel?.user_id.slice(0, 8)}</span> are removed. This cannot be undone.</p>
      </Modal>
    </>
  );
}
