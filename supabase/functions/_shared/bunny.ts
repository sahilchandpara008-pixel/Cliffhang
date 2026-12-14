// Bunny Stream helpers. Keys live in Supabase Edge Function secrets, never in the app.
import { env } from "./util.ts";

const API = "https://video.bunnycdn.com";

export function libraryId(): string {
  return env("BUNNY_LIBRARY_ID");
}

export async function bunnyApi(path: string, init: RequestInit = {}): Promise<any> {
  const res = await fetch(`${API}${path}`, {
    ...init,
    headers: {
      AccessKey: env("BUNNY_API_KEY"),
      Accept: "application/json",
      "Content-Type": "application/json",
      ...(init.headers ?? {}),
    },
  });
  const body = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`Bunny ${res.status}: ${JSON.stringify(body)}`);
  return body;
}

export async function sha256Hex(s: string): Promise<string> {
  const d = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s));
  return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

export function b64url(bytes: Uint8Array): string {
  let s = "";
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

/** Pre-signed TUS upload: SHA256(library_id + api_key + expiration_time + video_id). */
export async function tusSignature(videoId: string, expires: number): Promise<string> {
  return await sha256Hex(`${libraryId()}${env("BUNNY_API_KEY")}${expires}${videoId}`);
}

/**
 * Bunny CDN "advanced" path token, signed for the whole video folder so the playlist
 * and every segment work: token = "HS256-" + Base64URL(HMAC-SHA256(key, path + expires + "token_path=" + path)).
 */
export async function signedFolderToken(folder: string, expires: number, key: string): Promise<string> {
  const k = await crypto.subtle.importKey("raw", new TextEncoder().encode(key), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const mac = await crypto.subtle.sign("HMAC", k, new TextEncoder().encode(`${folder}${expires}token_path=${folder}`));
  return "HS256-" + b64url(new Uint8Array(mac));
}

/** Playlist and thumbnail links for one video. Signed when BUNNY_TOKEN_KEY is set. */
export async function playbackUrls(guid: string, ttlSec: number): Promise<{ hls: string; thumb: string }> {
  const host = env("BUNNY_CDN_HOST").replace(/^https?:\/\//, "").replace(/\/+$/, "");
  const key = Deno.env.get("BUNNY_TOKEN_KEY");
  if (!key) {
    return { hls: `https://${host}/${guid}/playlist.m3u8`, thumb: `https://${host}/${guid}/thumbnail.jpg` };
  }
  const folder = `/${guid}/`;
  const expires = Math.floor(Date.now() / 1000) + ttlSec;
  const token = await signedFolderToken(folder, expires, key);
  const prefix = `https://${host}/bcdn_token=${token}&expires=${expires}&token_path=${encodeURIComponent(folder)}`;
  return { hls: `${prefix}/${guid}/playlist.m3u8`, thumb: `${prefix}/${guid}/thumbnail.jpg` };
}
