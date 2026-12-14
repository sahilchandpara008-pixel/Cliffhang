"use client";
import {
  BarChart3, Clapperboard, CreditCard, LayoutList, LifeBuoy, LogOut, Menu, Monitor, Moon, Settings, ShieldCheck, Sun, Trash2, Users,
} from "lucide-react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useEffect, useState, type ReactNode } from "react";

import { db, rpc } from "@/lib/supabase";
import { cx, Spinner, ToastProvider } from "./ui";

const NAV = [
  { href: "/", label: "Dashboard", icon: BarChart3 },
  { href: "/shows", label: "Shows", icon: Clapperboard },
  { href: "/home-rows", label: "Home rows", icon: LayoutList },
  { href: "/users", label: "Users", icon: Users },
  { href: "/payments", label: "Payments", icon: CreditCard },
  { href: "/support", label: "Support", icon: LifeBuoy },
  { href: "/deletions", label: "Deletion requests", icon: Trash2 },
  { href: "/settings", label: "Settings", icon: Settings },
  { href: "/admins", label: "Admins", icon: ShieldCheck },
];

type Theme = "system" | "light" | "dark";
function applyTheme(t: Theme) {
  localStorage.setItem("ch-theme", t);
  const dark = t === "dark" || (t === "system" && matchMedia("(prefers-color-scheme: dark)").matches);
  document.documentElement.dataset.theme = dark ? "dark" : "light";
}

export function Shell({ children }: { children: ReactNode }) {
  const router = useRouter();
  const path = usePathname();
  const [state, setState] = useState<"checking" | "ok">("checking");
  const [email, setEmail] = useState("");
  const [open, setOpen] = useState(false);
  const [theme, setTheme] = useState<Theme>("system");
  const [badges, setBadges] = useState<{ tickets: number; payments: number; deletions: number }>({ tickets: 0, payments: 0, deletions: 0 });

  useEffect(() => {
    setTheme((localStorage.getItem("ch-theme") as Theme) || "system");
    (async () => {
      const { data } = await db().auth.getSession();
      if (!data.session) return router.replace("/login");
      const isAdmin = await rpc<boolean>("is_admin").catch(() => false);
      if (!isAdmin) {
        await db().auth.signOut();
        return router.replace("/login?denied=1");
      }
      setEmail(data.session.user.email ?? "");
      setState("ok");
      const [t, p, d] = await Promise.all([
        db().from("support_tickets").select("id", { count: "exact", head: true }).eq("status", "open"),
        db().from("payment_orders").select("id", { count: "exact", head: true }).eq("status", "submitted"),
        db().from("deletion_requests").select("user_id", { count: "exact", head: true }).is("done_at", null),
      ]);
      setBadges({ tickets: t.count ?? 0, payments: p.count ?? 0, deletions: d.count ?? 0 });
    })();
  }, [router]);

  useEffect(() => setOpen(false), [path]);

  if (state === "checking") return <div className="min-h-screen"><Spinner label="Checking your access…" /></div>;

  const badgeFor = (href: string) => (href === "/support" ? badges.tickets : href === "/payments" ? badges.payments : href === "/deletions" ? badges.deletions : 0);
  const nav = (
    <nav className="flex flex-col gap-1">
      {NAV.map(({ href, label, icon: Icon }) => {
        const active = href === "/" ? path === "/" : path.startsWith(href);
        const b = badgeFor(href);
        return (
          <Link
            key={href}
            href={href}
            className={cx(
              "flex items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-medium transition",
              active ? "bg-primary text-on-primary" : "text-muted hover:bg-surface2 hover:text-text",
            )}
          >
            <Icon className="size-[18px]" />
            <span className="flex-1">{label}</span>
            {b > 0 && <span className={cx("rounded-full px-2 text-xs font-bold", active ? "bg-white/20" : "bg-accent-soft text-accent")}>{b}</span>}
          </Link>
        );
      })}
    </nav>
  );

  const sidebar = (
    <div className="flex h-full flex-col gap-6 p-4">
      <Link href="/" className="flex items-end gap-1 px-2 pt-2">
        <span className="text-xl font-bold tracking-tight">cliffhang</span>
        <span className="mb-1.5 size-2 rounded-full bg-accent" />
        <span className="mb-0.5 ml-2 rounded-full bg-surface2 px-2 py-0.5 text-[10px] font-bold uppercase tracking-wider text-muted">Admin</span>
      </Link>
      {nav}
      <div className="mt-auto space-y-3">
        <div className="flex rounded-full bg-surface2 p-1" role="radiogroup" aria-label="Theme">
          {([["system", Monitor], ["light", Sun], ["dark", Moon]] as const).map(([t, Icon]) => (
            <button
              key={t}
              role="radio"
              aria-checked={theme === t}
              aria-label={t === "system" ? "Device default" : t}
              onClick={() => (setTheme(t), applyTheme(t))}
              className={cx("flex flex-1 justify-center rounded-full py-1.5", theme === t ? "bg-surface text-text shadow-sm" : "text-faint")}
            >
              <Icon className="size-4" />
            </button>
          ))}
        </div>
        <div className="flex items-center gap-2 rounded-xl px-2 py-1">
          <div className="grid size-8 place-items-center rounded-full bg-primary text-xs font-bold text-on-primary">{email.slice(0, 1).toUpperCase() || "A"}</div>
          <p className="min-w-0 flex-1 truncate text-xs text-muted">{email}</p>
          <button
            aria-label="Sign out"
            title="Sign out"
            className="rounded-full p-1.5 text-faint hover:bg-surface2 hover:text-text"
            onClick={async () => {
              await db().auth.signOut();
              router.replace("/login");
            }}
          >
            <LogOut className="size-4" />
          </button>
        </div>
      </div>
    </div>
  );

  return (
    <ToastProvider>
      <div className="min-h-screen lg:grid lg:grid-cols-[248px_1fr]">
        <aside className="sticky top-0 hidden h-screen border-r border-line bg-surface lg:block">{sidebar}</aside>
        <div className="flex items-center justify-between border-b border-line bg-surface px-4 py-3 lg:hidden">
          <span className="font-bold">cliffhang <span className="text-accent">•</span> Admin</span>
          <button aria-label="Menu" onClick={() => setOpen(true)} className="rounded-full p-2 hover:bg-surface2"><Menu className="size-5" /></button>
        </div>
        {open && (
          <div className="fixed inset-0 z-40 bg-black/40 lg:hidden" onClick={() => setOpen(false)}>
            <aside className="h-full w-72 bg-surface" onClick={(e) => e.stopPropagation()}>{sidebar}</aside>
          </div>
        )}
        <main className="mx-auto w-full max-w-[1200px] px-4 py-8 sm:px-8">{children}</main>
      </div>
    </ToastProvider>
  );
}

