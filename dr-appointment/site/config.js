// Dr Nirupama Sharma booking · config v1.0.0 (publishable key is safe to be public; data is protected by row-level security)
window.CFG = {
  url: "https://bmcqhgzgcdigogkxzqux.supabase.co",
  key: "sb_publishable_YnFX8iaoO9DSZZhZGxvA9A_hrL9jNKr",
  version: "1.0.0",
};
window.T = {
  names: { C: "In-clinic visit", P: "Phone consultation" },
  msg: { C: "Please arrive 10 minutes early. The clinic address will be shared on WhatsApp.",
         P: "The doctor will call you on your mobile at the slot time. Keep your reports handy." },
  // '18:30' -> '6:30 PM'
  time: t => { const [h, m] = t.split(":").map(Number); return `${((h + 11) % 12) + 1}:${String(m).padStart(2, "0")} ${h < 12 ? "AM" : "PM"}`; },
  // '2026-12-10' -> Date at local midnight (never parse as UTC)
  date: s => { const [y, m, d] = s.split("-").map(Number); return new Date(y, m - 1, d); },
  esc: x => String(x ?? "").replace(/[&<>"']/g, c => "&#" + c.charCodeAt(0) + ";"),
};
