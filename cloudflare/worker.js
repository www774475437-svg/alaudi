// خادم الشيخ موفق الفاضلي العودي: فهرس قنواته العامة، ونقلها مرتبةً إلى القناة الجديدة،
// ونقل كل منشور جديد وحده، وما يقرؤه التطبيق من دروس ومقالات وصوت.
const CHANNELS = [
  "Muhammad_bin_Abdu053", "Doctrine_lessons0535", "Riyadhoftherighteous0535",
  "Grammar_lessons0535", "Systemati_lessons0535", "MawafaqAlOudi0535",
  "Goodluck05355", "Literature_channel0535", "whudicycjdksiucgvgvkxo",
  "MuwaffaqAlFadhiliAlAudi0535", "cmoutaskoutaskisanICTNdlofe",
];
// القنوات العامة: فيها التلاوات والمقتطفات والمحاضرات والمقالات مختلطة.
const GEN = ["whudicycjdksiucgvgvkxo", "MuwaffaqAlFadhiliAlAudi0535", "cmoutaskoutaskisanICTNdlofe"];
const PAGES_PER_RUN = 5;
const TARGET = -1005803164119;
const TARGET_C = "5803164119";
const RESERVED = 10;

// [رقم السلسلة، الاسم، القسم، القناة إن كانت لها قناة واحدة]
const SERIES = [
  [1, "دروس في توحيد الألوهية", "العقيدة والتوحيد", "Muhammad_bin_Abdu053"],
  [2, "دروس العقيدة", "العقيدة والتوحيد", "Doctrine_lessons0535"],
  [3, "شرح رياض الصالحين", "الحديث", "Riyadhoftherighteous0535"],
  [4, "دروس النحو", "اللغة العربية", "Grammar_lessons0535"],
  [5, "دروس منهجية", "المنهج", "Systemati_lessons0535"],
  [6, "الخطب الصوتية", "الخطب", "MawafaqAlOudi0535"],
  [7, "المحاضرات والكلمات", "المحاضرات", ""],
  [8, "التلاوات", "التلاوات", ""],
  [9, "المقتطفات", "المقتطفات", ""],
  [10, "الخطب المكتوبة", "الخطب", "Goodluck05355"],
  [11, "الكتب والرسائل", "الكتب", ""],
  [12, "المقالات والفوائد", "المقالات", ""],
];
const SID = Object.fromEntries(SERIES.map((s) => [s[0], s]));
const ENT = { amp: "&", lt: "<", gt: ">", quot: '"', "#39": "'", nbsp: " " };
const CORS = { "access-control-allow-origin": "*", "access-control-allow-methods": "GET,POST,OPTIONS", "access-control-allow-headers": "*" };

