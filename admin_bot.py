import os, threading
from http.server import BaseHTTPRequestHandler, HTTPServer

class PingHandler(BaseHTTPRequestHandler):
    def do_HEAD(self):
        self.send_response(200)
        self.end_headers()
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"Sabri Bot Alive 24/7")
    def log_message(self, format, *args):
        pass

def start_keep_alive():
    port = int(os.environ.get("PORT", 10000))
    server = HTTPServer(("0.0.0.0", port), PingHandler)
    server.serve_forever()

threading.Thread(target=start_keep_alive, daemon=True).start()

import telebot
from telebot import types
import urllib.request
import urllib.parse
import json

TOKEN = os.getenv("TOKEN") or os.getenv("BOT_TOKEN") or ""
ADMIN_ID = int(os.getenv("ADMIN_TELEGRAM_ID") or os.getenv("ADMIN_ID") or "6273428309")
SB_URL = "".join(str("https://wrvgzszymptkksbwtlpc.supabase.co").splitlines()).strip()
SB_KEY = "".join(str(os.getenv("SB_KEY") or os.getenv("SUPABASE_KEY") or "").splitlines()).strip()

bot = telebot.TeleBot(TOKEN)
temp_data = {}

APP_UNIS = ["جامعة إب", "جامعة صنعاء", "جامعة تعز", "جامعة العلوم والتكنولوجيا", "جامعة الجزيرة"]
APP_SPECS = [
    "الطب البشري وطب الأسنان",
    "الذكاء الاصطناعي والأمن السيبراني",
    "الأمن السيبراني والشبكات",
    "الهندسة وتقنية المعلومات",
    "تقنية المعلومات وعلوم الحاسوب",
    "هندسة البرمجيات ونظم المعلومات"
]


def _clean_hdr_val(val):
    return "".join(str(val or "").splitlines()).strip()


def _clean_str(v):
    return "".join(str(v or "").splitlines()).strip()

def _clean_headers(h):
    if not isinstance(h, dict):
        return h
    return {str(k): _clean_str(v) for k, v in h.items()}


def _sb_ok(status):
    try:
        return 200 <= int(status) < 300
    except Exception:
        return False

def sb_req(path, method="GET", data=None):
    url = f"{_clean_str(SB_URL).rstrip("/")}/rest/v1/{str(path).lstrip("/")}"
    headers = {
        "apikey": _clean_str(SB_KEY),
        "Authorization": f"Bearer {_clean_str(SB_KEY)}",
        "Content-Type": "application/json",
        "Prefer": "return=representation"
    }
    body = json.dumps(data).encode("utf-8") if data is not None else None
    req = urllib.request.Request(url, data=body, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=12) as resp:
            txt = resp.read().decode("utf-8")
            return resp.status, (json.loads(txt) if txt else [])
    except urllib.error.HTTPError as e:
        err_body = e.read().decode("utf-8", errors="ignore")
        return e.code, f"{e} -> {err_body}"
    except urllib.error.HTTPError as e:
        err_body = e.read().decode("utf-8", errors="ignore")
        return e.code, f"{e} -> {err_body}"
    except Exception as e:
        return 500, str(e)

