import { NextResponse, type NextRequest } from "next/server";

// The admin panel answers only on its private address. Anyone opening the old,
// easy-to-guess address is sent to the public website instead.
const OLD_HOSTS = new Set(["cliffhang-admin.vercel.app"]);

export function proxy(req: NextRequest) {
  if (OLD_HOSTS.has(req.headers.get("host") ?? "")) {
    return NextResponse.redirect("https://cliffhang-app.vercel.app", 308);
  }
  return NextResponse.next();
}

export const config = { matcher: "/:path*" };
