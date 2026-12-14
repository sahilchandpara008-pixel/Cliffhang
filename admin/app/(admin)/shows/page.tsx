"use client";
import { Clapperboard, Plus, Search } from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useMemo, useState } from "react";

import { Badge, Button, Card, Empty, ErrorNote, Field, Input, Modal, PageHeader, Select, Spinner, Table, Td, useLoad, useToast } from "@/components/ui";
import { day, slugify, statusTone } from "@/lib/format";
import { db } from "@/lib/supabase";
import type { Show } from "@/lib/types";

type Row = Show & { episodes: { count: number }[] };

export default function ShowsPage() {
  const router = useRouter();
  const toast = useToast();
  const [q, setQ] = useState("");
  const [status, setStatus] = useState("all");
  const [creating, setCreating] = useState(false);
  const [title, setTitle] = useState("");
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);

  const { data, loading, error } = useLoad(async () => {
    const { data, error } = await db().from("shows").select("*, episodes(count)").order("updated_at", { ascending: false });
    if (error) throw error;
    return data as Row[];
  });

  const rows = useMemo(
    () => (data ?? []).filter((s) => (status === "all" || s.status === status) && s.title.toLowerCase().includes(q.toLowerCase())),
    [data, q, status],
  );

  async function create() {
    if (!title.trim()) return;
    setBusy(true);
    setErr(null);
    const base = slugify(title) || "show";
    const { data, error } = await db().from("shows").insert({ title: title.trim(), slug: `${base}-${Math.random().toString(36).slice(2, 6)}` }).select("id").single();
    setBusy(false);
    if (error) return setErr(error.message);
    toast("Show created as a draft");
    router.push(`/shows/${data.id}`);
  }

  return (
    <>
      <PageHeader
        title="Shows"
        subtitle="Every series, its episodes and what is free."
        actions={<Button onClick={() => setCreating(true)}><Plus className="size-4" /> New show</Button>}
      />
      <Card pad={false}>
        <div className="flex flex-wrap gap-3 border-b border-line p-4">
          <div className="relative min-w-60 flex-1">
            <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-faint" />
            <Input placeholder="Search by title" value={q} onChange={(e) => setQ(e.target.value)} className="pl-9" />
          </div>
          <Select value={status} onChange={(e) => setStatus(e.target.value)} className="w-44">
            <option value="all">All statuses</option>
            <option value="live">Live</option>
            <option value="scheduled">Scheduled</option>
            <option value="draft">Draft</option>
            <option value="unpublished">Unpublished</option>
          </Select>
        </div>
        {loading ? <Spinner /> : error ? <div className="p-5"><ErrorNote error={error} /></div> : (
          <Table
            head={["Show", "Status", "Episodes", "Free", "Featured", "Trending", "Updated"]}
            empty={rows.length === 0 && (
              <Empty icon={<Clapperboard className="size-6" />} title={data?.length ? "No shows match" : "No shows yet"} text="Create your first show, then add its episodes." action={!data?.length && <Button onClick={() => setCreating(true)}><Plus className="size-4" /> New show</Button>} />
            )}
          >
            {rows.map((s) => (
              <tr key={s.id} className="cursor-pointer hover:bg-surface2/50" onClick={() => router.push(`/shows/${s.id}`)}>
                <Td>
                  <Link href={`/shows/${s.id}`} className="flex items-center gap-3" onClick={(e) => e.stopPropagation()}>
                    <div className="h-14 w-10 shrink-0 overflow-hidden rounded-lg bg-surface2">
                      {s.poster_url && <img src={s.poster_url} alt="" className="size-full object-cover" />}
                    </div>
                    <div>
                      <p className="font-semibold">{s.title}</p>
                      <p className="text-xs text-faint">{s.genres.slice(0, 3).join(" · ") || s.age_rating}</p>
                    </div>
                  </Link>
                </Td>
                <Td><Badge tone={statusTone(s.status)}>{s.status}</Badge>{s.status === "scheduled" && <p className="mt-1 text-xs text-faint">{day(s.release_at)}</p>}</Td>
                <Td className="tabular">{s.episodes?.[0]?.count ?? 0}</Td>
                <Td className="tabular">1–{s.default_free_count}</Td>
                <Td className="tabular">{s.featured_rank ?? "—"}</Td>
                <Td className="tabular">{s.trending_rank ?? "—"}</Td>
                <Td className="text-muted">{day(s.updated_at)}</Td>
              </tr>
            ))}
          </Table>
        )}
      </Card>

      <Modal open={creating} onClose={() => setCreating(false)} title="New show" footer={<><Button variant="ghost" onClick={() => setCreating(false)}>Cancel</Button><Button loading={busy} onClick={create}>Create draft</Button></>}>
        <Field label="Title" hint="You can change everything else on the next screen.">
          <Input autoFocus value={title} onChange={(e) => setTitle(e.target.value)} onKeyDown={(e) => e.key === "Enter" && create()} placeholder="e.g. Rani Ka Raaz" />
        </Field>
        <ErrorNote error={err} />
      </Modal>
    </>
  );
}