def main_menu():
    m = types.InlineKeyboardMarkup(row_width=2)
    m.add(
        types.InlineKeyboardButton("📚 إضافة ملزمة / كتاب", callback_data="add_book"),
        types.InlineKeyboardButton("❓ إضافة سؤال اختبار", callback_data="add_q"),
        types.InlineKeyboardButton("🗂️ عرض وحذف المحتوى", callback_data="list_content"),
        types.InlineKeyboardButton("📊 إحصائيات الطلاب", callback_data="stats"),
        types.InlineKeyboardButton("👑 منح / سحب VIP", callback_data="vip"),
        types.InlineKeyboardButton("🪙 إهداء عملات لولي / XP", callback_data="gift_coins"),
        types.InlineKeyboardButton("📩 رسائل الدعم والرد", callback_data="support_list"),
        types.InlineKeyboardButton("🔔 إرسال إشعار لطالب", callback_data="send_notif"),
        types.InlineKeyboardButton("🔥 إطلاق منافسة نارية", callback_data="comp"),
        types.InlineKeyboardButton("🛑 إيقاف المنافسة", callback_data="stop_comp"),
        types.InlineKeyboardButton("📌 تثبيت موضوع نقاش", callback_data="topic"),
        types.InlineKeyboardButton("💬 تشغيل/إيقاف الدردشة", callback_data="toggle_chat"),
        types.InlineKeyboardButton("📢 تغيير الإعلان العاجل", callback_data="ann"),
        types.InlineKeyboardButton("🔒 قفل/فتح التطبيق", callback_data="toggle_lock"),
        types.InlineKeyboardButton("🚫 حظر/فك حظر طالب", callback_data="ban"),
        types.InlineKeyboardButton("🧹 مسح رسالة من الدردشة", callback_data="del_chat")
    )
    return m

def uni_keyboard(prefix):
    m = types.InlineKeyboardMarkup(row_width=1)
    for i, u in enumerate(APP_UNIS):
        m.add(types.InlineKeyboardButton(f"🏛️ {u}", callback_data=f"{prefix}|{i}"))
    m.add(types.InlineKeyboardButton("🌍 نشر في جميع الجامعات", callback_data=f"{prefix}|ALL"))
    return m

def spec_keyboard(prefix):
    m = types.InlineKeyboardMarkup(row_width=1)
    for i, s in enumerate(APP_SPECS):
        m.add(types.InlineKeyboardButton(f"🎯 {s}", callback_data=f"{prefix}|{i}"))
    m.add(types.InlineKeyboardButton("🌍 نشر في جميع التخصصات", callback_data=f"{prefix}|ALL"))
    return m

@bot.message_handler(commands=["start", "admin"])
def start_cmd(msg):
    if msg.chat.id != ADMIN_ID:
        return
    bot.send_message(ADMIN_ID, "👑 **لوحة تحكم منصة صبري (sabri v2.0) الشاملة**\nتحكم في كل ميزة بالتطبيق من هنا:", parse_mode="Markdown", reply_markup=main_menu())

@bot.message_handler(commands=["reply"])
def reply_student(msg):
    if msg.chat.id != ADMIN_ID:
        return
    parts = msg.text.split(" ", 2)
    if len(parts) < 3:
        bot.send_message(ADMIN_ID, "الصيغة: `/reply اليوزر نص_الرد`", parse_mode="Markdown")
        return
    u, txt = parts[1].strip().lstrip("@").lower(), parts[2].strip()
    sb_req("support_chat", "POST", {"username": u, "full_name": "المطور صبري", "sender_role": "admin", "message": txt})
    sb_req("user_notifications", "POST", {"target_username": u, "sender_name": "المطور صبري", "title": "💬 رد جديد من المطور صبري!", "body": txt})
    bot.send_message(ADMIN_ID, f"✅ تم إرسال ردك وحفظه في محادثة الطالب `{u}`!", parse_mode="Markdown")

