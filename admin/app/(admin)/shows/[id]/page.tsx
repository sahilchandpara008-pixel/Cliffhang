"use client";
import * as tus from "tus-js-client";
import { ArrowLeft, ImagePlus, Lock, LockOpen, Plus, Trash2, Upload } from "lucide-react";
import Link from "next/link";
import { useParams, useRouter } from "next/navigation";
import { useEffect, useRef, useState } from "react";

import {
  Badge, Button, Card, cx, Empty, ErrorNote, Field, Input, Modal, PageHeader, Select, Spinner, Table, Td, Textarea, Toggle, useLoad, useToast,
} from "@/components/ui";
import { dur, fromLocalInput, statusTone, toLocalInput } from "@/lib/format";
import { ART_BUCKET, db, edge, rpc } from "@/lib/supabase";
import { AGE_RATINGS, GENRES, type Episode, type Show } from "@/lib/types";

type Funnel = { number: number; episode_id: string; is_locked: boolean; viewers: number; completed: number; unlocks: number }[];

export default function ShowEditor() {
  const { id } = useParams<{ id: string }>();
  const router = useRouter();
  const toast = useToast();
  const show = useLoad(async () => {
    const { data, error } = await db().from("shows").select("*").eq("id", id).single();
    if (error) throw error;
    return data as Show;
  }, [id]);
  const eps = useLoad(async () => {
    const { data, error } = await db().from("episodes").select("*").eq("show_id", id).order("number");
    if (error) throw error;
    return data as Episode[];
  }, [id]);

  const [form, setForm] = useState<Show | null>(null);
  const [saving, setSaving] = useState(false);
  const [err, setErr] = useState<string | null>(null);
  const [tab, setTab] = useState<"episodes" | "details" | "funnel">("episodes");
  const [confirmDelete, setConfirmDelete] = useState(false);

  useEffect(() => {
    if (show.data) setForm(show.data);
  }, [show.data]);

  if (show.loading && !form) return <Spinner />;
  if (!form) return <ErrorNote error={show.error ?? "Show not found"} />;
  const set = <K extends keyof Show>(k: K, v: Show[K]) => setForm({ ...form, [k]: v });

  async function save() {
    if (!form) return;
    setSaving(true);
    setErr(null);
    const { error } = await db().from("shows").update({
      title: form.title, slug: form.slug, synopsis: form.synopsis, language_tag: form.language_tag, genres: form.genres,
      content_warnings: form.content_warnings, age_rating: form.age_rating, status: form.status, release_at: form.release_at,
      featured_rank: form.featured_rank, trending_rank: form.trending_rank,
    }).eq("id", form.id);
    setSaving(false);
    if (error) return setErr(error.message.includes("shows_slug_key") ? "That web name (slug) is already used by another show." : error.message);
    toast("Show saved");
    show.reload();
  }

  async function remove() {
    const { error } = await db().from("shows").delete().eq("id", form!.id);
    if (error) return toast(error.message, "error");
    toast("Show deleted");
    router.replace("/shows");
  }

  const dirty = JSON.stringify(form) !== JSON.stringify(show.data);
  const readyCount = (eps.data ?? []).filter((e) => e.status === "ready").length;

  return (
    <>
      <Link href="/shows" className="mb-4 inline-flex items-center gap-1.5 text-sm text-muted hover:text-text"><ArrowLeft className="size-4" /> All shows</Link>
      <PageHeader
        title={form.title || "Untitled show"}
        subtitle={<span className="flex items-center gap-2"><Badge tone={statusTone(form.status)}>{form.status}</Badge> {eps.data?.length ?? 0} episodes · {readyCount} ready to watch</span>}
        actions={<>
          {form.status !== "live" && (
            <Button variant="accent" onClick={async () => {
              const { error } = await db().from("shows").update({ status: "live" }).eq("id", form.id);
              if (error) return toast(error.message, "error");
              toast("Show is live in the app");
              show.reload();
            }}>Publish now</Button>
          )}
          <Button loading={saving} disabled={!dirty} onClick={save}>Save changes</Button>
        </>}
      />
      <ErrorNote error={err} />

      <div className="mb-5 flex gap-1 rounded-full bg-surface2 p-1 sm:w-fit" role="tablist">
        {(["episodes", "details", "funnel"] as const).map((t) => (
          <button key={t} role="tab" aria-selected={tab === t} onClick={() => setTab(t)} className={cx("flex-1 rounded-full px-5 py-2 text-sm font-semibold capitalize sm:flex-none", tab === t ? "bg-surface text-text shadow-sm" : "text-muted")}>
            {t === "funnel" ? "Drop-off" : t}
          </button>
        ))}
      </div>

      {tab === "details" && (
        <div className="grid gap-6 xl:grid-cols-[1fr_320px]">
          <Card title="Details">
            <div className="grid gap-4 sm:grid-cols-2">
              <Field label="Title" className="sm:col-span-2"><Input value={form.title} onChange={(e) => set("title", e.target.value)} /></Field>
              <Field label="Synopsis" hint="Two or three lines. Shown under the video and on the show page." className="sm:col-span-2">
                <Textarea rows={4} value={form.synopsis} onChange={(e) => set("synopsis", e.target.value)} />
              </Field>
              <Field label="Genres" className="sm:col-span-2">
                <div className="flex flex-wrap gap-2">
                  {GENRES.map((g) => {
                    const on = form.genres.includes(g);
                    return (
                      <button key={g} type="button" onClick={() => set("genres", on ? form.genres.filter((x) => x !== g) : [...form.genres, g])}
                        className={cx("rounded-full px-3.5 py-1.5 text-xs font-semibold transition", on ? "bg-accent text-on-accent" : "bg-surface2 text-muted hover:text-text")}>
                        {g}
                      </button>
                    );
                  })}
                </div>
              </Field>
              <Field label="Age rating">
                <Select value={form.age_rating} onChange={(e) => set("age_rating", e.target.value)}>{AGE_RATINGS.map((a) => <option key={a}>{a}</option>)}</Select>
              </Field>
              <Field label="Language"><Input value={form.language_tag} onChange={(e) => set("language_tag", e.target.value)} /></Field>
              <Field label="Content warnings" hint="Comma separated, e.g. mild violence, smoking" className="sm:col-span-2">
                <Input value={form.content_warnings.join(", ")} onChange={(e) => set("content_warnings", e.target.value.split(",").map((x) => x.trim()).filter(Boolean))} />
              </Field>
              <Field label="Web name (slug)" hint="Used in share links."><Input value={form.slug} onChange={(e) => set("slug", e.target.value)} /></Field>
            </div>
          </Card>
          <div className="space-y-6">
            <Card title="Publishing">
              <div className="space-y-4">
                <Field label="Status" hint="Scheduled shows go live by themselves on the release date.">
                  <Select value={form.status} onChange={(e) => set("status", e.target.value as Show["status"])}>
                    <option value="draft">Draft (hidden)</option>
                    <option value="scheduled">Scheduled</option>
                    <option value="live">Live</option>
                    <option value="unpublished">Unpublished (hidden)</option>
                  </Select>
                </Field>
                <Field label="Release date and time">
                  <Input type="datetime-local" value={toLocalInput(form.release_at)} onChange={(e) => set("release_at", fromLocalInput(e.target.value))} />
                </Field>
                <div className="grid grid-cols-2 gap-3">
                  <Field label="Featured position" hint="Blank = not featured">
                    <Input type="number" min={1} value={form.featured_rank ?? ""} onChange={(e) => set("featured_rank", e.target.value ? Number(e.target.value) : null)} />
                  </Field>
                  <Field label="Trending position" hint="Blank = not trending">
                    <Input type="number" min={1} value={form.trending_rank ?? ""} onChange={(e) => set("trending_rank", e.target.value ? Number(e.target.value) : null)} />
                  </Field>
                </div>
              </div>
            </Card>
            <Card title="Artwork">
              <div className="grid grid-cols-2 gap-4">
                <ArtUpload label="Poster (2:3)" showId={form.id} kind="poster" url={form.poster_url} onDone={(u) => (set("poster_url", u), show.reload())} aspect="aspect-[2/3]" />
                <ArtUpload label="Banner (16:9)" showId={form.id} kind="banner" url={form.banner_url} onDone={(u) => (set("banner_url", u), show.reload())} aspect="aspect-video" />
              </div>
            </Card>
            <Card title="Danger zone">
              <p className="mb-3 text-sm text-muted">Deleting removes the show, its episodes and everyone&rsquo;s progress on it.</p>
              <Button variant="danger" onClick={() => setConfirmDelete(true)}><Trash2 className="size-4" /> Delete show</Button>
            </Card>
          </div>
        </div>
      )}

      {tab === "episodes" && <Episodes show={form} eps={eps.data ?? []} loading={eps.loading} reload={eps.reload} />}
      {tab === "funnel" && <FunnelView showId={form.id} />}

      <Modal open={confirmDelete} onClose={() => setConfirmDelete(false)} title="Delete this show?"
        footer={<><Button variant="ghost" onClick={() => setConfirmDelete(false)}>Keep it</Button><Button variant="danger" onClick={remove}>Delete for good</Button></>}>
        <p className="text-sm text-muted">&ldquo;{form.title}&rdquo; and all {eps.data?.length ?? 0} episodes will be removed. Videos on Bunny Stream are not deleted automatically.</p>
      </Modal>
    </>
  );
}

