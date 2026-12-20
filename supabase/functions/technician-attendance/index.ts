import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status, headers: cors });
const url = Deno.env.get("SUPABASE_URL")!;
const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
const db = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });

const hex = (bytes: Uint8Array) => [...bytes].map((b) => b.toString(16).padStart(2, "0")).join("");
const fromHex = (value: string) => new Uint8Array(value.match(/.{1,2}/g)?.map((x) => parseInt(x, 16)) ?? []);
const sha256 = async (value: string) => hex(new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value))));
async function hashPin(pin: string, saltHex: string) {
  const material = await crypto.subtle.importKey("raw", new TextEncoder().encode(pin), "PBKDF2", false, ["deriveBits"]);
  const bits = await crypto.subtle.deriveBits({ name: "PBKDF2", salt: fromHex(saltHex), iterations: 150000, hash: "SHA-256" }, material, 256);
  return hex(new Uint8Array(bits));
}
function secureEqual(a: string, b: string) {
  if (a.length !== b.length) return false;
  let out = 0;
  for (let i = 0; i < a.length; i++) out |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return out === 0;
}
function dhakaNow() {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: "Asia/Dhaka", year: "numeric", month: "2-digit", day: "2-digit",
    hour: "2-digit", minute: "2-digit", second: "2-digit", hourCycle: "h23",
  }).formatToParts(new Date());
  const p = Object.fromEntries(parts.map((x) => [x.type, x.value]));
  return { date: `${p.year}-${p.month}-${p.day}`, time: `${p.hour}:${p.minute}:${p.second}` };
}
async function employeeForSession(token: string) {
  if (!token || token.length < 40) return null;
  const digest = await sha256(token);
  const { data: credential } = await db.from("technician_attendance_credentials")
    .select("employee_id,session_expires_at").eq("session_hash", digest).maybeSingle();
  if (!credential || !credential.session_expires_at || new Date(credential.session_expires_at).getTime() <= Date.now()) return null;
  const { data: employee } = await db.from("employees")
    .select("id,full_name,employee_code,job_title,employment_status,deleted_at,photo_path")
    .eq("id", credential.employee_id).maybeSingle();
  if (!employee || employee.employment_status !== "active" || employee.deleted_at ||
      !String(employee.job_title || "").toLowerCase().includes("technician")) return null;
  return employee;
}
Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);
  try {
    const body = await req.json();
    const action = String(body.action || "");
    if (action === "set_pin") {
      const authHeader = req.headers.get("Authorization") || "";
      const accessToken = authHeader.replace(/^Bearer\s+/i, "");
      if (!accessToken) return json({ error: "Admin sign-in required." }, 401);
      const authClient = createClient(url, anonKey, { auth: { persistSession: false, autoRefreshToken: false } });
      const { data: authData, error: authError } = await authClient.auth.getUser(accessToken);
      if (authError || !authData.user) return json({ error: "Admin session is invalid." }, 401);
      const { data: profile } = await db.from("profiles").select("role").eq("id", authData.user.id).maybeSingle();
      if (!profile || !["owner", "admin"].includes(profile.role)) return json({ error: "Only Owner/Admin can set a Technician PIN." }, 403);
      const employeeId = String(body.employee_id || "");
      const pin = String(body.pin || "");
      if (!/^[0-9a-f-]{36}$/i.test(employeeId) || pin.length < 4 || pin.length > 64) return json({ error: "Employee ID or PIN format is invalid." }, 400);
      const { data: employee } = await db.from("employees").select("id,job_title,employment_status,deleted_at").eq("id", employeeId).maybeSingle();
      if (!employee || employee.employment_status !== "active" || employee.deleted_at ||
          !String(employee.job_title || "").toLowerCase().includes("technician")) return json({ error: "Active Technician employee not found." }, 404);
      const salt = crypto.getRandomValues(new Uint8Array(16));
      const pinHash = await hashPin(pin, hex(salt));
      const { data: existingCredential, error: existingCredentialError } = await db.from("technician_attendance_credentials").select("portal_key").eq("employee_id", employeeId).maybeSingle();
      if (existingCredentialError) throw existingCredentialError;
      const portalKey = existingCredential?.portal_key || hex(crypto.getRandomValues(new Uint8Array(24)));
      const portalKeyHash = await sha256(portalKey);
      const { error } = await db.from("technician_attendance_credentials").upsert({
        employee_id: employeeId, pin_hash: pinHash, pin_salt: hex(salt), portal_key_hash: portalKeyHash, portal_key: portalKey,
        failed_attempts: 0, locked_until: null, session_hash: null, session_expires_at: null,
        updated_at: new Date().toISOString(),
      }, { onConflict: "employee_id" });
      if (error) throw error;
      return json({ ok: true, portal_key: portalKey, message: "Technician personal attendance link created." });
    }
    if (action === "get_link") {
      const authHeader = req.headers.get("Authorization") || "";
      const accessToken = authHeader.replace(/^Bearer\s+/i, "");
      if (!accessToken) return json({ error: "Admin sign-in required." }, 401);
      const authClient = createClient(url, anonKey, { auth: { persistSession: false, autoRefreshToken: false } });
      const { data: authData, error: authError } = await authClient.auth.getUser(accessToken);
      if (authError || !authData.user) return json({ error: "Admin session is invalid." }, 401);
      const { data: profile } = await db.from("profiles").select("role").eq("id", authData.user.id).maybeSingle();
      if (!profile || !["owner", "admin"].includes(profile.role)) return json({ error: "Only Owner/Admin can retrieve a Technician link." }, 403);
      const employeeId = String(body.employee_id || "");
      const { data: employee } = await db.from("employees").select("id,job_title,employment_status,deleted_at").eq("id", employeeId).maybeSingle();
      if (!employee || employee.deleted_at || !String(employee.job_title || "").toLowerCase().includes("technician")) return json({ error: "Technician employee not found." }, 404);
      const { data: credential, error: credentialError } = await db.from("technician_attendance_credentials").select("portal_key").eq("employee_id", employeeId).maybeSingle();
      if (credentialError) throw credentialError;
      if (!credential) return json({ error: "Set and save a Technician password first to generate the personal link." }, 409);
      let portalKey = credential.portal_key || "";
      if (!portalKey) {
        portalKey = hex(crypto.getRandomValues(new Uint8Array(24)));
        const { error: updateError } = await db.from("technician_attendance_credentials").update({ portal_key: portalKey, portal_key_hash: await sha256(portalKey), updated_at: new Date().toISOString() }).eq("employee_id", employeeId);
        if (updateError) throw updateError;
      }
      return json({ ok: true, portal_key: portalKey });
    }
    if (action === "portal_info") {
      const portalKey = String(body.portal_key || "");
      if (!/^[a-f0-9]{48}$/.test(portalKey)) return json({ error: "Invalid personal link." }, 400);
      const { data: credential } = await db.from("technician_attendance_credentials")
        .select("employee_id").eq("portal_key_hash", await sha256(portalKey)).maybeSingle();
      if (!credential) return json({ error: "Personal link not found." }, 404);
      const { data: employee } = await db.from("employees").select("id,full_name,job_title,employment_status,deleted_at,photo_path")
        .eq("id", credential.employee_id).maybeSingle();
      if (!employee || employee.employment_status !== "active" || employee.deleted_at ||
          !String(employee.job_title || "").toLowerCase().includes("technician")) return json({ error: "Technician is inactive." }, 404);
      return json({ employee: { full_name: employee.full_name, photo_path: employee.photo_path || null } });
    }
    if (action === "verify") {
      const portalKey = String(body.portal_key || "");
      const pin = String(body.pin || "");
      if (!/^[a-f0-9]{48}$/.test(portalKey) || pin.length < 4 || pin.length > 64) return json({ error: "Password is incorrect or this link is invalid." }, 401);
      const portalKeyHash = await sha256(portalKey);
      const { data: credential } = await db.from("technician_attendance_credentials")
        .select("employee_id,pin_hash,pin_salt,failed_attempts,locked_until").eq("portal_key_hash", portalKeyHash).maybeSingle();
      if (!credential) return json({ error: "Password is incorrect or this link is invalid." }, 401);
      const { data: employee, error: employeeError } = await db.from("employees")
        .select("id,full_name,employee_code,job_title,employment_status,deleted_at")
        .eq("id", credential.employee_id).eq("employment_status", "active").is("deleted_at", null).maybeSingle();
      if (employeeError || !employee || !String(employee.job_title || "").toLowerCase().includes("technician"))
        return json({ error: "Password is incorrect or this link is invalid." }, 401);
      if (credential.locked_until && new Date(credential.locked_until).getTime() > Date.now())
        return json({ error: "Too many incorrect password attempts. Please try again later." }, 429);
      const candidate = await hashPin(pin, credential.pin_salt);
      if (!secureEqual(candidate, credential.pin_hash)) {
        const attempts = Number(credential.failed_attempts || 0) + 1;
        await db.from("technician_attendance_credentials").update({
          failed_attempts: attempts >= 5 ? 0 : attempts,
          locked_until: attempts >= 5 ? new Date(Date.now() + 15 * 60 * 1000).toISOString() : null,
        }).eq("employee_id", employee.id);
        return json({ error: attempts >= 5 ? "Too many incorrect password attempts. Locked for 15 minutes." : "Password is incorrect." }, 401);
      }
      const raw = crypto.getRandomValues(new Uint8Array(32));
      const sessionToken = hex(raw);
      const sessionHash = await sha256(sessionToken);
      const expires = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString();
      const { error: updateError } = await db.from("technician_attendance_credentials").update({
        failed_attempts: 0, locked_until: null, session_hash: sessionHash, session_expires_at: expires,
      }).eq("employee_id", employee.id);
      if (updateError) throw updateError;
      const { data: requests, error: historyError } = await db.from("technician_attendance_requests").select("id,attendance_date,check_in,note,status,rejection_note")
        .eq("employee_id", employee.id).order("submitted_at", { ascending: false }).limit(1000);
      if (historyError) throw historyError;
      return json({ session_token: sessionToken, employee, requests: requests || [] });
    }
    if (action === "history" || action === "submit") {
      const employee = await employeeForSession(String(body.session_token || ""));
      if (!employee) return json({ error: "Session expired. Please sign in again with your personal link and password." }, 401);
      if (action === "history") {
        const { data, error } = await db.from("technician_attendance_requests").select("id,attendance_date,check_in,note,status,rejection_note")
          .eq("employee_id", employee.id).order("submitted_at", { ascending: false }).limit(1000);
        if (error) throw error;
        return json({ employee, requests: data || [] });
      }
      const { date, time } = dhakaNow();
      const note = String(body.note || "").trim().slice(0, 500);
      const latitude = body.latitude == null ? null : Number(body.latitude);
      const longitude = body.longitude == null ? null : Number(body.longitude);
      const accuracy = body.location_accuracy_m == null ? null : Number(body.location_accuracy_m);
      if (latitude != null && (!Number.isFinite(latitude) || latitude < -90 || latitude > 90)) return json({ error: "Invalid GPS latitude." }, 400);
      if (longitude != null && (!Number.isFinite(longitude) || longitude < -180 || longitude > 180)) return json({ error: "Invalid GPS longitude." }, 400);
      if (accuracy != null && (!Number.isFinite(accuracy) || accuracy < 0)) return json({ error: "Invalid GPS accuracy." }, 400);
      const { error } = await db.from("technician_attendance_requests").insert({
        employee_id: employee.id, employee_name: employee.full_name, submitted_by: null,
        attendance_date: date, check_in: time, note: note || null, latitude, longitude,
        location_accuracy_m: accuracy, status: "pending",
      });
      if (error) throw error;
      return json({ ok: true, message: "Attendance request জমা হয়েছে। Owner/Admin Approve করলে Register-এ যুক্ত হবে।" });
    }
    return json({ error: "Unknown action." }, 400);
  } catch (error) {
    console.error("technician-attendance error", error);
    return json({ error: "Server error. Please try again or contact the ERP admin." }, 500);
  }
});
