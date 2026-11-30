// Rider reports layer: reports.json is written by the Telegram bot when a team member taps Approve.
// Each approved report becomes a short notice on its route, e.g. "Rider report (26 Nov): Stage has moved: Kamkunju".
// Only "approved" entries are shown, and only for NOTICE_DAYS after approval, so old reports fade out on their own.
// The rider's text is shown as plain text (never HTML). Pure functions, no DOM, so tests.html can import it.

const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
export const NOTICE_DAYS = 30;
const DAY_MS = 24 * 60 * 60 * 1000;

// raw is whatever reports.json held; a missing or broken file arrives as {} and gives no notices.
// Returns route -> list of notice texts, newest first. now can be swapped for a fixed time in tests.
export function parseReports(raw, now = Date.now()) {
  const notices = new Map();
  if (!Array.isArray(raw)) return notices;
  const kept = [];
  for (const r of raw) {
    if (!r || r.status !== "approved" || typeof r.route !== "string" || !r.route) continue;
    const when = Date.parse(r.approved_at);
    if (!Number.isFinite(when) || now - when > NOTICE_DAYS * DAY_MS || when - now > DAY_MS) continue;
    const problem = String(r.problem || "").trim();
    if (!problem) continue;
    const details = String(r.details || "").trim().slice(0, 200);
    const d = new Date(when);
    const date = d.getUTCDate() + " " + MONTHS[d.getUTCMonth()];
    kept.push({ route: r.route, when, text: "Rider report (" + date + "): " + problem + (details ? ": " + details : "") });
  }
  kept.sort((a, b) => b.when - a.when);
  for (const k of kept) {
    if (!notices.has(k.route)) notices.set(k.route, []);
    const list = notices.get(k.route);
    if (list.length < 2) list.push(k.text); // at most two notices per route, so a card stays readable
  }
  return notices;
}

// The notices for a route (newest first), or [] when it has none.
export const routeNotices = (notices, route) => notices.get(route) || [];
