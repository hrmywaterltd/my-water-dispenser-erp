export async function onRequestGet({ request }: { request: Request }) {
  const url = new URL(request.url);
  const key = url.searchParams.get("key") || "";
  if (!/^[a-f0-9]{48}$/.test(key)) {
    return new Response(JSON.stringify({ error: "Invalid technician app link." }), {
      status: 400,
      headers: { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" },
    });
  }
  const manifest = {
    id: "/?technician=" + key,
    name: "My Water Dispenser & Co. Technician Portal",
    short_name: "My Water Technician",
    start_url: "/?technician=" + key,
    scope: "/",
    display: "standalone",
    background_color: "#f4f8fa",
    theme_color: "#0b6477",
    description: "Personal Technician work report portal",
    icons: [
      { src: "https://ftytphhrzzfkppfzdeoo.supabase.co/storage/v1/object/public/company-assets/company/app-icon.png", sizes: "192x192", type: "image/png", purpose: "any" },
      { src: "https://ftytphhrzzfkppfzdeoo.supabase.co/storage/v1/object/public/company-assets/company/app-icon.png", sizes: "512x512", type: "image/png", purpose: "any" }
    ]
  };
  return new Response(JSON.stringify(manifest), {
    headers: {
      "Content-Type": "application/manifest+json; charset=utf-8",
      "Cache-Control": "no-store",
    },
  });
}