@bot.callback_query_handler(func=lambda c: c.message.chat.id == ADMIN_ID)
def cb(c):
    try:
        bot.answer_callback_query(c.id)
    except Exception:
        pass
    d = c.data
    try:
        if d == "add_book":
            bot.send_message(ADMIN_ID, "🏛️ اختر **الجامعة** للملزمة:", parse_mode="Markdown", reply_markup=uni_keyboard("b_uni"))

        elif d.startswith("b_uni|"):
            val = d.split("|", 1)[1]
            temp_data["book_unis"] = APP_UNIS if val == "ALL" else [APP_UNIS[int(val)]]
            bot.send_message(ADMIN_ID, "🎯 اختر **التخصص**:", parse_mode="Markdown", reply_markup=spec_keyboard("b_spec"))

        elif d.startswith("b_spec|"):
            val = d.split("|", 1)[1]
            temp_data["book_specs"] = APP_SPECS if val == "ALL" else [APP_SPECS[int(val)]]
            m = bot.send_message(ADMIN_ID, "✍️ أرسل الآن **عنوان الملزمة**:", parse_mode="Markdown")
            bot.register_next_step_handler(m, book_title_step)

        elif d == "add_q":
            bot.send_message(ADMIN_ID, "🏛️ اختر **الجامعة** للسؤال:", parse_mode="Markdown", reply_markup=uni_keyboard("q_uni"))

        elif d.startswith("q_uni|"):
            val = d.split("|", 1)[1]
            temp_data["q_unis"] = APP_UNIS if val == "ALL" else [APP_UNIS[int(val)]]
            bot.send_message(ADMIN_ID, "🎯 اختر **التخصص**:", parse_mode="Markdown", reply_markup=spec_keyboard("q_spec"))

        elif d.startswith("q_spec|"):
            val = d.split("|", 1)[1]
            temp_data["q_specs"] = APP_SPECS if val == "ALL" else [APP_SPECS[int(val)]]
            m = bot.send_message(ADMIN_ID, "❓ أرسل السؤال والخيارات وضع `*` قبل الإجابة الصحيحة:\n`السؤال | خيار1 | *الإجابة_الصحيحة | خيار3`", parse_mode="Markdown")
            bot.register_next_step_handler(m, save_question_step)

        elif d == "list_content":
            _, bks = sb_req("books?select=*&order=id.desc&limit=10")
            _, qs = sb_req("questions?select=*&order=id.desc&limit=10")
            lines = ["📚 **آخر الملازم (لحذف ملزمة أرسل `/delbook رقمها`):**"]
            if isinstance(bks, list) and bks:
                for b in bks:
                    lines.append(f"• ID `{b.get('id')}`: [{b.get('university')} / {b.get('specialty')}] **{b.get('title')}**")
            lines.append("\n❓ **آخر الأسئلة (لحذف سؤال أرسل `/delq رقمه`):**")
            if isinstance(qs, list) and qs:
                for q in qs:
                    lines.append(f"• ID `{q.get('id')}`: [{q.get('specialty')}] {q.get('question_text')[:35]}...")
            bot.send_message(ADMIN_ID, "\n".join(lines), parse_mode="Markdown")

        elif d == "stats":
            st, res = sb_req("students?select=*&order=points.desc")
            if st == 200 and isinstance(res, list):
                lines = [f"👥 **إجمالي الطلاب المسجلين:** {len(res)}\n"]
                for s in res[:30]:
                    v = "👑" if s.get("is_vip") else ""
                    b = "🚫" if s.get("is_banned") else ""
                    lines.append(f"• {s.get('full_name')} (`{s.get('username')}`) {v}{b}\n  ⭐ {s.get('points',0)} XP | 🪙 {s.get('loli_coins',0)} عملة | 👥 {s.get('followers_count',0)} متابع")
                bot.send_message(ADMIN_ID, "\n".join(lines), parse_mode="Markdown")

        elif d == "vip":
            m = bot.send_message(ADMIN_ID, "👑 أرسل **يوزر الطالب** (بدون @) لمنح أو سحب VIP:", parse_mode="Markdown")
            bot.register_next_step_handler(m, do_vip)

        elif d == "gift_coins":
            m = bot.send_message(ADMIN_ID, "🪙 أرسل اليوزر وعدد العملات والنقاط بهذا الشكل:\n`اليوزر | عملات_لولي | نقاط_XP`\nمثال:\n`haroon | 200 | 500`", parse_mode="Markdown")
            bot.register_next_step_handler(m, do_gift)

        elif d == "support_list":
            _, msgs = sb_req("support_chat?sender_role=eq.student&order=id.desc&limit=10")
            if isinstance(msgs, list) and msgs:
                lines = ["📩 **آخر رسائل الطلاب للدعم الفني:**\n"]
                for x in msgs:
                    lines.append(f"• **{x.get('full_name')}** (`{x.get('username')}`):\n  💬 {x.get('message')}\n  للرد: `/reply {x.get('username')} ردك`")
                bot.send_message(ADMIN_ID, "\n".join(lines), parse_mode="Markdown")
            else:
                bot.send_message(ADMIN_ID, "📭 لا توجد رسائل دعم جديدة.")

        elif d == "send_notif":
            m = bot.send_message(ADMIN_ID, "🔔 أرسل اليوزر وعنوان الإشعار ونصه مفصولين بـ `|`:\n`اليوزر | العنوان | النص`", parse_mode="Markdown")
            bot.register_next_step_handler(m, do_notif)

        elif d == "comp":
            m = bot.send_message(ADMIN_ID, "🔥 أرسل عنوان المنافسة والتخصص مفصولين بـ `|`:\n`تحدي الأمن السيبراني | الذكاء الاصطناعي والأمن السيبراني`", parse_mode="Markdown")
            bot.register_next_step_handler(m, do_comp)

        elif d == "stop_comp":
            sb_req("app_config?id=eq.1", "PATCH", {"comp_title": "", "comp_specialty": ""})
            bot.send_message(ADMIN_ID, "✅ تم إيقاف المنافسة النارية.")

        elif d == "topic":
            m = bot.send_message(ADMIN_ID, "📌 أرسل سؤال المناقشة لتثبيته أعلى الدردشة:")
            bot.register_next_step_handler(m, do_topic)

        elif d == "toggle_chat":
            _, cfg = sb_req("app_config?id=eq.1")
            cur = cfg[0].get("chat_enabled", True) if cfg else True
            sb_req("app_config?id=eq.1", "PATCH", {"chat_enabled": not cur})
            bot.send_message(ADMIN_ID, f"✅ الدردشة الآن: {'مفتوحة 💬' if not cur else 'مغلقة 🤐'}")

        elif d == "ann":
            m = bot.send_message(ADMIN_ID, "📢 أرسل نص الإعلان العاجل الجديد:")
            bot.register_next_step_handler(m, do_ann)

        elif d == "toggle_lock":
            st, cfg = sb_req("app_config?id=eq.1")
            if not _sb_ok(st):
                bot.send_message(ADMIN_ID, f"⚠️ تعذر قراءة app_config ({st}): {cfg}")
            else:
                has_row = isinstance(cfg, list) and len(cfg) > 0
                cur = bool(cfg[0].get("is_locked", False)) if has_row else False
                new_val = not cur
                if has_row:
                    pst, pres = sb_req("app_config?id=eq.1", "PATCH", {"is_locked": new_val})
                else:
                    pst, pres = sb_req("app_config", "POST", {"id": 1, "is_locked": new_val})
                if _sb_ok(pst):
                    bot.send_message(ADMIN_ID, f"✅ التطبيق الآن: {'مقفل للصيانة 🔒' if new_val else 'مفتوح للطلاب 🔓'}")
                else:
                    bot.send_message(ADMIN_ID, f"⚠️ فشل تحديث القفل ({pst}): {pres}")

        elif d == "ban":
            m = bot.send_message(ADMIN_ID, "🚫 أرسل **يوزر الطالب** لتبديل حالة الحظر:", parse_mode="Markdown")
            bot.register_next_step_handler(m, do_ban)

        elif d == "del_chat":
            _, msgs = sb_req("discussions?order=id.desc&limit=10")
            lines = ["🧹 **آخر 10 رسائل في الدردشة (لحذف رسالة أرسل `/delmsg رقمها`):**"]
            if isinstance(msgs, list):
                for x in msgs:
                    lines.append(f"• ID `{x.get('id')}` ({x.get('full_name')}): {x.get('message')[:35]}")
            bot.send_message(ADMIN_ID, "\n".join(lines), parse_mode="Markdown")

    except Exception as e:
        print(f"[CB ERROR] {d}: {e}", flush=True)
        try:
            bot.send_message(ADMIN_ID, f"⚠️ خطأ في تنفيذ الزر ({d}): {e}")
        except Exception:
            pass

