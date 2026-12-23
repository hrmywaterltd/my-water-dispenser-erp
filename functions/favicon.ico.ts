const FAVICON_URL = "https://ftytphhrzzfkppfzdeoo.supabase.co/storage/v1/object/public/company-assets/company/favicon";
const DEFAULT_ICON_URL = "https://ftytphhrzzfkppfzdeoo.supabase.co/storage/v1/object/public/company-assets/company/app-icon.png";

export async function onRequestGet() {
  let upstream: Response;
  try {
    upstream = await fetch(FAVICON_URL, { headers: { "Cache-Control": "no-cache" } });
    if (!upstream.ok) {
      upstream = await fetch(DEFAULT_ICON_URL, { headers: { "Cache-Control": "no-cache" } });
    }
    if (!upstream.ok || !upstream.body) {
      return new Response("Favicon unavailable", {
        status: 404,
        headers: { "Cache-Control": "no-store" },
      });
    }
    const headers = new Headers(upstream.headers);
    headers.set("Cache-Control", "no-store, no-cache, must-revalidate, max-age=0");
    headers.set("CDN-Cache-Control", "no-store");
    headers.set("Cloudflare-CDN-Cache-Control", "no-store");
    headers.set("X-Content-Type-Options", "nosniff");
    headers.delete("content-length");
    return new Response(upstream.body, { status: 200, headers });
  } catch {
    return new Response("Favicon unavailable", {
      status: 502,
      headers: { "Cache-Control": "no-store" },
    });
  }
}
