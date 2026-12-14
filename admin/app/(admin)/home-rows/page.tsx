"use client";
import { ArrowDown, ArrowUp, Plus, Trash2 } from "lucide-react";
import { useState } from "react";

import { Badge, Button, Card, ErrorNote, Field, Input, Modal, PageHeader, Select, Spinner, Toggle, useLoad, useToast } from "@/components/ui";
import { db } from "@/lib/supabase";
import { GENRES, type HomeRow } from "@/lib/types";

const KIND_HELP: Record<HomeRow["kind"], string> = {
  continue: "Each viewer's own unfinished shows",
  featured: "Shows with a Featured position, in that order (top carousel)",
  new: "Newest live shows first",
  trending: "Shows with a Trending position, shown with big rank numbers",
  genre: "Every live show in one genre",
};

export default function HomeRowsPage() {
  const toast = useToast();
  const { data, loading, error, reload } = useLoad(async () => {
    const { data, error } = await db().from("home_rows").select("*").order("position");
    if (error) throw error;
    return data as HomeRow[];
  });
  const [open, setOpen] = useState(false);
  const [genre, setGenre] = useState(GENRES[0]);
  const [title, setTitle] = useState("");

  async function update(r: HomeRow, p: Partial<HomeRow>) {
    const { error } = await db().from("home_rows").update(p).eq("id", r.id);
    if (error) return toast(error.message, "error");
    reload();
  }
  async function move(i: number, dir: -1 | 1) {
    const rows = data ?? [];
    const a = rows[i], b = rows[i + dir];
    if (!a || !b) return;
    await Promise.all([db().from("home_rows").update({ position: b.position }).eq("id", a.id), db().from("home_rows").update({ position: a.position }).eq("id", b.id)]);
    reload();
  }
  async function addGenre() {
    const pos = Math.max(0, ...(data ?? []).map((r) => r.position)) + 1;
    const { error } = await db().from("home_rows").insert({ kind: "genre", genre, title: title || genre, position: pos });
    if (error) return toast(error.message, "error");
    setOpen(false);
    setTitle("");
    reload();
  }
  async function del(r: HomeRow) {
    if (!confirm(`Remove the row "${r.title}"?`)) return;
    await db().from("home_rows").delete().eq("id", r.id);
    reload();
  }

  return (
    <>
      <PageHeader title="Home rows" subtitle="The rows on the app's Discover tab, top to bottom. Empty rows are hidden automatically." actions={<Button onClick={() => setOpen(true)}><Plus className="size-4" /> Add genre row</Button>} />
      {loading ? <Spinner /> : error ? <ErrorNote error={error} /> : (
        <Card pad={false}>
          <ul className="divide-y divide-line">
            {(data ?? []).map((r, i) => (
              <li key={r.id} className="flex flex-wrap items-center gap-4 px-5 py-4">
                <div className="flex flex-col">
                  <button aria-label="Move up" disabled={i === 0} onClick={() => move(i, -1)} className="rounded p-0.5 text-faint hover:text-text disabled:opacity-30"><ArrowUp className="size-4" /></button>
                  <button aria-label="Move down" disabled={i === (data?.length ?? 0) - 1} onClick={() => move(i, 1)} className="rounded p-0.5 text-faint hover:text-text disabled:opacity-30"><ArrowDown className="size-4" /></button>
                </div>
                <div className="min-w-48 flex-1">
                  <input defaultValue={r.title} onBlur={(e) => e.target.value !== r.title && update(r, { title: e.target.value })} className="w-full rounded-lg bg-transparent px-2 py-1 font-semibold outline-none hover:bg-surface2 focus:bg-surface2" />
                  <p className="px-2 text-xs text-faint">{KIND_HELP[r.kind]}{r.genre ? `: ${r.genre}` : ""}</p>
                </div>
                <Badge tone={r.kind === "genre" ? "accent" : "primary"}>{r.kind}</Badge>
                <Toggle checked={r.enabled} onChange={(v) => update(r, { enabled: v })} label={`Show ${r.title}`} />
                {r.kind === "genre" ? (
                  <button aria-label="Remove row" onClick={() => del(r)} className="rounded-full p-1.5 text-faint hover:bg-danger/10 hover:text-danger"><Trash2 className="size-4" /></button>
                ) : <span className="w-7" />}
              </li>
            ))}
          </ul>
        </Card>
      )}
      <Modal open={open} onClose={() => setOpen(false)} title="Add a genre row" footer={<><Button variant="ghost" onClick={() => setOpen(false)}>Cancel</Button><Button onClick={addGenre}>Add row</Button></>}>
        <Field label="Genre"><Select value={genre} onChange={(e) => setGenre(e.target.value)}>{GENRES.map((g) => <option key={g}>{g}</option>)}</Select></Field>
        <Field label="Row title" hint="Leave blank to use the genre name."><Input value={title} onChange={(e) => setTitle(e.target.value)} placeholder={`e.g. ${genre} stories`} /></Field>
      </Modal>
    </>
  );
}