@bot.message_handler(commands=["delbook", "delq", "delmsg"])
def del_items(msg):
    if msg.chat.id != ADMIN_ID:
        return
    parts = msg.text.split()
    if len(parts) < 2 or not parts[1].isdigit():
        return
    item_id = parts[1]
    tbl = "books" if msg.text.startswith("/delbook") else ("questions" if msg.text.startswith("/delq") else "discussions")
    dst, dres = sb_req(f"{tbl}?id=eq.{item_id}", "DELETE")
    if _sb_ok(dst):
        bot.send_message(ADMIN_ID, f"🗑️ تم حذف العنصر رقم `{item_id}` من `{tbl}` بنجاح!", parse_mode="Markdown")
    else:
        bot.send_message(ADMIN_ID, f"⚠️ فشل حذف العنصر رقم `{item_id}` من `{tbl}` ({dst}): {dres}")

def book_title_step(msg):
    temp_data["book_title"] = msg.text.strip()
    m = bot.send_message(ADMIN_ID, "📎 أرسل الآن **ملف PDF** مباشرة من جهازك أو **رابط التحميل المباشر**:", parse_mode="Markdown")
    bot.register_next_step_handler(m, book_file_step)

def book_file_step(msg):
    file_url = ""
    file_size = "PDF"
    if msg.document:
        f_info = bot.get_file(msg.document.file_id)
        file_url = f"https://api.telegram.org/file/bot{TOKEN}/{f_info.file_path}"
        sz_mb = round((msg.document.file_size or 0) / (1024 * 1024), 1)
        file_size = f"{sz_mb} MB" if sz_mb > 0 else "1 MB"
    elif msg.text:
        file_url = msg.text.strip()
    else:
        bot.send_message(ADMIN_ID, "❌ يرجى إرسال ملف PDF أو رابط مباشر.")
        return

    rows = []
    for u in temp_data.get("book_unis", ["جامعة إب"]):
        for s in temp_data.get("book_specs", ["الذكاء الاصطناعي والأمن السيبراني"]):
            rows.append({
                "university": u,
                "specialty": s,
                "title": temp_data.get("book_title", "ملزمة دراسية"),
                "file_url": file_url,
                "file_size": file_size
            })
    st, res = sb_req("books", "POST", rows)
    if st in (200, 201):
        bot.send_message(ADMIN_ID, f"✅ **تم نشر الملزمة في ({len(rows)}) قسم داخل التطبيق!**", parse_mode="Markdown")
    else:
        bot.send_message(ADMIN_ID, f"⚠️ خطأ: {res}")

