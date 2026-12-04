import os, json, urllib.request
from datetime import datetime, timedelta, timezone
import telebot
from telebot.types import InlineKeyboardMarkup, InlineKeyboardButton

env = {}
if os.path.exists("config_env.txt"):
    for line in open("config_env.txt", encoding="utf-8"):
        if "=" in line and not line.startswith("#"):
            k, v = line.strip().split("=", 1)
            env[k] = v

BOT_TOKEN = os.getenv("BOT_TOKEN") or env["BOT_TOKEN"]
ADMIN_ID = int(os.getenv("ADMIN_CHAT_ID") or env["ADMIN_CHAT_ID"])
SB_URL = (os.getenv("SUPABASE_URL") or env["SUPABASE_URL"]).rstrip("/")
SB_KEY = os.getenv("SUPABASE_SECRET_KEY") or env["SUPABASE_SECRET_KEY"]

bot = telebot.TeleBot(BOT_TOKEN)
states = {}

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
    with urllib.request.urlopen(req, timeout=15) as r:
        res = r.read().decode("utf-8")
        return json.loads(res) if res else []

def menu():
    kb = InlineKeyboardMarkup(row_width=2)
    kb.add(
        InlineKeyboardButton("📚 إضافة ملزمة/ملف", callback_data="add_book"),
        InlineKeyboardButton("❓ إضافة سؤال اختبار", callback_data="add_q"),
        InlineKeyboardButton("🔥 إطلاق منافسة نارية", callback_data="set_comp"),
        InlineKeyboardButton("💬 طرح سؤال نقاش عام", callback_data="add_topic"),
        InlineKeyboardButton("👑 منح/سحب VIP", callback_data="toggle_vip"),
        InlineKeyboardButton("🚫 حظر/فك حظر طالب", callback_data="toggle_ban"),
        InlineKeyboardButton("🔒 قفل/فتح التطبيق", callback_data="toggle_lock"),
        InlineKeyboardButton("🤐 إيقاف/فتح الدردشة", callback_data="toggle_chat"),
        InlineKeyboardButton("📢 نشر إعلان عاجل", callback_data="set_ann"),
        InlineKeyboardButton("📊 إحصائيات الطلاب", callback_data="stats")
    )
    return kb

@bot.message_handler(commands=['start', 'admin'])
def start(m):
    if m.from_user.id != ADMIN_ID:
        bot.reply_to(m, "👋 أهلاً بك في بوت منصة صبري (@vv_g_l). أرسل رسالتك هنا وستصل للمطور مباشرة.")
        return
    bot.send_message(ADMIN_ID, "👑 **لوحة تحكم منصة صبري (sabri)**\nمتصل بقاعدة البيانات السحابية بنجاح:", parse_mode="Markdown", reply_markup=menu())

@bot.callback_query_handler(func=lambda c: c.from_user.id == ADMIN_ID)
def cb(c):
    states[ADMIN_ID] = c.data
    msgs = {
        "add_book": "📚 أرسل بيانات الملزمة بهذا التنسيق:\n`الجامعة | التخصص | اسم الملزمة | رابط الملف | الحجم`\nمثال:\n`جامعة إب | الذكاء الاصطناعي | ملزمة القبول | https://example.com/file.pdf | 2.5 MB`",
        "add_q": "❓ أرسل السؤال وضع `*` قبل الإجابة الصحيحة:\n• اختيار من متعدد:\n`الذكاء الاصطناعي | لغة بايثون هي؟ | نظام تشغيل | *لغة برمجة | متصفح | قاعدة بيانات`\n• صح وخطأ:\n`عام | القلب يضخ الدم؟ | *صح | خطأ`",
        "set_comp": "🔥 أرسل بيانات المنافسة:\n`التخصص | عنوان المنافسة | المدة بالساعات`\nمثال: `الطب البشري | تحدي النخبة للطب | 24`",
        "add_topic": "💬 اكتب سؤال المناقشة العام ليظهر في أعلى الدردشة:",
        "toggle_vip": "👑 أرسل يوزر الطالب (بدون @) لتفعيل أو إلغاء شارة VIP:",
        "toggle_ban": "🚫 أرسل يوزر الطالب (بدون @) لحظر أو فك حظر حسابه:",
        "toggle_lock": "🔒 أرسل `قفل: سبب الصيانة` لقفل التطبيق أو اكتب `فتح` لإعادة تشغيله:",
        "toggle_chat": "🤐 أرسل `ايقاف` لمنع الكتابة في الدردشة أو `تشغيل` لفتحها:",
        "set_ann": "📢 اكتب نص الإعلان العاجل:"
    }
    if c.data in msgs:
        bot.send_message(ADMIN_ID, msgs[c.data], parse_mode="Markdown")
    elif c.data == "stats":
        try:
            stds = sb_req("students?select=username,full_name,is_vip,is_banned,points")
            txt = f"📊 **إجمالي الطلاب المسجلين:** {len(stds)}\n\n"
            for s in stds[:25]:
                v = "👑" if s.get("is_vip") else ""
                b = "🚫" if s.get("is_banned") else ""
                txt += f"• {s.get('full_name')} (`@{s.get('username')}`) {v}{b} - {s.get('points',0)} نقطة\n"
            bot.send_message(ADMIN_ID, txt, parse_mode="Markdown")
        except Exception as e:
            bot.send_message(ADMIN_ID, f"خطأ: {e}")

