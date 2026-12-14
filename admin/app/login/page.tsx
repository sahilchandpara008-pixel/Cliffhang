"use client";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";

import { Button, ErrorNote, Field, Input } from "@/components/ui";
import { db, rpc } from "@/lib/supabase";

export default function LoginPage() {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (new URLSearchParams(window.location.search).get("denied")) setError("This account is not a Cliffhang admin.");
  }, []);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError(null);
    const { error } = await db().auth.signInWithPassword({ email, password });
    if (error) {
      setBusy(false);
      return setError(error.message === "Invalid login credentials" ? "Wrong email or password." : error.message);
    }
    const ok = await rpc<boolean>("is_admin").catch(() => false);
    if (!ok) {
      await db().auth.signOut();
      setBusy(false);
      return setError("This account is not a Cliffhang admin.");
    }
    router.replace("/");
  }

  return (
    <div className="grid min-h-screen lg:grid-cols-2">
      <div className="relative hidden overflow-hidden bg-[#140f26] lg:block">
        <div className="absolute -left-40 top-20 size-[520px] rounded-full bg-[#231a52]" />
        <div className="absolute -right-24 bottom-24 size-[320px] rounded-full bg-[#3a2a80]" />
        <div className="relative flex h-full flex-col justify-between p-12 text-white">
          <div className="flex items-end gap-1 text-2xl font-bold">cliffhang<span className="mb-2 size-2.5 rounded-full bg-[#5eead4]" /></div>
          <div>
            <p className="text-4xl font-bold leading-tight">Real stories,<br />fair price.</p>
            <p className="mt-4 max-w-sm text-[#b9b2d6]">Upload episodes, set what is free, answer viewers and confirm payments, all in one place.</p>
          </div>
        </div>
      </div>
      <div className="flex items-center justify-center p-6">
        <form onSubmit={submit} className="w-full max-w-sm space-y-5">
          <div>
            <h1 className="text-2xl font-bold">Sign in to Admin</h1>
            <p className="mt-1 text-sm text-muted">Only people listed as admins can open this panel.</p>
          </div>
          <Field label="Email">
            <Input type="email" autoComplete="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
          </Field>
          <Field label="Password">
            <Input type="password" autoComplete="current-password" required value={password} onChange={(e) => setPassword(e.target.value)} />
          </Field>
          <ErrorNote error={error} />
          <Button className="w-full" loading={busy} type="submit">Sign in</Button>
        </form>
      </div>
    </div>
  );
}
