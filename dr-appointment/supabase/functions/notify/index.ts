// notify · v1.1.0 · sends WhatsApp messages through AiSensy
// POST {booking_id}                      -> after a patient confirms: patient + doctor messages (once only)
// POST {booking_id, action:"cancel"}     -> doctor cancels (needs the doctor's login token)
import { createClient } from "npm:@supabase/supabase-js@2.119.2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });

const TYPE = { C: "In-clinic visit", P: "Phone consultation" } as Record<string, string>;
// '2026-12-10' (an IST calendar date) -> 'Thu, 10 Dec 2026', formatted in Asia/Kolkata on the server
const fmtDay = (d: string) => {
  const p = Object.fromEntries(new Intl.DateTimeFormat("en-GB", { timeZone: "Asia/Kolkata", weekday: "short", day: "2-digit", month: "short", year: "numeric" })
    .formatToParts(new Date(d + "T12:00:00+05:30")).map((x) => [x.type, x.value]));
  return `${p.weekday}, ${p.day} ${p.month} ${p.year}`;
};
// every AiSensy param must be a non-empty string
const P = (v: unknown, blank = "not given") => { const s = String(v ?? "").trim(); return s || blank; };
const fmtTime = (t: string) => { const [h, m] = t.split(":").map(Number); return `${((h + 11) % 12) + 1}:${String(m).padStart(2, "0")} ${h < 12 ? "AM" : "PM"}`; };

async function send(campaign: string, to: string, name: string, params: string[]) {
  const apiKey = Deno.env.get("AISENSY_API_KEY");
  if (!apiKey) return "skipped: AISENSY_API_KEY not set";
  const r = await fetch("https://backend.aisensy.com/campaign/t1/api/v2", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ apiKey, campaignName: campaign, destination: to, userName: name, templateParams: params, source: "dr-nirupama-booking" }),
  });
  const t = await r.text();
  return `${r.ok ? "ok" : "error " + r.status}: ${t.slice(0, 200)}`;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "POST only" }, 405);
  let body: { booking_id?: string; action?: string };
  try { body = await req.json(); } catch { return json({ error: "bad json" }, 400); }
  const id = String(body.booking_id || "");
  if (!/^[0-9a-f-]{36}$/i.test(id)) return json({ error: "bad booking_id" }, 400);

  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: s } = await db.from("settings").select("*").eq("id", 1).single();
  const { data: b } = await db.from("bookings").select("*").eq("id", id).single();
  if (!b || !s) return json({ error: "not found" }, 404);

  const day = fmtDay(b.day), time = fmtTime(b.slot);
  const mins = b.ctype === "C" ? s.clinic_minutes : s.phone_minutes;
  const to = "91" + String(b.mobile).replace(/\D/g, "").slice(-10);
  const log: string[] = [];

  if (body.action === "cancel") {
    const jwt = (req.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
    const { data: u } = await db.auth.getUser(jwt);
    const email = u?.user?.email?.toLowerCase();
    const { data: adm } = email ? await db.from("admins").select("email").eq("email", email) : { data: null };
    if (!adm?.length) return json({ error: "admin only" }, 403);
    if (b.status !== "cancelled") return json({ error: "booking is not cancelled" }, 400);
    if (b.whatsapp_optin) log.push("cancel: " + await send("appointment_cancelled_patient", to, b.patient_name, [P(b.patient_name), P(b.token), P(day), P(time)]));
    await db.from("bookings").update({ notify_log: [b.notify_log, ...log].filter(Boolean).join("\n") }).eq("id", id);
    return json({ ok: true, log });
  }

  if (b.status !== "booked") return json({ error: "booking not confirmed" }, 400);
  const upd: Record<string, unknown> = {};
  if (!b.notified_patient_at && b.whatsapp_optin) {
    const r = await send("appointment_confirmed_patient_v2", to, b.patient_name,
      [P(b.patient_name), P(b.token), P(TYPE[b.ctype]), P(`${day}, ${time}`), P(b.amount)]);
    log.push("patient: " + r);
    if (r.startsWith("ok")) upd.notified_patient_at = new Date().toISOString();
  }
  if (!b.notified_doctor_at) {
    const r = await send("new_appointment_doctor", s.doctor_whatsapp, "Dr. Nirupama Sharma",
      [P(b.patient_name), P(b.mobile), P(TYPE[b.ctype]), P(day), P(`${time} (${mins} min)`), P(b.token), P(b.amount), P(b.utr)]);
    log.push("doctor: " + r);
    if (r.startsWith("ok")) upd.notified_doctor_at = new Date().toISOString();
  }
  if (log.length) {
    upd.notify_log = [b.notify_log, ...log].filter(Boolean).join("\n");
    await db.from("bookings").update(upd).eq("id", id);
  }
  return json({ ok: true, log });
});
