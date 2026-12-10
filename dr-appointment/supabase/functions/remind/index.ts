// remind · v1.2.1 · WhatsApp reminders through AiSensy, run every 5 minutes by pg_cron
// patient: 2 h before (settings.patient_remind_min) · doctor: 15 min before (settings.doctor_remind_min)
// Each reminder is sent once; it is marked sent only when AiSensy accepts it.
import { createClient } from "npm:@supabase/supabase-js@2.119.2";

const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { "Content-Type": "application/json" } });
const P = (v: unknown, blank = "not given") => { const s = String(v ?? "").trim(); return s || blank; };
const fmtTime = (t: string) => { const [h, m] = t.split(":").map(Number); return `${((h + 11) % 12) + 1}:${String(m).padStart(2, "0")} ${h < 12 ? "AM" : "PM"}`; };

async function send(campaign: string, to: string, name: string, params: string[]) {
  const apiKey = Deno.env.get("AISENSY_API_KEY");
  if (!apiKey) return "skipped: AISENSY_API_KEY not set";
  const r = await fetch("https://backend.aisensy.com/campaign/t1/api/v2", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ apiKey, campaignName: campaign, destination: to, userName: name, templateParams: params, source: "dr-nirupama-reminder" }),
  });
  const t = await r.text();
  return `${r.ok ? "ok" : "error " + r.status}: ${t.slice(0, 200)}`;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "POST only" }, 405);
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: s } = await db.from("settings").select("*").eq("id", 1).single();
  if (!s?.reminders_enabled) return json({ ok: true, sent: 0, note: "reminders switched off in settings" });
  const { data: due, error } = await db.rpc("due_reminders");
  if (error) return json({ error: error.message }, 500);
  if (!due?.length) return json({ ok: true, sent: 0 });
  const out: string[] = [];

  for (const d of due as { id: string; kind: string }[]) {
    const { data: b } = await db.from("bookings").select("*").eq("id", d.id).single();
    if (!b || b.status !== "booked") continue;
    const time = fmtTime(b.slot), clinic = b.ctype === "C";
    let r: string;
    if (d.kind === "patient") {
      r = await send(clinic ? "reminder_clinic_patient" : "reminder_phone_patient", "91" + String(b.mobile).replace(/\D/g, "").slice(-10),
        b.patient_name, [P(b.patient_name), P(time), P(b.token)]);
    } else {
      r = await send(clinic ? "reminder_walkin_doctor" : "reminder_call_doctor", P(s.doctor_whatsapp), "Dr. Nirupama Sharma",
        [P(time), P(b.patient_name), P(b.mobile), P(b.token), P(b.visit_type, "Consultation")]);
    }
    const ok = r.startsWith("ok");
    const upd: Record<string, unknown> = ok
      ? { [d.kind === "patient" ? "reminded_patient_at" : "reminded_doctor_at"]: new Date().toISOString(),
          notify_log: [b.notify_log, `reminder ${d.kind}: ${r}`].filter(Boolean).join("\n") }
      : { remind_error: `${new Date().toISOString()} ${d.kind}: ${r}` };
    await db.from("bookings").update(upd).eq("id", b.id);
    out.push(`${b.token} ${d.kind}: ${r}`);
  }
  return json({ ok: true, sent: out.length, log: out });
});