function plain(html) {
  return html.replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]+>/g, "")
    .replace(/&#(\d+);/g, (_, n) => String.fromCodePoint(+n))
    .replace(/&#x([0-9a-f]+);/gi, (_, n) => String.fromCodePoint(parseInt(n, 16)))
    .replace(/&(amp|lt|gt|quot|#39|nbsp|rlm|lrm);/g, (_, k) => ENT[k] || "").trim();
}
function inner(chunk, cls) {
  const at = chunk.search(new RegExp('class="[^"]*\\b' + cls + '\\b[^"]*"'));
  if (at < 0) return "";
  const open = chunk.lastIndexOf("<", at);
  const tag = /^<(\w+)/.exec(chunk.slice(open))[1];
  const start = chunk.indexOf(">", at) + 1;
  const re = new RegExp("<(/?)" + tag + "\\b", "g");
  re.lastIndex = start;
  let depth = 1, m;
  while ((m = re.exec(chunk))) {
    depth += m[1] ? -1 : 1;
    if (!depth) return plain(chunk.slice(start, m.index));
  }
  return plain(chunk.slice(start));
}
function audioName(t) { return /\.(mp3|m4a|ogg|opus|wav|aac|amr|wma|flac)\.?$/i.test(t) || /^(AUD|PTT)-\d/.test(t); }
function parsePage(html, chan) {
  const out = [];
  const parts = html.split(/(?=<div class="tgme_widget_message_wrap)/).slice(1);
  for (const c of parts) {
    const idm = new RegExp('data-post="' + chan + '/(\\d+)"', "i").exec(c);
    if (!idm) continue;
    const has = (k) => c.includes(k);
    let kind = "text";
    if (has("tgme_widget_message_voice")) kind = "voice";
    else if (has("tgme_widget_message_roundvideo")) kind = "round";
    else if (has("tgme_widget_message_video")) kind = "video";
    else if (has("tgme_widget_message_document")) kind = "file";
    else if (has("tgme_widget_message_photo")) kind = "photo";
    else if (has("tgme_widget_message_service") || has("service_message")) kind = "service";
    const title = inner(c, "tgme_widget_message_document_title");
    const extra = inner(c, "tgme_widget_message_document_extra");
    if (kind === "file" && audioName(title)) kind = "audio";
    if (kind === "file" && has("audio") && !/\.\w{2,5}$/.test(title)) kind = "audio";
    const dur = inner(c, "tgme_widget_message_voice_duration") || inner(c, "message_video_duration");
    const dm = /<time[^>]*datetime="([^"]+)"/.exec(c);
    const fwd = inner(c, "tgme_widget_message_forwarded_from_name");
    out.push({ id: +idm[1], kind, title, extra, text: inner(c, "tgme_widget_message_text"), date: dm ? dm[1] : "", dur, fwd });
  }
  return out;
}

// ---------- العناوين والتصنيف ----------
const NOISE = /[\u{1F000}-\u{1FAFF}\u{2190}-\u{21FF}\u{2300}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}\u{200D}\u{25A0}-\u{25FF}\u{2460}-\u{24FF}*_~`↓◇═╔╗╚╝║]/gu;
const BOILER = [/بسم\s*الل[ـه]+\s*الرحم[ـ]*ن\s*الرحي[ـ]*م/g, /يسرنا\s+في\s+قناة[^\n]*/g, /أن\s+نقدم\s+لكم/g, /تسجيلات\s+التوحيد\s+السلفية\s+تقدم\s+لكم\s*:?/g, /تقدم\s+لكم\s*:?/g, /Copy of/g];
function tidy(s) { return s.replace(NOISE, " ").replace(/[ \t\u00a0]+/g, " ").replace(/\n\s*\n+/g, "\n").trim(); }
function strip(s) { return s.replace(/^[\s(«《\[{"'“:\-–—.،]+|[\s)»》\]}"'”:\-–—.،]+$/g, "").replace(/\s+/g, " ").trim(); }
const GENERIC = /^(#?سلسلة[ _](الخطب|مقتطفات)[^\n]*|#\S+|خطبة( ال)?جمعة|خطبة|كلمة|محاضرة|موعظة|مقتطف|سلسلة مقتطفات|قيمة منوعة|منارة.?العلم.?السلفية|درس|فائدة)$/;
function cut(t) {
  t = t.replace(/أنا أتشارك\s*'([^']+)'\s*معك/, "$1");
  const i = t.search(/\)\)|»|》|\s+المدة|\s+رقم\s+(ال)?(فائدة|فتوى|مقتطف|تلاوة|السلسلة)|\s+(?:للشيخ|لشيخنا|لأبي|ﻷبي|لابي)\s/);
  if (i > 3) t = t.slice(0, i);
  t = t.replace(/(^|\s)\d{6,}(?=\s|$)/g, " ");
  return strip(t);
}
function titleOf(text) { const t = titleOf0(text); return t ? cut(t).slice(0, 140) : ""; }
function titleOf0(text) {
  let t = tidy((text || "").replace(/&(rlm|lrm);/g, "").replace(/\u200f|\u200e/g, ""));
  if (/^مقطع صوتي من/.test(t)) return "";
  if (!t) return "";
  for (const b of BOILER) t = t.replace(b, " ");
  t = t.replace(/[ \t]+/g, " ").trim();
  const m = /(خطبة(?:\s+جمعة)?|محاضرة|موعظة|كلمة|درس|مقتطف|تلاوة|فائدة)?[^\n]{0,40}?(?:بعنـ*وان|عنوان المقتطف|عنوان)\s*:?\s*([\s\S]{2,200}?)(?:\s+(?:للشيخ|لشيخنا|بصوت|للـشـ)|\n\s*\n|$)/.exec(t);
  if (m && strip(m[2]).length > 2) return ((m[1] ? m[1] + ": " : "") + strip(m[2])).slice(0, 140);
  const q = /(?:\(\(|«)\s*([^)»]{3,160})\s*(?:\)\)|»)/.exec(t);
  const lines = t.split("\n").map(strip).filter((x) => x.length > 2 && !/^(للشيخ|لشيخنا|حفظه الله|الدرس$|بصوت)/.test(x) && !GENERIC.test(x));
  let line = lines[0] || "";
  if (q && (line.length > 120 || line.includes(q[1].slice(0, 6)))) return strip(q[1]).slice(0, 140);
  if (q && /(من|:)$/.test(line)) return (line + " " + strip(q[1])).slice(0, 140);
  if (/^\d+$|^[\d\s]+$/.test(line.replace(/[٠-٩]/g, "1"))) line = "";
  return line.replace(/\s+(للشيخ|لشيخنا|بصوت)\s.*$/, "").slice(0, 140);
}
function isAnnounce(p) { return p && (p.kind === "text" || p.kind === "photo") && (p.text || "").length < 700; }
function normKey(s) { return (s || "").replace(/[\u064B-\u065F\u0670\u0640]/g, "").replace(/[أإآ]/g, "ا").replace(/ى/g, "ي").replace(/ة/g, "ه").replace(/[^\p{L}\p{N}]+/gu, "").slice(0, 70); }

// يبني قائمة كل سلسلة من الفهرس: ما يُنقل، وبأي ترتيب، وبأي عنوان.
async function build(db) {
  const all = (await db.prepare("SELECT chan,id,kind,title,extra,text,date,dur FROM posts ORDER BY chan,id").all()).results;
  const byChan = {};
  for (const p of all) (byChan[p.chan] = byChan[p.chan] || []).push(p);
  const rows = [];
  const seen = new Set();
  const media = (k) => k === "audio" || k === "voice" || k === "video" || k === "round";
  const neighbourTitle = (list, i, used, dir) => {
    for (const d of dir || [-1, 1, -2]) {
      const n = list[i + d];
      if (n && isAnnounce(n) && !used.has(n.id)) { const t = titleOf(n.text); if (t) { used.add(n.id); return t; } }
    }
    return "";
  };
  // أين يكتب صاحب القناة عنوان المقطع: قبله أو بعده؟ يُجرَّب الاتجاهان ويؤخذ ما يسمّي مقاطع أكثر.
  const dirOf = (list, want) => {
    let best = [-1, 1, -2], most = -1;
    for (const dir of [[-1, 1, -2], [1, -1, 2]]) {
      const used = new Set(), names = new Set();
      list.forEach((p, i) => { if (want(p) && !titleOf(p.text)) { const t = neighbourTitle(list, i, used, dir); if (t) names.add(t); } });
      if (names.size > most) { most = names.size; best = dir; }
    }
    return best;
  };
  // السلاسل ذات القناة الواحدة: كل صوت فيها درس بالترتيب.
  for (const s of SERIES) {
    if (!s[3]) continue;
    const list = byChan[s[3]] || [];
    const used = new Set();
    const dir = dirOf(list, (p) => p.kind === "audio" || p.kind === "voice");
    let n = 0;
    list.forEach((p, i) => {
      const want = s[0] === 10 ? p.kind === "file" : (p.kind === "audio" || p.kind === "voice");
      if (!want) return;
      let t = titleOf(p.text);
      if (!t && s[0] !== 10) t = neighbourTitle(list, i, used, dir);
      if (s[0] === 10) { const f = cut((p.title || "").replace(/\.\w{2,5}\.?$/, "").replace(/_/g, " ")); if (f.length > 3 && !/^DOC-/.test(f)) t = f; }
      if (!t && !/^(Audio|AUD-|PTT-)/.test(p.title || "") && p.title) t = strip(p.title.replace(/\.\w{2,5}\.?$/, "").replace(/_/g, " "));
      n++;
      rows.push({ sid: s[0], ord: n, chan: p.chan, id: p.id, title: t, kind: s[0] === 10 ? "f" : "a", date: p.date, dur: p.dur, doubt: 0 });
    });
  }
  // القنوات العامة: تُصنَّف، والمكرر بين القنوات يُؤخذ مرة واحدة.
  const ord = { 7: 0, 8: 0, 9: 0, 11: 0, 12: 0 };
  for (const chan of GEN) {
    const list = byChan[chan] || [];
    const used = new Set();
    const dir = dirOf(list, (p) => media(p.kind));
    list.forEach((p, i) => {
      if (media(p.kind)) {
        let t = titleOf(p.text) || neighbourTitle(list, i, used, dir);
        const all = (p.text || "") + " " + t;
        if (/رياض\s*الصالحين/.test(all) && p.kind !== "video") return; // في سلسلته
        let sid = 7;
        if (/^(سلسلة\s+)?تلاو|تلاوة\s+(جميلة|مباركة|عطرة)|تلاوات|بصوت\s*:?\s*(الشيخ|القارئ)/.test(all)) sid = 8;
        else if (/مقتطف/.test(all) || p.kind === "video" || p.kind === "round") sid = 9;
        const key = sid + ":" + normKey(t) + ":" + (p.dur || "");
        if (t && seen.has(key)) return;
        seen.add(key);
        rows.push({ sid, ord: ++ord[sid], chan, id: p.id, title: t, kind: "a", date: p.date, dur: p.dur, doubt: t ? 0 : 1 });
      } else if (p.kind === "file" && /\.(pdf|docx?)\.?$|^DOC-|^[^.]{8,}$/i.test(p.title || "")) {
        const t = strip((p.title || "").replace(/\.\w{2,5}\.?$/, "").replace(/[_]/g, " ").replace(/\(\d\)$/, ""));
        const key = "11:" + normKey(t) + ":" + p.extra;
        if (seen.has(key)) return;
        seen.add(key);
        rows.push({ sid: 11, ord: ++ord[11], chan, id: p.id, title: t, kind: "f", date: p.date, dur: "", doubt: /^DOC-/.test(t) ? 1 : 0 });
      } else if ((p.kind === "text" || p.kind === "photo") && (p.text || "").length >= 350 && !used.has(p.id)) {
        const nxt = list[i + 1];
        if (nxt && media(nxt.kind) && (p.text || "").length < 700) return; // تعريف بمقطع بعده
        const t = titleOf(p.text);
        const key = "12:" + normKey(p.text.slice(0, 200));
        if (seen.has(key)) return;
        seen.add(key);
        rows.push({ sid: 12, ord: ++ord[12], chan, id: p.id, title: t, kind: "t", date: p.date, dur: "", doubt: 0 });
      }
    });
  }
  // الكتب في قنوات الدروس.
  for (const chan of CHANNELS.slice(0, 6)) {
    for (const p of byChan[chan] || []) {
      if (p.kind !== "file" || audioName(p.title || "")) continue;
      const t = strip((p.title || "").replace(/\.\w{2,5}\.?$/, "").replace(/_/g, " "));
      const key = "11:" + normKey(t) + ":" + p.extra;
      if (seen.has(key)) continue;
      seen.add(key);
      rows.push({ sid: 11, ord: ++ord[11], chan, id: p.id, title: t, kind: "f", date: p.date, dur: "", doubt: /^DOC-/.test(t) ? 1 : 0 });
    }
  }
  const old = Object.fromEntries((await db.prepare("SELECT chan||'/'||id k, sid, ord, title, kind, date, dur, doubt FROM items").all()).results.map((r) => [r.k, r]));
  const keep = new Set();
  const changed = [];
  for (const r of rows) {
    const k = r.chan + "/" + r.id, o = old[k];
    keep.add(k);
    if (!o || o.sid !== r.sid || o.ord !== r.ord || o.title !== r.title || o.kind !== r.kind || o.date !== r.date || o.dur !== r.dur || o.doubt !== r.doubt) changed.push(r);
  }
  for (let i = 0; i < changed.length; i += 40) {
    await db.batch(changed.slice(i, i + 40).map((r) => db.prepare(
      "INSERT INTO items (sid,ord,chan,id,title,kind,date,dur,doubt) VALUES (?,?,?,?,?,?,?,?,?) ON CONFLICT(chan,id) DO UPDATE SET sid=excluded.sid, ord=excluded.ord, title=excluded.title, kind=excluded.kind, date=excluded.date, dur=excluded.dur, doubt=excluded.doubt")
      .bind(r.sid, r.ord, r.chan, r.id, r.title, r.kind, r.date || "", r.dur || "", r.doubt)));
  }
  const gone = Object.keys(old).filter((k) => !keep.has(k));
  for (const k of gone) { const [c, i] = k.split("/"); await db.prepare("DELETE FROM items WHERE chan=? AND id=? AND msg IS NULL").bind(c, +i).run(); }
  const by = {};
  for (const r of rows) by[r.sid] = (by[r.sid] || 0) + 1;
  return { total: rows.length, changed: changed.length, gone: gone.length, by, doubt: rows.filter((r) => r.doubt).length };
}

// ---------- تيليجرام ----------
async function tg(env, method, body) {
  const r = await fetch("https://api.telegram.org/bot" + env.BOT_TOKEN + "/" + method, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(body) });
  return r.json();
}
async function meta(db, k, v) {
  if (v === undefined) { const r = await db.prepare("SELECT v FROM meta WHERE k=?").bind(k).first(); return r ? r.v : null; }
  await db.prepare("INSERT OR REPLACE INTO meta (k,v) VALUES (?,?)").bind(k, String(v)).run();
}
async function chanTitle(env, chan) {
  const had = await meta(env.DB, "title:" + chan);
  if (had) return had;
  const r = await tg(env, "getChat", { chat_id: "@" + chan });
  const t = r.ok ? r.result.title : chan;
  if (r.ok) await meta(env.DB, "title:" + chan, t);
  return t;
}
function fileOf(m) {
  const f = m.audio || m.voice || m.video || m.video_note || m.document || (m.photo ? m.photo[m.photo.length - 1] : null);
  return f ? { fid: f.file_id, size: f.file_size || 0, mime: f.mime_type || (m.photo ? "image/jpeg" : "") } : null;
}
function captionOf(it, src) {
  const s = SID[it.sid];
  const lines = [];
  if (it.title) lines.push(it.title);
  if (it.kind === "a" && s[3] && it.sid <= 6) lines.push(s[1] + " - الدرس " + it.ord);
  else lines.push(s[1]);
  if (it.dur) lines.push("المدة: " + it.dur);
  if (it.date) lines.push("التاريخ: " + it.date.slice(0, 10));
  lines.push("");
  lines.push("المصدر: " + src);
  lines.push("https://t.me/" + it.chan + "/" + it.id);
  return lines.join("\n").slice(0, 1020);
}
// ينقل منشورًا واحدًا إلى القناة المرتبة، ويحفظ رقمه فيها ومعرّف ملفه.
async function moveOne(env, it) {
  const src = await chanTitle(env, it.chan);
  const link = "https://t.me/" + it.chan + "/" + it.id;
  const kb = { inline_keyboard: [[{ text: "المنشور الأصلي في «" + src + "»", url: link }]] };
  let r;
  if (it.kind === "t") {
    const p = await env.DB.prepare("SELECT text FROM posts WHERE chan=? AND id=?").bind(it.chan, it.id).first();
    const body = (p && p.text) || "";
    const foot = "\n\nالمصدر: " + src + "\n" + link;
    if (body.length + foot.length <= 4000) r = await tg(env, "sendMessage", { chat_id: TARGET, text: body + foot, link_preview_options: { is_disabled: true } });
    else r = await tg(env, "copyMessage", { chat_id: TARGET, from_chat_id: "@" + it.chan, message_id: it.id, reply_markup: kb });
    if (!r.ok) return r;
    return { ok: true, msg: r.result.message_id, file: null };
  }
  r = await tg(env, "copyMessage", { chat_id: TARGET, from_chat_id: "@" + it.chan, message_id: it.id, caption: captionOf(it, src) });
  if (!r.ok) return r;
  const msg = r.result.message_id;
  const e = await tg(env, "editMessageReplyMarkup", { chat_id: TARGET, message_id: msg, reply_markup: kb });
  return { ok: true, msg, file: e.ok ? fileOf(e.result) : null };
}

// ---------- النقل المتواصل ----------
export class Mover {
  constructor(state, env) { this.state = state; this.env = env; }
  async fetch(req) {
    const u = new URL(req.url);
    if (u.pathname === "/start") { await this.state.storage.put("on", true); await this.state.storage.setAlarm(Date.now() + 500); return new Response("started"); }
    if (u.pathname === "/stop") { await this.state.storage.put("on", false); await this.state.storage.deleteAlarm(); return new Response("stopped"); }
    return new Response(JSON.stringify({ on: await this.state.storage.get("on"), last: await this.state.storage.get("last") }));
  }
  async alarm() {
    if (!(await this.state.storage.get("on"))) return;
    const db = this.env.DB, env = this.env;
    const until = Date.now() + 22000;
    let wait = 3500, log = "";
    try {
      // الرسائل العشر الفارغة في الأعلى، ثم رسالة فهرس الصوتيات المشكوكة.
      let res = +(await meta(db, "reserved") || 0);
      while (res < RESERVED && Date.now() < until) {
        const r = await tg(env, "sendMessage", { chat_id: TARGET, text: "ـ" });
        if (!r.ok) { wait = ((r.parameters && r.parameters.retry_after) || 5) * 1000 + 500; log = "reserve " + r.description; break; }
        res++; await meta(db, "reserved", res); await meta(db, "reserved:" + res, r.result.message_id);
        await new Promise((ok) => setTimeout(ok, 3100));
      }
      if (res >= RESERVED && !(await meta(db, "doubtIndex"))) {
        const r = await tg(env, "sendMessage", { chat_id: TARGET, text: "فهرس الصوتيات المشكوكة\n\nيُكتب هنا عند انتهاء النقل." });
        if (r.ok) await meta(db, "doubtIndex", r.result.message_id);
      }
      while (res >= RESERVED && Date.now() < until) {
        const it = await db.prepare("SELECT i.* FROM items i LEFT JOIN sorder o ON o.sid=i.sid WHERE i.msg IS NULL AND i.fail < 3 ORDER BY COALESCE(o.pos, i.sid), i.ord LIMIT 1").first();
        if (!it) { await this.finish(); await this.state.storage.put("on", false); log = "all moved"; wait = 0; break; }
        const r = await moveOne(env, it);
        if (r.ok) {
          await db.prepare("UPDATE items SET msg=?, fid=?, size=?, mime=? WHERE chan=? AND id=?")
            .bind(r.msg, r.file ? r.file.fid : null, r.file ? r.file.size : null, r.file ? r.file.mime : null, it.chan, it.id).run();
          log = "moved " + it.chan + "/" + it.id;
          await new Promise((ok) => setTimeout(ok, 3200));
        } else if (r.error_code === 429) {
          wait = ((r.parameters && r.parameters.retry_after) || 10) * 1000 + 500; log = "wait " + wait; break;
        } else {
          await db.prepare("UPDATE items SET fail=fail+1, err=? WHERE chan=? AND id=?").bind(String(r.description || "").slice(0, 200), it.chan, it.id).run();
          log = "fail " + it.chan + "/" + it.id + " " + r.description;
        }
      }
    } catch (e) { log = "error " + e; wait = 15000; }
    await this.state.storage.put("last", new Date().toISOString() + " " + log);
    if (wait && (await this.state.storage.get("on"))) await this.state.storage.setAlarm(Date.now() + wait);
  }
  // يكتب فهرس الصوتيات المشكوكة في رسالته بعد انتهاء النقل.
  async finish() {
    const db = this.env.DB;
    const id = await meta(db, "doubtIndex");
    if (!id) return;
    const rows = (await db.prepare("SELECT sid,ord,msg,chan,id FROM items WHERE doubt=1 AND msg IS NOT NULL ORDER BY sid,ord").all()).results;
    let text = "فهرس الصوتيات المشكوكة\nصوتيات لم يُعرف عنوانها من القناة الأصلية، تُراجع وتُسمّى.\n";
    for (const r of rows) {
      const line = "\n" + SID[r.sid][1] + " " + r.ord + ": https://t.me/c/" + TARGET_C + "/" + r.msg;
      if (text.length + line.length > 3900) { text += "\n…"; break; }
      text += line;
    }
    if (!rows.length) text += "\nلا يوجد.";
    await tg(this.env, "editMessageText", { chat_id: TARGET, message_id: +id, text, link_preview_options: { is_disabled: true } });
  }
}

// ---------- المنشورات الجديدة (من تيليجرام مباشرة) ----------
function kindOf(m) {
  if (m.voice) return "voice";
  if (m.video_note) return "round";
  if (m.video) return "video";
  if (m.audio) return "audio";
  if (m.document) return audioName(m.document.file_name || "") ? "audio" : "file";
  if (m.photo) return "photo";
  return "text";
}
function mmss(s) { if (!s) return ""; const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), x = s % 60; return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(x).padStart(2, "0"); }
async function onPost(env, m) {
  const chan = m.chat && m.chat.username;
  if (!chan || !CHANNELS.includes(chan)) return;
  const kind = kindOf(m);
  const f = m.audio || m.document || {};
  const date = new Date(m.date * 1000).toISOString();
  const dur = mmss((m.audio || m.voice || m.video || {}).duration || 0);
  await env.DB.prepare("INSERT OR REPLACE INTO posts (chan,id,kind,title,extra,text,date,dur,fwd) VALUES (?,?,?,?,?,?,?,?,?)")
    .bind(chan, m.message_id, kind, f.title || f.file_name || "", "", m.text || m.caption || "", date, dur, "").run();
  await build(env.DB);
  const moving = await meta(env.DB, "moving");
  if (moving) await env.MOVER.get(env.MOVER.idFromName("main")).fetch("https://m/start");
}

// ---------- ما يقرؤه التطبيق ----------
function capOf(it) {
  return (it.title || (it.kind === "t" ? "مقال" : "")) + "\n" + (it.dur ? "⏱ " + it.dur + "\n" : "") + (it.date ? "📅 " + it.date.slice(0, 10) : "");
}
function srcOf(it) { return it.sid <= 6 || it.sid === 10 ? it.sid * 100000 + it.id : it.sid * 1000000 + CHANNELS.indexOf(it.chan) * 10000 + it.id; }
async function appApi(url, req, env, ctx) {
  const db = env.DB;
  const out = (o, extra) => new Response(JSON.stringify(o), { headers: Object.assign({ "content-type": "application/json; charset=utf-8", "cache-control": "public, max-age=120" }, CORS, extra || {}) });
  const path = url.pathname.slice(4);
  if (req.method === "OPTIONS") return new Response(null, { headers: CORS });
  if (path === "/index") {
    const rows = (await db.prepare("SELECT sid, COUNT(*) n, MAX(date) newest, SUM(msg IS NOT NULL) moved FROM items GROUP BY sid").all()).results;
    const by = Object.fromEntries(rows.map((r) => [r.sid, r]));
    const v = rows.map((r) => r.sid + ":" + r.n + ":" + r.moved).join(",");
    if (url.searchParams.get("v") === v) return out({ same: true, v });
    const series = SERIES.filter((s) => by[s[0]]).map((s) => [s[0], s[1], s[2], "", by[s[0]].n, 0, Math.floor(Date.parse(by[s[0]].newest || 0) / 1000) || 0, 0, s[3] || GEN[0]]);
    return out({ v, series });
  }
  if (path === "/items") {
    const sid = +url.searchParams.get("sid");
    if (!SID[sid]) return out({ items: [] });
    const rows = (await db.prepare("SELECT * FROM items WHERE sid=? ORDER BY ord").bind(sid).all()).results;
    return out({ items: rows.map((it) => [srcOf(it), sid <= 6 ? it.ord : null, it.kind === "a" ? it.msg : null, capOf(it), it.kind, it.chan + "/" + it.id]) });
  }
  if (path === "/search") {
    const q = (url.searchParams.get("q") || "").trim().slice(0, 60);
    if (q.length < 2) return out({ items: [] });
    const rows = (await db.prepare("SELECT * FROM items WHERE title LIKE ? ORDER BY sid,ord LIMIT 80").bind("%" + q + "%").all()).results;
    return out({ items: rows.map((it) => [srcOf(it), it.sid, it.sid <= 6 ? it.ord : null, it.kind === "a" ? it.msg : null, capOf(it), it.kind, it.chan + "/" + it.id]) }, { "cache-control": "no-store" });
  }
  if (path === "/text") {
    const [chan, id] = (url.searchParams.get("p") || "").split("/");
    const p = await db.prepare("SELECT text,date FROM posts WHERE chan=? AND id=?").bind(chan || "", +id || 0).first();
    return out({ text: p ? p.text : "", date: p ? p.date : "", src: p ? await chanTitle(env, chan) : "" });
  }
  if (path === "/audio") {
    const m = +url.searchParams.get("m");
    const it = await db.prepare("SELECT fid,size,mime FROM items WHERE msg=?").bind(m).first();
    if (!it || !it.fid) return new Response("not ready", { status: 404, headers: CORS });
    const g = await tg(env, "getFile", { file_id: it.fid });
    if (!g.ok) return new Response(JSON.stringify({ error: "big", size: it.size }), { status: 413, headers: Object.assign({ "content-type": "application/json" }, CORS) });
    const h = {};
    const range = req.headers.get("range");
    if (range) h.range = range;
    const r = await fetch("https://api.telegram.org/file/bot" + env.BOT_TOKEN + "/" + g.result.file_path, { headers: h });
    const oh = new Headers(CORS);
    for (const k of ["content-length", "content-range", "accept-ranges"]) if (r.headers.get(k)) oh.set(k, r.headers.get(k));
    oh.set("content-type", (it.mime || "").startsWith("video") ? "video/mp4" : (it.mime || "audio/mpeg"));
    oh.set("accept-ranges", "bytes");
    oh.set("cache-control", "public, max-age=86400");
    return new Response(r.body, { status: r.status, headers: oh });
  }
  if (path === "/stats") {
    const a = await db.prepare("SELECT COUNT(*) n, SUM(msg IS NOT NULL) moved FROM items").first();
    const o = await db.prepare("SELECT before n FROM state WHERE chan='_opens'").first();
    return out({ lessons: a.n, moved: a.moved, series: SERIES.length, sheikhs: new Set(SERIES.map((x) => x[2])).size, opens: o ? o.n : 0 }, { "cache-control": "no-store" });
  }
  if (path === "/open") {
    await db.prepare("INSERT INTO state (chan,before,done,note) VALUES ('_opens',1,1,'') ON CONFLICT(chan) DO UPDATE SET before=before+1").run();
    return out({ ok: true }, { "cache-control": "no-store" });
  }
  const SITE = "https://www774475437-svg.github.io/alaudi/";
  const page = (title, body) => new Response('<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>' + title + '</title><style>body{font-family:-apple-system,Tahoma,sans-serif;background:#F2F2F7;color:#1c1c1e;margin:0;padding:24px;line-height:1.9}main{max-width:680px;margin:auto;background:#fff;border-radius:26px;padding:24px 26px}h1{font-size:24px;color:#7a5520}h2{font-size:18px;margin-top:22px}a{color:#9c7030}</style></head><body><main>' + body + '</main></body></html>', { headers: Object.assign({ "content-type": "text/html; charset=utf-8" }, CORS) });
  if (path === "/live") return out({ on: false, live: [], soon: [], past: [] }, { "cache-control": "no-store" });
  if (path === "/get") return Response.redirect("https://github.com/www774475437-svg/alaudi/releases/latest/download/alaudi.apk", 302);
  if (path.startsWith("/l/") || path.startsWith("/s/")) return Response.redirect(SITE, 302);
  if (path === "/ask" || path === "/upload") return new Response(JSON.stringify({ error: "هذه الخدمة تُجهَّز الآن." }), { status: 404, headers: Object.assign({ "content-type": "application/json; charset=utf-8" }, CORS) });
  if (path === "/privacy") return page("سياسة الخصوصية", "<h1>سياسة الخصوصية لتطبيق الشيخ موفق العودي</h1>" +
    "<p>الدروس مفتوحة للجميع بلا حساب، ولا يجمع التطبيق شيئًا عمّن يستمع بلا حساب غير عدد مرات الفتح والاستماع، بلا اسم ولا معرّف.</p>" +
    "<h2>الحساب</h2><p>الحساب اختياري، ويلزم للرسائل والمنتدى فقط. تسجّل بحساب أبل أو جوجل، فنحفظ اسمك الذي تكتبه وبريدك، ولا نأخذ غيرهما.</p>" +
    "<h2>الرسائل والمنتدى</h2><p>ما تكتبه إلى الإدارة يراه المشرفون ليردّوا عليك. وما تكتبه في المنتدى يظهر باسمك لمن يفتح المنتدى.</p>" +
    "<h2>حذف الحساب</h2><p>تحذف حسابك متى شئت من صفحة «المزيد» ثم «حذف الحساب»، فيُحذف اسمك ورسائلك إلى الإدارة وحسابك نفسه.</p>" +
    "<h2>ما لا نفعله</h2><p>لا نبيع بياناتك ولا نشاركها مع أحد، ولا إعلانات في التطبيق، ولا نطلب الكاميرا ولا الموقع.</p>" +
    "<h2>التواصل</h2><p>المطوّر: أبو عبد الرحمن الأثري، <a href=\"https://t.me/alhsaar4\">t.me/alhsaar4</a></p>");
  return new Response("not found", { status: 404, headers: CORS });
}

async function setup(db) {
  await db.batch([
    db.prepare("CREATE TABLE IF NOT EXISTS posts (chan TEXT, id INTEGER, kind TEXT, title TEXT, extra TEXT, text TEXT, date TEXT, dur TEXT, fwd TEXT, PRIMARY KEY (chan, id))"),
    db.prepare("CREATE TABLE IF NOT EXISTS state (chan TEXT PRIMARY KEY, before INTEGER, done INTEGER DEFAULT 0, note TEXT)"),
    db.prepare("CREATE TABLE IF NOT EXISTS items (sid INTEGER, ord INTEGER, chan TEXT, id INTEGER, title TEXT, kind TEXT, date TEXT, dur TEXT, doubt INTEGER DEFAULT 0, msg INTEGER, fid TEXT, size INTEGER, mime TEXT, fail INTEGER DEFAULT 0, err TEXT, PRIMARY KEY (chan, id))"),
    db.prepare("CREATE INDEX IF NOT EXISTS items_sid ON items (sid, ord)"),
    db.prepare("CREATE INDEX IF NOT EXISTS items_msg ON items (msg)"),
    db.prepare("CREATE TABLE IF NOT EXISTS meta (k TEXT PRIMARY KEY, v TEXT)"),
    db.prepare("CREATE TABLE IF NOT EXISTS sorder (sid INTEGER PRIMARY KEY, pos INTEGER)"),
  ]);
}
function note(db, chan, before, done, text) {
  return db.prepare("INSERT OR REPLACE INTO state (chan,before,done,note) VALUES (?,?,?,?)").bind(chan, before, done, text).run();
}
async function step(db) {
  const rows = (await db.prepare("SELECT * FROM state").all()).results;
  const st = Object.fromEntries(rows.map((r) => [r.chan, r]));
  const chan = CHANNELS.find((c) => !st[c] || !st[c].done);
  if (!chan) return "all done";
  const before = st[chan] ? st[chan].before : null;
  const url = "https://t.me/s/" + chan + (before ? "?before=" + before : "");
  const res = await fetch(url, { headers: { "user-agent": "Mozilla/5.0", "accept-language": "ar" } });
  if (!res.ok) { await note(db, chan, before, 0, "http " + res.status); return chan + " http " + res.status; }
  const posts = parsePage(await res.text(), chan);
  if (!posts.length) { await note(db, chan, before, 1, before ? "end" : "empty first page"); return chan + " end"; }
  await db.batch(posts.map((p) => db.prepare("INSERT OR REPLACE INTO posts (chan,id,kind,title,extra,text,date,dur,fwd) VALUES (?,?,?,?,?,?,?,?,?)")
    .bind(chan, p.id, p.kind, p.title, p.extra, p.text, p.date, p.dur, p.fwd)));
  const min = Math.min(...posts.map((p) => p.id));
  await note(db, chan, min, min <= 1 ? 1 : 0, "ok");
  return chan + " <" + min;
}

export default {
  async fetch(req, env, ctx) {
    const url = new URL(req.url);
    await setup(env.DB);
    const json = (o) => new Response(JSON.stringify(o, null, 1), { headers: { "content-type": "application/json; charset=utf-8", "access-control-allow-origin": "*" } });
    if (url.pathname.startsWith("/app/")) return appApi(url, req, env, ctx);
    if (url.pathname === "/tg" && req.method === "POST") {
      if (req.headers.get("x-telegram-bot-api-secret-token") !== env.ADMIN_KEY) return new Response("no", { status: 403 });
      const u = await req.json();
      const m = u.channel_post || u.edited_channel_post;
      if (m) ctx.waitUntil(onPost(env, m));
      return new Response("ok");
    }
    if (url.pathname === "/status") {
      const state = (await env.DB.prepare("SELECT * FROM state").all()).results;
      const counts = (await env.DB.prepare("SELECT chan, kind, COUNT(*) n FROM posts GROUP BY chan, kind").all()).results;
      const items = (await env.DB.prepare("SELECT sid, COUNT(*) n, SUM(msg IS NOT NULL) moved, SUM(doubt) doubt, SUM(fail>=3) failed FROM items GROUP BY sid").all()).results;
      const mover = await (await env.MOVER.get(env.MOVER.idFromName("main")).fetch("https://m/state")).json();
      return json({ items, mover, state, counts });
    }
    if (url.pathname === "/list") {
      const chan = url.searchParams.get("chan") || CHANNELS[0];
      const from = +(url.searchParams.get("from") || 0);
      const rows = (await env.DB.prepare("SELECT id,kind,title,extra,substr(text,1,160) text,substr(date,1,10) date,dur,fwd FROM posts WHERE chan=? AND id>=? ORDER BY id LIMIT 150").bind(chan, from).all()).results;
      return json(rows);
    }
    if (url.pathname === "/items") {
      const sid = +(url.searchParams.get("sid") || 1);
      return json((await env.DB.prepare("SELECT sid,ord,chan,id,title,kind,doubt,msg,size,fail,err FROM items WHERE sid=? ORDER BY ord LIMIT 600").bind(sid).all()).results);
    }
    if (url.pathname === "/run") { const log = []; for (let i = 0; i < 8; i++) { const r = await step(env.DB); log.push(r); if (r === "all done" || / http /.test(r)) break; } return json(log); }
    // ما يلي للمطوّر وحده.
    if (!env.ADMIN_KEY || url.searchParams.get("k") !== env.ADMIN_KEY) return new Response("ok");
    if (url.pathname === "/admin/build") return json(await build(env.DB));
    if (url.pathname === "/admin/check") {
      const me = await tg(env, "getMe", {});
      const out = [];
      for (const c of CHANNELS.concat([String(TARGET)])) {
        const chat = /^-/.test(c) ? +c : "@" + c;
        const g = await tg(env, "getChatMember", { chat_id: chat, user_id: me.result.id });
        out.push([c, g.ok ? g.result.status : g.description]);
      }
      return json({ bot: me.result.username, out });
    }
    if (url.pathname === "/admin/hook") {
      return json(await tg(env, "setWebhook", { url: url.origin + "/tg", secret_token: env.ADMIN_KEY, allowed_updates: ["channel_post", "edited_channel_post"], drop_pending_updates: false }));
    }
    if (url.pathname === "/admin/order") {
      const order = (url.searchParams.get("o") || "1,2,3,4,5,6,7,8,9,10,11,12").split(",").map(Number);
      await env.DB.batch(order.map((sid, i) => env.DB.prepare("INSERT OR REPLACE INTO sorder (sid,pos) VALUES (?,?)").bind(sid, i)));
      return json({ order });
    }
    if (url.pathname === "/admin/move") { await meta(env.DB, "moving", 1); return new Response(await (await env.MOVER.get(env.MOVER.idFromName("main")).fetch("https://m/start")).text()); }
    if (url.pathname === "/admin/pause") { await meta(env.DB, "moving", ""); return new Response(await (await env.MOVER.get(env.MOVER.idFromName("main")).fetch("https://m/stop")).text()); }
    if (url.pathname === "/admin/test") {
      const it = await env.DB.prepare("SELECT * FROM items WHERE chan=? AND id=?").bind(url.searchParams.get("chan"), +url.searchParams.get("id")).first();
      return json({ it, caption: it ? captionOf(it, await chanTitle(env, it.chan)) : "" });
    }
    return new Response("ok");
  },
};