@bot.message_handler(func=lambda m: True)
def on_msg(m):
    if m.from_user.id != ADMIN_ID:
        bot.send_message(ADMIN_ID, f"📩 **رسالة طالب عبر البوت:**\nالاسم: {m.from_user.first_name}\nID: `{m.from_user.id}`\nالرسالة: {m.text}\n_(اعمل Reply للرد عليه)_", parse_mode="Markdown")
        bot.reply_to(m, "✅ وصلت رسالتك للمطور (@vv_g_l).")
        return

    if m.reply_to_message and "ID: `" in (m.reply_to_message.text or ""):
        try:
            uid = int(m.reply_to_message.text.split("ID: `")[1].split("`")[0])
            bot.send_message(uid, f"👑 **رد المطور (@vv_g_l):**\n{m.text}", parse_mode="Markdown")
            bot.reply_to(m, "✅ تم إرسال الرد.")
        except Exception as e:
            bot.reply_to(m, f"خطأ: {e}")
        return

    act = states.pop(ADMIN_ID, None)
    if not act:
        bot.send_message(ADMIN_ID, "اختر أمراً من لوحة التحكم:", reply_markup=menu())
        return

    try:
        t = m.text.strip()
        if act == "add_book":
            p = [x.strip() for x in t.split("|")]
            sb_req("books", "POST", {"university": p[0], "specialty": p[1], "title": p[2], "file_url": p[3], "file_size": p[4] if len(p)>4 else "2 MB"})
            bot.reply_to(m, "✅ تم إضافة الملزمة وستظهر للطلاب للتحميل اليدوي فوراً!")
        elif act == "add_q":
            p = [x.strip() for x in t.split("|")]
            spec, q_txt, raw_opts = p[0], p[1], p[2:]
            opts, corr = [], 0
            for idx, o in enumerate(raw_opts):
                if o.startswith("*"):
                    corr = idx
                    opts.append(o[1:].strip())
                else:
                    opts.append(o)
            q_type = "tf" if len(opts) == 2 else "mcq"
            sb_req("questions", "POST", {"specialty": spec, "q_type": q_type, "question_text": q_txt, "options": opts, "correct_index": corr, "is_competition": True})
            bot.reply_to(m, f"✅ تم حفظ السؤال ({q_type}) وتحديد الإجابة الصحيحة رقم {corr+1}!")
        elif act == "set_comp":
            p = [x.strip() for x in t.split("|")]
            end_t = (datetime.now(timezone.utc) + timedelta(hours=int(p[2]))).isoformat()
            sb_req("app_config?id=eq.1", "PATCH", {"comp_specialty": p[0], "comp_title": p[1], "comp_end_time": end_t})
            bot.reply_to(m, "🔥 تم إطلاق المنافسة بتأثير النار عند جميع الطلاب!")
        elif act == "add_topic":
            sb_req("discussions", "POST", {"username": "vv_g_l", "full_name": "المطور صبري", "is_vip": True, "specialty": "مناقشة عامة", "message": t, "is_admin_topic": True})
            bot.reply_to(m, "💬 تم تثبيت سؤال المناقشة في الدردشة!")
        elif act == "toggle_vip":
            u = t.replace("@", "").lower()
            cur = sb_req(f"students?username=eq.{u}")
            if not cur: return bot.reply_to(m, "❌ اليوزر غير موجود.")
            nv = not cur[0]["is_vip"]
            sb_req(f"students?username=eq.{u}", "PATCH", {"is_vip": nv})
            bot.reply_to(m, f"👑 تم {'تفعيل' if nv else 'إلغاء'} شارة VIP للطالب @{u}")
        elif act == "toggle_ban":
            u = t.replace("@", "").lower()
            cur = sb_req(f"students?username=eq.{u}")
            if not cur: return bot.reply_to(m, "❌ اليوزر غير موجود.")
            nb = not cur[0]["is_banned"]
            sb_req(f"students?username=eq.{u}", "PATCH", {"is_banned": nb})
            bot.reply_to(m, f"🚫 تم {'حظر' if nb else 'فك حظر'} الطالب @{u}")
        elif act == "toggle_lock":
            if t == "فتح":
                sb_req("app_config?id=eq.1", "PATCH", {"is_locked": False})
                bot.reply_to(m, "🔓 تم فتح التطبيق للجميع.")
            else:
                msg_lock = t.split(":", 1)[1].strip() if ":" in t else t
                sb_req("app_config?id=eq.1", "PATCH", {"is_locked": True, "lock_message": msg_lock})
                bot.reply_to(m, "🔒 تم قفل التطبيق وإظهار رسالة التحديث عند الجميع.")
        elif act == "toggle_chat":
            en = (t == "تشغيل")
            sb_req("app_config?id=eq.1", "PATCH", {"chat_enabled": en})
            bot.reply_to(m, f"💬 تم {'فتح' if en else 'إيقاف'} الدردشة عند الجميع.")
        elif act == "set_ann":
            sb_req("app_config?id=eq.1", "PATCH", {"announcement": t})
            bot.reply_to(m, "📢 تم تحديث الإعلان العاجل فوراً!")
    except Exception as e:
        bot.reply_to(m, f"❌ تأكد من التنسيق. التفاصيل: {e}")

if __name__ == "__main__":
    print("✅ بوت صبري يعمل ومتصل بـ Supabase...")
    bot.infinity_polling()