def save_question_step(msg):
    parts = [p.strip() for p in msg.text.split("|")]
    if len(parts) < 3:
        bot.send_message(ADMIN_ID, "❌ صيغة غير مكتملة.")
        return
    q_txt = parts[0]
    opts, correct_idx = [], 0
    for i, opt in enumerate(parts[1:]):
        if opt.startswith("*"):
            correct_idx = i
            opts.append(opt.lstrip("*").strip())
        else:
            opts.append(opt)
    rows = []
    for s in temp_data.get("q_specs", ["الذكاء الاصطناعي والأمن السيبراني"]):
        rows.append({"specialty": s, "q_type": "mcq", "question_text": q_txt, "options": opts, "correct_index": correct_idx})
    st, res = sb_req("questions", "POST", rows)
    if st in (200, 201):
        bot.send_message(ADMIN_ID, f"✅ **تم نشر السؤال في ({len(rows)}) قسم!**", parse_mode="Markdown")
    else:
        bot.send_message(ADMIN_ID, f"⚠️ خطأ: {res}")

def do_vip(msg):
    u = msg.text.strip().lstrip("@").lower()
    st, res = sb_req(f"students?username=eq.{urllib.parse.quote(u)}")
    if st == 200 and res:
        new_v = not res[0].get("is_vip", False)
        sb_req(f"students?username=eq.{urllib.parse.quote(u)}", "PATCH", {"is_vip": new_v})
        if new_v:
            sb_req("user_notifications", "POST", {"target_username": u, "sender_name": "الإدارة", "title": "👑 مبروك تفعيل VIP!", "body": "تم منحك عضوية VIP الذهبية بجميع امتيازاتها!"})
        bot.send_message(ADMIN_ID, f"✅ تم {'منح 👑 VIP' if new_v else 'سحب VIP'} للطالب `{u}`", parse_mode="Markdown")
    else:
        bot.send_message(ADMIN_ID, f"❌ اليوزر `{u}` غير موجود!", parse_mode="Markdown")

