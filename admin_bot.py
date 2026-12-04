import telebot
from telebot import types
import urllib.request
import urllib.parse
import json
import re

TOKEN = "9087180157:AAFBggn550_MbTxCdo5BR_O0LxtgkNxjUZk"
ADMIN_ID = 6273428309
SB_URL = "https://wrvgzszymptkksbwtlpc.supabase.co"
SB_KEY = "sb_publishable_z4DhJWiX1Jhk3QhEWPFAmw_5BnVtvfF"

bot = telebot.TeleBot(TOKEN)
temp_data = {}

# استخراج الجامعات والتخصصات الحقيقية من كود التطبيق مباشرة لضمان التطابق 100%
def load_app_entities():
    try:
        txt = open("lib/data/universities_data.dart", encoding="utf-8").read()
        unis = []
        for m in re.finditer(r"UniversityItem\(\s*name:\s*['\"]([^'\"]+)['\"]", txt):
            if m.group(1) not in unis:
                unis.append(m.group(1))
        specs = []
        for m in re.finditer(r"MajorItem\(\s*name:\s*['\"]([^'\"]+)['\"]", txt):
            if m.group(1) not in specs:
                specs.append(m.group(1))
        return (unis or ["جامعة إب", "جامعة صنعاء", "جامعة تعز", "جامعة العلوم والتكنولوجيا", "جامعة الجزيرة"],
                specs or ["الطب البشري وطب الأسنان", "الأمن السيبراني والشبكات", "الذكاء الاصطناعي والأمن السيبراني", "الهندسة وتقنية المعلومات", "تقنية المعلومات وعلوم الحاسوب", "هندسة البرمجيات ونظم المعلومات"])
    except Exception:
        return (["جامعة إب", "جامعة صنعاء", "جامعة تعز", "جامعة العلوم والتكنولوجيا", "جامعة الجزيرة"],
                ["الطب البشري وطب الأسنان", "الأمن السيبراني والشبكات", "الذكاء الاصطناعي والأمن السيبراني", "الهندسة وتقنية المعلومات", "تقنية المعلومات وعلوم الحاسوب", "هندسة البرمجيات ونظم المعلومات"])

APP_UNIS, APP_SPECS = load_app_entities()

def sb_req(path, method="GET", data=None):
    url = f"{SB_URL}/rest/v1/{path}"
    headers = {
        "apikey": SB_KEY,
        "Authorization": f"Bearer {SB_KEY}",
        "Content-Type": "application/json",
        "Prefer": "return=representation"
    }
    body = json.dumps(data).encode("utf-8") if data is not None else None
    req = urllib.request.Request(url, data=body, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=12) as resp:
            txt = resp.read().decode("utf-8")
            return resp.status, (json.loads(txt) if txt else [])
    except Exception as e:
        return 500, str(e)