function ArtUpload({ label, showId, kind, url, onDone, aspect }: { label: string; showId: string; kind: "poster" | "banner"; url: string | null; onDone: (u: string) => void; aspect: string }) {
  const ref = useRef<HTMLInputElement>(null);
  const [busy, setBusy] = useState(false);
  const toast = useToast();
  async function upload(f: File) {
    if (f.size > 5 * 1024 * 1024) return toast("Image must be under 5 MB", "error");
    setBusy(true);
    const ext = f.name.split(".").pop()?.toLowerCase() || "jpg";
    const path = `shows/${showId}/${kind}-${Date.now()}.${ext}`;
    const { error } = await db().storage.from(ART_BUCKET).upload(path, f, { contentType: f.type, upsert: true });
    if (error) {
      setBusy(false);
      return toast(error.message, "error");
    }
    const pub = db().storage.from(ART_BUCKET).getPublicUrl(path).data.publicUrl;
    const { error: e2 } = await db().from("shows").update({ [`${kind}_url`]: pub }).eq("id", showId);
    setBusy(false);
    if (e2) return toast(e2.message, "error");
    toast(`${kind === "poster" ? "Poster" : "Banner"} updated`);
    onDone(pub);
  }
  return (
    <div>
      <p className="mb-1.5 text-xs font-semibold text-muted">{label}</p>
      <button type="button" onClick={() => ref.current?.click()} className={cx("group relative grid w-full place-items-center overflow-hidden rounded-2xl border border-dashed border-line bg-surface2/60", aspect)}>
        {url ? <img src={url} alt="" className="absolute inset-0 size-full object-cover" /> : null}
        <span className={cx("relative flex flex-col items-center gap-1 rounded-xl px-2 py-1.5 text-xs font-semibold", url ? "bg-black/55 text-white opacity-0 group-hover:opacity-100" : "text-muted")}>
          <ImagePlus className="size-5" />{busy ? "Uploading…" : url ? "Replace" : "Upload"}
        </span>
      </button>
      <input ref={ref} type="file" accept="image/jpeg,image/png,image/webp" hidden onChange={(e) => e.target.files?.[0] && upload(e.target.files[0])} />
    </div>
  );
}