def do_gift(msg):
    parts = [p.strip() for p in msg.text.split("|")]
    if len(parts) < 3:
        bot.send_message(ADMIN_ID, "❌ الصيغة: `اليوزر | العملات | النقاط`")
        return
    u = parts[0].lstrip("@").lower()
    coins, pts = int(parts[1]), int(parts[2])
    st, res = sb_req(f"students?username=eq.{urllib.parse.quote(u)}")
    if st == 200 and res:
        new_c = (res[0].get("loli_coins") or 0) + coins
        new_p = (res[0].get("points") or 0) + pts
        sb_req(f"students?username=eq.{urllib.parse.quote(u)}", "PATCH", {"loli_coins": new_c, "points": new_p})
        sb_req("user_notifications", "POST", {"target_username": u, "sender_name": "المطور صبري", "title": "🎁 مكافأة خاصة لك!", "body": f"حصلت على +{coins} عملة لولي و +{pts} نقطة XP!"})
        bot.send_message(ADMIN_ID, f"✅ تم إرسال المكافأة للطالب `{u}` بنجاح!", parse_mode="Markdown")
    else:
        bot.send_message(ADMIN_ID, "❌ اليوزر غير موجود!")

def do_notif(msg):
    parts = [p.strip() for p in msg.text.split("|")]
    if len(parts) < 3:
        return
    u = parts[0].lstrip("@").lower()
    sb_req("user_notifications", "POST", {"target_username": u, "sender_name": "المطور صبري", "title": parts[1], "body": parts[2]})
    bot.send_message(ADMIN_ID, f"🔔 تم إرسال الإشعار إلى `{u}`!", parse_mode="Markdown")

def do_ban(msg):
    u = msg.text.strip().lstrip("@").lower()
    st, res = sb_req(f"students?username=eq.{urllib.parse.quote(u)}")
    if st == 200 and res:
        new_b = not res[0].get("is_banned", False)
        sb_req(f"students?username=eq.{urllib.parse.quote(u)}", "PATCH", {"is_banned": new_b})
        bot.send_message(ADMIN_ID, f"✅ تم {'حظر 🚫' if new_b else 'فك حظر 🔓'} الطالب `{u}`", parse_mode="Markdown")
    else:
        bot.send_message(ADMIN_ID, f"❌ اليوزر `{u}` غير موجود!", parse_mode="Markdown")

def do_comp(msg):
    parts = [p.strip() for p in msg.text.split("|")]
    pst, pres = sb_req("app_config?id=eq.1", "PATCH", {"comp_title": parts[0], "comp_specialty": parts[1] if len(parts) > 1 else APP_SPECS[0]})
    if _sb_ok(pst):
        bot.send_message(ADMIN_ID, f"🔥 تم إطلاق المنافسة النارية: **{parts[0]}**", parse_mode="Markdown")
    else:
        bot.send_message(ADMIN_ID, f"⚠️ فشل إطلاق المنافسة ({pst}): {pres}")