def main_menu():
    m = types.InlineKeyboardMarkup(row_width=2)
    m.add(
        types.InlineKeyboardButton("📚 إضافة ملزمة / كتاب", callback_data="add_book"),
        types.InlineKeyboardButton("❓ إضافة سؤال اختبار", callback_data="add_q"),
        types.InlineKeyboardButton("🗂️ عرض الملازم والأسئلة", callback_data="list_content"),
        types.InlineKeyboardButton("📊 إحصائيات الطلاب", callback_data="stats"),
        types.InlineKeyboardButton("👑 منح / سحب VIP", callback_data="vip"),
        types.InlineKeyboardButton("🔥 إطلاق منافسة نارية", callback_data="comp"),
        types.InlineKeyboardButton("🛑 إيقاف المنافسة", callback_data="stop_comp"),
        types.InlineKeyboardButton("📌 تثبيت موضوع نقاش", callback_data="topic"),
        types.InlineKeyboardButton("💬 تشغيل/إيقاف الدردشة", callback_data="toggle_chat"),
        types.InlineKeyboardButton("📢 تغيير الإعلان العاجل", callback_data="ann"),
        types.InlineKeyboardButton("🔒 قفل/فتح التطبيق", callback_data="toggle_lock"),
        types.InlineKeyboardButton("🚫 حظر/فك حظر طالب", callback_data="ban")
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
    bot.send_message(ADMIN_ID, "👑 **لوحة تحكم منصة صبري (sabri) المربوطة بالتخصصات الدقيقة**\nاختر الإجراء المطلوب:", parse_mode="Markdown", reply_markup=main_menu())

@bot.callback_query_handler(func=lambda c: c.message.chat.id == ADMIN_ID)
def cb(c):
    d = c.data

    if d == "add_book":
        bot.send_message(ADMIN_ID, "🏛️ اختر **الجامعة** للملزمة:", parse_mode="Markdown", reply_markup=uni_keyboard("b_uni"))

    elif d.startswith("b_uni|"):
        val = d.split("|", 1)[1]
        temp_data["book_unis"] = APP_UNIS if val == "ALL" else [APP_UNIS[int(val)]]
        label = "جميع الجامعات" if val == "ALL" else temp_data["book_unis"][0]
        bot.send_message(ADMIN_ID, f"✅ الجامعة: **{label}**\n🎯 الآن اختر **التخصص**:", parse_mode="Markdown", reply_markup=spec_keyboard("b_spec"))

    elif d.startswith("b_spec|"):
        val = d.split("|", 1)[1]
        temp_data["book_specs"] = APP_SPECS if val == "ALL" else [APP_SPECS[int(val)]]
        label = "جميع التخصصات" if val == "ALL" else temp_data["book_specs"][0]
        m = bot.send_message(ADMIN_ID, f"✅ التخصص: **{label}**\n✍️ أرسل الآن **عنوان الملزمة**:", parse_mode="Markdown")
        bot.register_next_step_handler(m, book_title_step)

    elif d == "add_q":
        bot.send_message(ADMIN_ID, "🏛️ اختر **الجامعة** للسؤال:", parse_mode="Markdown", reply_markup=uni_keyboard("q_uni"))

    elif d.startswith("q_uni|"):
        val = d.split("|", 1)[1]
        temp_data["q_unis"] = APP_UNIS if val == "ALL" else [APP_UNIS[int(val)]]
        label = "جميع الجامعات" if val == "ALL" else temp_data["q_unis"][0]
        bot.send_message(ADMIN_ID, f"✅ الجامعة: **{label}**\n🎯 الآن اختر **التخصص**:", parse_mode="Markdown", reply_markup=spec_keyboard("q_spec"))

    elif d.startswith("q_spec|"):
        val = d.split("|", 1)[1]
        temp_data["q_specs"] = APP_SPECS if val == "ALL" else [APP_SPECS[int(val)]]
        label = "جميع التخصصات" if val == "ALL" else temp_data["q_specs"][0]
        m = bot.send_message(
            ADMIN_ID,
            f"✅ التخصص: **{label}**\n\n"
            "❓ أرسل السؤال والخيارات وضع علامة `*` قبل الإجابة الصحيحة:\n"
            "`ما هو البروتوكول الآمن؟ | HTTP | *HTTPS | FTP | DNS`",
            parse_mode="Markdown"
        )
        bot.register_next_step_handler(m, save_question_step)

    elif d == "list_content":
        _, bks = sb_req("books?select=*&order=id.desc&limit=10")
        _, qs = sb_req("questions?select=*&order=id.desc&limit=10")
        lines = ["📚 **آخر الملازم المنشورة:**"]
        if isinstance(bks, list) and bks:
            for b in bks:
                lines.append(f"• `{b.get('university')}` / `{b.get('specialty')}`:\n  **{b.get('title')}**")
        else:
            lines.append("• لا توجد ملازم بعد.")
        lines.append("\n❓ **آخر الأسئلة المنشورة:**")
        if isinstance(qs, list) and qs:
            for q in qs:
                lines.append(f"• `{q.get('university')}` / `{q.get('specialty')}`: {q.get('question_text')[:35]}...")
        else:
            lines.append("• لا توجد أسئلة بعد.")
        bot.send_message(ADMIN_ID, "\n".join(lines), parse_mode="Markdown")

    elif d == "stats":
        st, res = sb_req("students?select=*")
        if st == 200 and isinstance(res, list):
            lines = [f"👥 **إجمالي الطلاب المسجلين:** {len(res)}\n"]
            for s in res[:30]:
                v = "👑" if s.get("is_vip") else ""
                b = "🚫" if s.get("is_banned") else ""
                lines.append(f"• {s.get('full_name')} (`{s.get('username')}`) {v}{b} - {s.get('points',0)} نقطة")
            bot.send_message(ADMIN_ID, "\n".join(lines), parse_mode="Markdown")

    elif d == "vip":
        m = bot.send_message(ADMIN_ID, "✍️ أرسل **يوزر الطالب** (بدون @) لتبديل حالة VIP له:", parse_mode="Markdown")
        bot.register_next_step_handler(m, do_vip)

    elif d == "comp":
        m = bot.send_message(ADMIN_ID, "🔥 أرسل عنوان المنافسة والتخصص مفصولين بعلامة `|`\nمثال:\n`تحدي الذكاء الاصطناعي | الذكاء الاصطناعي والأمن السيبراني`", parse_mode="Markdown")
        bot.register_next_step_handler(m, do_comp)

    elif d == "stop_comp":
        sb_req("app_config?id=eq.1", "PATCH", {"comp_title": "", "comp_specialty": ""})
        bot.send_message(ADMIN_ID, "✅ تم إيقاف إشعار المنافسة النارية.")

    elif d == "topic":
        m = bot.send_message(ADMIN_ID, "📌 أرسل سؤال المناقشة العام لتثبيته أعلى الدردشة:")
        bot.register_next_step_handler(m, do_topic)

    elif d == "toggle_chat":
        _, cfg = sb_req("app_config?id=eq.1")
        cur = cfg[0].get("chat_enabled", True) if cfg else True
        sb_req("app_config?id=eq.1", "PATCH", {"chat_enabled": not cur})
        bot.send_message(ADMIN_ID, f"✅ حالة الدردشة الآن: {'مفتوحة 💬' if not cur else 'مغلقة 🤐'}")

    elif d == "ann":
        m = bot.send_message(ADMIN_ID, "📢 أرسل نص الإعلان العاجل الجديد:")
        bot.register_next_step_handler(m, do_ann)

    elif d == "toggle_lock":
        _, cfg = sb_req("app_config?id=eq.1")
        cur = cfg[0].get("is_locked", False) if cfg else False
        sb_req("app_config?id=eq.1", "PATCH", {"is_locked": not cur})
        bot.send_message(ADMIN_ID, f"✅ حالة التطبيق الآن: {'مقفل للصيانة 🔒' if not cur else 'مفتوح للطلاب 🔓'}")

    elif d == "ban":
        m = bot.send_message(ADMIN_ID, "🚫 أرسل **يوزر الطالب** (بدون @) لتبديل حالة الحظر:", parse_mode="Markdown")
        bot.register_next_step_handler(m, do_ban)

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
        bot.send_message(ADMIN_ID, "❌ يرجى إرسال رابط صحيح أو ملف PDF.")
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
        bot.send_message(ADMIN_ID, f"✅ **تم نشر الملزمة بنجاح في ({len(rows)}) قسم داخل التطبيق!**", parse_mode="Markdown")
    else:
        bot.send_message(ADMIN_ID, f"⚠️ خطأ أثناء الحفظ: {res}")

def save_question_step(msg):
    parts = [p.strip() for p in msg.text.split("|")]
    if len(parts) < 3:
        bot.send_message(ADMIN_ID, "❌ الصيغة غير صحيحة. اكتب السؤال ثم الخيارات مفصولة بـ `|` وضع `*` قبل الإجابة الصحيحة.")
        return
    q_txt = parts[0]
    opts = []
    correct_idx = 0
    for i, opt in enumerate(parts[1:]):
        if opt.startswith("*"):
            correct_idx = i
            opts.append(opt.lstrip("*").strip())
        else:
            opts.append(opt)

    rows = []
    for u in temp_data.get("q_unis", ["جامعة إب"]):
        for s in temp_data.get("q_specs", ["الذكاء الاصطناعي والأمن السيبراني"]):
            rows.append({
                "university": u,
                "specialty": s,
                "question_text": q_txt,
                "options": opts,
                "correct_index": correct_idx
            })
    st, res = sb_req("questions", "POST", rows)
    if st in (200, 201):
        bot.send_message(ADMIN_ID, f"✅ **تم نشر السؤال بنجاح في ({len(rows)}) قسم داخل التطبيق!**", parse_mode="Markdown")
    else:
        bot.send_message(ADMIN_ID, f"⚠️ خطأ أثناء الحفظ: {res}")

def do_vip(msg):
    u = msg.text.strip().lstrip("@").lower()
    st, res = sb_req(f"students?username=eq.{urllib.parse.quote(u)}")
    if st == 200 and res:
        new_v = not res[0].get("is_vip", False)
        sb_req(f"students?username=eq.{urllib.parse.quote(u)}", "PATCH", {"is_vip": new_v})
        bot.send_message(ADMIN_ID, f"✅ تم {'منح 👑 VIP' if new_v else 'سحب VIP'} للطالب `{u}`", parse_mode="Markdown")
    else:
        bot.send_message(ADMIN_ID, f"❌ اليوزر `{u}` غير موجود!", parse_mode="Markdown")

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
    title = parts[0]
    spec = parts[1] if len(parts) > 1 else APP_SPECS[0]
    sb_req("app_config?id=eq.1", "PATCH", {"comp_title": title, "comp_specialty": spec})
    bot.send_message(ADMIN_ID, f"🔥 تم إطلاق المنافسة النارية:\n**{title}** ({spec})", parse_mode="Markdown")

def do_topic(msg):
    sb_req("discussions", "POST", {"username": "admin", "full_name": "المطور صبري", "is_vip": True, "message": msg.text.strip(), "is_admin_topic": True})
    bot.send_message(ADMIN_ID, "📌 تم تثبيت سؤال المناقشة في التطبيق!")

def do_ann(msg):
    sb_req("app_config?id=eq.1", "PATCH", {"announcement": msg.text.strip()})
    bot.send_message(ADMIN_ID, "📢 تم تحديث الإعلان العاجل في التطبيق!")


@bot.message_handler(commands=["reply"])
def reply_student(msg):
    if msg.chat.id != ADMIN_ID: return
    parts = msg.text.split(" ", 2)
    if len(parts) < 3:
        bot.send_message(ADMIN_ID, "الصيغة: `/reply اليوزر نص_الرد`", parse_mode="Markdown")
        return
    u, txt = parts[1].strip().lstrip("@").lower(), parts[2].strip()
    sb_req("support_chat", "POST", {"username": u, "full_name": "المطور صبري", "sender_role": "admin", "message": txt})
    sb_req("user_notifications", "POST", {"target_username": u, "sender_name": "المطور صبري", "title": "💬 رد جديد من المطور!", "body": txt})
    bot.send_message(ADMIN_ID, f"✅ تم إرسال ردك وحفظه في محادثة الطالب `{u}`!", parse_mode="Markdown")

print("✅ بوت صبري المربوط بالتخصصات الدقيقة يعمل...")
bot.infinity_polling(skip_pending=True)
