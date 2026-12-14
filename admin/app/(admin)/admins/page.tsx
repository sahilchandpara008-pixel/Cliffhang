"use client";
import { ShieldCheck, Trash2, UserPlus } from "lucide-react";
import { useState } from "react";

import { Badge, Button, Card, ErrorNote, Field, Input, Modal, PageHeader, Spinner, Table, Td, useLoad, useToast } from "@/components/ui";
import { day } from "@/lib/format";
import { db, rpc } from "@/lib/supabase";

type A = { user_id: string; email: string | null; role: string; created_at: string; is_me: boolean };

export default function AdminsPage() {
  const toast = useToast();
  const { data, loading, error, reload } = useLoad(() => rpc<A[]>("admin_list_admins"));
  const [open, setOpen] = useState(false);
  const [email, setEmail] = useState("");
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);

  async function add() {
    setBusy(true); setErr(null);
    try {
      await rpc("admin_add_admin", { p_email: email });
      toast(`${email} is now an admin`);
      setOpen(false); setEmail(""); reload();
    } catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  }
  async function remove(a: A) {
    if (!confirm(`Remove admin access for ${a.email ?? a.user_id}?`)) return;
    const { error } = await db().from("admins").delete().eq("user_id", a.user_id);
    if (error) return toast(error.message, "error");
    toast("Access removed");
    reload();
  }

  return (
    <>
      <PageHeader title="Admins" subtitle="People who can open this panel. Every admin can change content, coins and payments." actions={<Button onClick={() => setOpen(true)}><UserPlus className="size-4" /> Add admin</Button>} />
      <Card pad={false}>
        {loading ? <Spinner /> : error ? <div className="p-5"><ErrorNote error={error} /></div> : (
          <Table head={["Email", "Role", "Since", ""]}>
            {(data ?? []).map((a) => (
              <tr key={a.user_id}>
                <Td><span className="flex items-center gap-2 font-medium"><ShieldCheck className="size-4 text-accent" />{a.email ?? a.user_id}{a.is_me && <Badge tone="primary">You</Badge>}</span></Td>
                <Td><Badge>{a.role}</Badge></Td>
                <Td className="text-muted">{day(a.created_at)}</Td>
                <Td className="text-right">{!a.is_me && <button aria-label="Remove admin" onClick={() => remove(a)} className="rounded-full p-1.5 text-faint hover:bg-danger/10 hover:text-danger"><Trash2 className="size-4" /></button>}</Td>
              </tr>
            ))}
          </Table>
        )}
      </Card>
      <Modal open={open} onClose={() => setOpen(false)} title="Add an admin" footer={<><Button variant="ghost" onClick={() => setOpen(false)}>Cancel</Button><Button loading={busy} onClick={add}>Add</Button></>}>
        <p className="text-sm text-muted">First create their login in Supabase: Authentication &gt; Users &gt; Add user (email and password). Then enter the same email here.</p>
        <Field label="Email"><Input type="email" value={email} onChange={(e) => setEmail(e.target.value)} /></Field>
        <ErrorNote error={err} />
      </Modal>
    </>
  );
}