function Episodes({ show, eps, loading, reload }: { show: Show; eps: Episode[]; loading: boolean; reload: () => void }) {
  const toast = useToast();
  const [adding, setAdding] = useState(false);
  const [count, setCount] = useState(10);
  const [freeOpen, setFreeOpen] = useState(false);
  const [freeN, setFreeN] = useState(show.default_free_count);
  const [busy, setBusy] = useState(false);
  const [progress, setProgress] = useState<Record<string, number>>({});
  const fileFor = useRef<string | null>(null);
  const fileInput = useRef<HTMLInputElement>(null);

  // While any video is processing at Bunny Stream, refresh the list every 10 seconds.
  useEffect(() => {
    if (!eps.some((e) => e.status === "processing" || (e.status === "uploading" && e.video_upload_id))) return;
    const t = setInterval(reload, 10000);
    return () => clearInterval(t);
  }, [eps, reload]);

  async function add() {
    setBusy(true);
    const start = (eps.at(-1)?.number ?? 0) + 1;
    const rows = Array.from({ length: Math.max(1, Math.min(count, 200)) }, (_, i) => ({ show_id: show.id, number: start + i }));
    const { error } = await db().from("episodes").insert(rows);
    setBusy(false);
    if (error) return toast(error.message, "error");
    toast(`Added episodes ${start}–${start + rows.length - 1}`);
    setAdding(false);
    reload();
  }

  async function patch(e: Episode, p: Partial<Episode>) {
    const { error } = await db().from("episodes").update(p).eq("id", e.id);
    if (error) return toast(error.message, "error");
    reload();
  }

  async function del(e: Episode) {
    if (!confirm(`Delete episode ${e.number}? Viewers who unlocked it lose access.`)) return;
    const { error } = await db().from("episodes").delete().eq("id", e.id);
    if (error) return toast(error.message, "error");
    reload();
  }

  async function setFree() {
    setBusy(true);
    try {
      await rpc("admin_set_free_count", { p_show_id: show.id, p_free_count: freeN });
      toast(`Episodes 1–${freeN} are free; the rest are locked`);
      setFreeOpen(false);
      reload();
    } catch (e) {
      toast((e as Error).message, "error");
    } finally {
      setBusy(false);
    }
  }

  async function startUpload(epId: string, file: File) {
    const done = () => setProgress((p) => { const n = { ...p }; delete n[epId]; return n; });
    try {
      const { endpoint, headers } = await edge<{ endpoint: string; headers: Record<string, string> }>("video-upload", { episode_id: epId });
      setProgress((p) => ({ ...p, [epId]: 0 }));
      const up = new tus.Upload(file, {
        endpoint,
        headers,
        retryDelays: [0, 3000, 5000, 10000, 20000],
        chunkSize: 50 * 1024 * 1024,
        metadata: { filetype: file.type, title: file.name },
        onProgress: (sent, total) => setProgress((p) => ({ ...p, [epId]: Math.round((sent / total) * 100) })),
        onSuccess: () => {
          done();
          toast("Upload finished. Bunny Stream is processing the video.");
          reload();
        },
        onError: (err) => {
          done();
          toast(`Upload failed: ${err.message}`, "error");
        },
      });
      up.start();
    } catch (e) {
      toast(`Couldn't start the upload: ${(e as Error).message}`, "error");
    }
  }

  const statusBadge = (e: Episode) => {
    if (progress[e.id] != null) return <Badge tone="primary">Uploading {progress[e.id]}%</Badge>;
    if (e.status === "ready") return <Badge tone="success">Ready</Badge>;
    if (e.status === "processing") return <Badge tone="primary">Processing</Badge>;
    if (e.status === "error") return <Badge tone="danger">Failed</Badge>;
    return <Badge>{e.video_upload_id ? "Waiting for file" : "No video"}</Badge>;
  };

  return (
    <Card
      pad={false}
      title={`Episodes (${eps.length})`}
      action={<div className="flex gap-2">
        <Button size="sm" variant="secondary" onClick={() => setFreeOpen(true)}><LockOpen className="size-3.5" /> Free up to…</Button>
        <Button size="sm" onClick={() => setAdding(true)}><Plus className="size-3.5" /> Add episodes</Button>
      </div>}
    >
      {loading && !eps.length ? <Spinner /> : (
        <Table
          head={["#", "Title", "Video", "Length", "Locked", "Coins", "Release", ""]}
          empty={!eps.length && <Empty icon={<Plus className="size-6" />} title="No episodes yet" text="Add episode slots, then upload a video to each one." action={<Button onClick={() => setAdding(true)}>Add episodes</Button>} />}
        >
          {eps.map((e) => (
            <tr key={e.id} className="hover:bg-surface2/40">
              <Td className="font-bold tabular">{e.number}</Td>
              <Td>
                <input defaultValue={e.title ?? ""} placeholder={`Episode ${e.number}`} onBlur={(ev) => ev.target.value !== (e.title ?? "") && patch(e, { title: ev.target.value || null })}
                  className="w-44 rounded-lg bg-transparent px-2 py-1 outline-none hover:bg-surface2 focus:bg-surface2" />
              </Td>
              <Td>
                <div className="flex items-center gap-2">
                  {statusBadge(e)}
                  <button title="Upload video" aria-label={`Upload video for episode ${e.number}`} onClick={() => { fileFor.current = e.id; fileInput.current?.click(); }}
                    className="rounded-full p-1.5 text-faint hover:bg-surface2 hover:text-text"><Upload className="size-4" /></button>
                </div>
              </Td>
              <Td className="tabular text-muted">{dur(e.duration_sec)}</Td>
              <Td>
                <div className="flex items-center gap-2">
                  <Toggle checked={e.is_locked} onChange={(v) => patch(e, { is_locked: v })} label={`Lock episode ${e.number}`} />
                  {e.is_locked ? <Lock className="size-3.5 text-faint" /> : <span className="text-xs font-semibold text-accent">Free</span>}
                </div>
              </Td>
              <Td>
                <input type="number" min={0} defaultValue={e.coin_price} disabled={!e.is_locked}
                  onBlur={(ev) => Number(ev.target.value) !== e.coin_price && patch(e, { coin_price: Math.max(0, Number(ev.target.value)) })}
                  className="w-16 rounded-lg bg-transparent px-2 py-1 tabular outline-none hover:bg-surface2 focus:bg-surface2 disabled:opacity-40" />
              </Td>
              <Td>
                <input type="datetime-local" defaultValue={toLocalInput(e.release_at)} onBlur={(ev) => patch(e, { release_at: fromLocalInput(ev.target.value) })}
                  className="rounded-lg bg-transparent px-2 py-1 text-xs text-muted outline-none hover:bg-surface2 focus:bg-surface2" />
              </Td>
              <Td><button aria-label={`Delete episode ${e.number}`} onClick={() => del(e)} className="rounded-full p-1.5 text-faint hover:bg-danger/10 hover:text-danger"><Trash2 className="size-4" /></button></Td>
            </tr>
          ))}
        </Table>
      )}
      <input ref={fileInput} type="file" accept="video/*" hidden onChange={(ev) => {
        const f = ev.target.files?.[0];
        if (f && fileFor.current) startUpload(fileFor.current, f);
        ev.target.value = "";
      }} />

      <Modal open={adding} onClose={() => setAdding(false)} title="Add episodes" footer={<><Button variant="ghost" onClick={() => setAdding(false)}>Cancel</Button><Button loading={busy} onClick={add}>Add {count}</Button></>}>
        <Field label="How many?" hint={`They start at episode ${(eps.at(-1)?.number ?? 0) + 1}. Episodes after ${show.default_free_count} are locked automatically.`}>
          <Input type="number" min={1} max={200} value={count} onChange={(e) => setCount(Number(e.target.value))} />
        </Field>
      </Modal>
      <Modal open={freeOpen} onClose={() => setFreeOpen(false)} title="Which episodes are free?" footer={<><Button variant="ghost" onClick={() => setFreeOpen(false)}>Cancel</Button><Button loading={busy} onClick={setFree}>Apply</Button></>}>
        <Field label="Free episodes" hint="Episodes 1 to this number become free; every later episode becomes locked. You can still toggle single episodes after.">
          <Input type="number" min={0} value={freeN} onChange={(e) => setFreeN(Number(e.target.value))} />
        </Field>
      </Modal>
    </Card>
  );
}

