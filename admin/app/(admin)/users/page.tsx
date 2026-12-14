"use client";
import { Search, Users } from "lucide-react";
import Link from "next/link";
import { useEffect, useState } from "react";

import { Badge, Card, Empty, ErrorNote, Input, PageHeader, Spinner, Table, Td, useLoad } from "@/components/ui";
import { dt, num } from "@/lib/format";
import { rpc } from "@/lib/supabase";

type U = { id: string; auth_type: string; phone: string | null; email: string | null; created_at: string; last_seen_at: string; balance: number; plan_active: boolean };

export default function UsersPage() {
  const [q, setQ] = useState("");
  const [debounced, setDebounced] = useState("");
  useEffect(() => {
    const t = setTimeout(() => setDebounced(q), 350);
    return () => clearTimeout(t);
  }, [q]);
  const { data, loading, error } = useLoad(() => rpc<U[]>("admin_find_users", { p_q: debounced }), [debounced]);

  return (
    <>
      <PageHeader title="Users" subtitle="Search by user ID (or its first characters), phone or email. Viewers find their ID in Profile." />
      <Card pad={false}>
        <div className="border-b border-line p-4">
          <div className="relative max-w-md">
            <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-faint" />
            <Input className="pl-9" placeholder="e.g. a41c9e02" value={q} onChange={(e) => setQ(e.target.value)} />
          </div>
        </div>
        {loading ? <Spinner /> : error ? <div className="p-5"><ErrorNote error={error} /></div> : (
          <Table head={["User", "Type", "Coins", "Pass", "Joined", "Last seen"]} empty={!data?.length && <Empty icon={<Users className="size-6" />} title="No users found" />}>
            {(data ?? []).map((u) => (
              <tr key={u.id} className="hover:bg-surface2/40">
                <Td><Link href={`/users/${u.id}`} className="font-mono text-xs font-semibold hover:text-primary-hi">{u.id.slice(0, 8)}…</Link><p className="text-xs text-faint">{u.phone ?? u.email ?? ""}</p></Td>
                <Td><Badge>{u.auth_type}</Badge></Td>
                <Td className="font-semibold tabular">{num(u.balance)}</Td>
                <Td>{u.plan_active ? <Badge tone="accent">Active</Badge> : <span className="text-faint">—</span>}</Td>
                <Td className="text-muted">{dt(u.created_at)}</Td>
                <Td className="text-muted">{dt(u.last_seen_at)}</Td>
              </tr>
            ))}
          </Table>
        )}
      </Card>
    </>
  );
}