def do_topic(msg):
    pst, pres = sb_req("discussions", "POST", {"username": "admin", "full_name": "المطور صبري", "is_vip": True, "message": msg.text.strip(), "is_admin_topic": True})
    if _sb_ok(pst):
        bot.send_message(ADMIN_ID, "📌 تم تثبيت سؤال المناقشة في التطبيق!")
    else:
        bot.send_message(ADMIN_ID, f"⚠️ فشل تثبيت سؤال المناقشة ({pst}): {pres}")

def do_ann(msg):
    pst, pres = sb_req("app_config?id=eq.1", "PATCH", {"announcement": msg.text.strip()})
    if _sb_ok(pst):
        bot.send_message(ADMIN_ID, "📢 تم تحديث الإعلان العاجل في التطبيق!")
    else:
        bot.send_message(ADMIN_ID, f"⚠️ فشل تحديث الإعلان العاجل ({pst}): {pres}")

print("✅ بوت صبري v2.0 الشامل يعمل ومتصل بجميع ميزات التطبيق...")
import threading, time

def watch_support_messages():
    last_id = 0
    _, init_msgs = sb_req("support_chat?sender_role=eq.student&order=id.desc&limit=1")
    if isinstance(init_msgs, list) and init_msgs:
        last_id = init_msgs[0].get("id", 0)
    while True:
        try:
            time.sleep(15)
            _, new_msgs = sb_req(f"support_chat?sender_role=eq.student&id=gt.{last_id}&order=id.asc")
            if isinstance(new_msgs, list) and new_msgs:
                for m in new_msgs:
                    last_id = max(last_id, m.get("id", 0))
                    txt = (
                        f"📩 **رسالة دعم جديدة من التطبيق!**\n"
                        f"👤 الطالب: **{m.get('full_name')}** (`{m.get('username')}`)\n"
                        f"💬 الرسالة: {m.get('message')}\n\n"
                        f"للرد المباشر انسخ وأرسل:\n`/reply {m.get('username')} ردك هنا`"
                    )
                    bot.send_message(ADMIN_ID, txt, parse_mode="Markdown")
        except Exception:
            pass

threading.Thread(target=watch_support_messages, daemon=True).start()

bot.infinity_polling(skip_pending=True)




@bot.message_handler(commands=["bulkdel"])
def bulk_delete_cmd(msg):
    if msg.chat.id != ADMIN_ID:
        return
    parts = (msg.text or "").split(None, 1)
    if len(parts) < 2 or not parts[1].strip():
        bot.send_message(ADMIN_ID, "الصيغة: `/bulkdel 70-75` أو `/bulkdel 71,73,75`", parse_mode="Markdown")
        return
    spec = parts[1].strip()
    ids = set()
    for token in re.split(r"[\s,]+", spec):
        if not token:
            continue
        rng = re.fullmatch(r"(\d+)\s*-\s*(\d+)", token)
        if rng:
            a, b = int(rng.group(1)), int(rng.group(2))
            if a > b:
                a, b = b, a
            if b - a > 500:
                bot.send_message(ADMIN_ID, "⚠️ الحد الأقصى للنطاق 500 رسالة في المرة الواحدة.")
                return
            ids.update(range(a, b + 1))
        elif token.isdigit():
            ids.add(int(token))
    if not ids:
        bot.send_message(ADMIN_ID, "❌ لم يتم التعرف على أرقام صحيحة. مثال: `/bulkdel 70-75`", parse_mode="Markdown")
        return
    sorted_ids = sorted(ids)
    in_expr = ",".join(str(x) for x in sorted_ids)
    dst, dres = sb_req(f"discussions?id=in.({urllib.parse.quote(in_expr)})", "DELETE")
    if _sb_ok(dst):
        bot.send_message(ADMIN_ID, f"🗑️ تم حذف *({len(sorted_ids)})* رسالة من `discussions` بنجاح!", parse_mode="Markdown")
    else:
        bot.send_message(ADMIN_ID, f"⚠️ فشل الحذف الجماعي ({dst}): {dres}")