function FunnelView({ showId }: { showId: string }) {
  const { data, loading, error } = useLoad(() => rpc<Funnel>("admin_show_funnel", { p_show_id: showId }), [showId]);
  if (loading) return <Spinner />;
  if (error) return <ErrorNote error={error} />;
  const rows = data ?? [];
  const top = Math.max(1, ...rows.map((r) => r.viewers));
  return (
    <Card title="Where viewers stop" pad={false}>
      {!rows.length ? <Empty title="No episodes yet" /> : (
        <div className="space-y-1.5 p-5">
          <p className="mb-3 text-sm text-muted">People who started each episode. A big drop after a locked episode means the paywall is too early or the story slowed down.</p>
          {rows.map((r) => (
            <div key={r.episode_id} className="flex items-center gap-3 text-sm">
              <span className="w-10 shrink-0 text-right font-semibold tabular">{r.number}</span>
              <div className="h-6 flex-1 overflow-hidden rounded-md bg-surface2">
                <div className={cx("flex h-full items-center rounded-md px-2 text-[11px] font-bold text-white", r.is_locked ? "bg-primary" : "bg-accent text-on-accent")} style={{ width: `${Math.max(3, (r.viewers / top) * 100)}%` }}>
                  {r.viewers}
                </div>
              </div>
              <span className="w-28 shrink-0 text-xs text-faint tabular">{r.completed} finished · {r.unlocks} unlocks</span>
            </div>
          ))}
          <p className="pt-3 text-xs text-faint"><span className="mr-1 inline-block size-2 rounded-full bg-accent" />Free <span className="ml-3 mr-1 inline-block size-2 rounded-full bg-primary" />Locked</p>
        </div>
      )}
    </Card>
  );
}
