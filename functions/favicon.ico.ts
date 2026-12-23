const PNG_BASE64 = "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";

export async function onRequestGet() {
  const binary = atob(PNG_BASE64);
  const bytes = Uint8Array.from(binary, (char) => char.charCodeAt(0));
  return new Response(bytes, {
    status: 200,
    headers: {
      "Content-Type": "image/png",
      "Content-Length": String(bytes.byteLength),
      "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
      "CDN-Cache-Control": "no-store",
      "Cloudflare-CDN-Cache-Control": "no-store",
      "X-Content-Type-Options": "nosniff",
    },
  });
}
