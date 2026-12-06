import os, re, subprocess, json

url = "https://github.com/hhaarrhh/Kutaib-Yemen-Pro-1796398635/releases/download/v1.0.0/sabri_final.apk"
repo_api = "https://api.github.com/repos/hhaarrhh/Kutaib-Yemen-Pro-1796398635"

print("=== 1. فحص توفر الرابط وحالة المستودع ===")
headers = subprocess.check_output(["curl", "-sIL", "--max-time", "15", url], text=True, errors="ignore")
status_lines = [l.strip() for l in headers.splitlines() if l.upper().startswith("HTTP/") or l.lower().startswith(("content-type:", "content-disposition:", "location:"))]
print("\n".join(status_lines) if status_lines else "لا يوجد رد من الرابط")

repo_info = subprocess.check_output(["curl", "-sL", "--max-time", "15", repo_api], text=True, errors="ignore")
try:
    rj = json.loads(repo_info)
    if "private" in rj:
        print(f"حالة المستودع: {'خاص (Private) - الطلاب لن يتمكنوا من التحميل!' if rj['private'] else 'عام (Public)'}")
    else:
        print("تعذر قراءة حالة المستودع بدون توثيق (قد يكون خاصاً أو مقيداً).")
except Exception:
    print("تعذر تحليل استجابة GitHub API.")

print("\n=== 2. فحص ملفات المشروع بحثاً عن مفاتيح أو أسرار محتملة ===")
patterns = [
    r"(?:api[_-]?key|secret|token|password|passwd|private[_-]?key)\s*[:=]\s*['\"][^'\"]{8,}['\"]",
    r"AIza[0-9A-Za-z\-_]{35}",
    r"ghp_[0-9A-Za-z]{36}|github_pat_[0-9A-Za-z_]{20,}",
    r"eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}",
    r"sk-[A-Za-z0-9]{20,}"
]
skip_dirs = {".git", ".dart_tool", "build", ".gradle", "__pycache__"}
hits = []

for root, dirs, files in os.walk("."):
    dirs[:] = [d for d in dirs if d not in skip_dirs]
    for fn in files:
        if fn == "check_release_security.py":
            continue
        p = os.path.join(root, fn)
        if os.path.getsize(p) > 2 * 1024 * 1024:
            continue
        txt = open(p, encoding="utf-8", errors="ignore").read()
        for idx, line in enumerate(txt.splitlines(), 1):
            for pat in patterns:
                if re.search(pat, line, re.IGNORECASE):
                    hits.append(f"- {p}:{idx} -> {line.strip()[:120]}")
                    break

if hits:
    print("⚠️ تم رصد أسطر يُنصح بمراجعتها (قد تحتوي مفاتيح أو رموز):")
    print("\n".join(hits[:25]))
else:
    print("✅ لم يتم العثور على أنماط مفاتيح أو توكنات واضحة في ملفات المشروع.")

print("\n=== 3. فحص وجود مفاتيح/روابط حساسة داخل sabri_final.apk (إن وجد) ===")
apk_path = "/storage/emulated/0/Download/sabri_final.apk"
if os.path.exists(apk_path):
    raw_apk = open(apk_path, "rb").read().decode("latin-1", errors="ignore")
    apk_hits = []
    for pat in [r"AIza[0-9A-Za-z\-_]{35}", r"ghp_[0-9A-Za-z]{36}|github_pat_[0-9A-Za-z_]{20,}", r"https?://[^\s\"'<>]{6,}"]:
        found = sorted(set(re.findall(pat, raw_apk)))
        for item in found:
            if any(w in item.lower() for w in ["key", "secret", "token", "auth", "supabase", "firebase", "admin", "api"]):
                apk_hits.append(item[:140])
    if apk_hits:
        print("⚠️ سلاسل داخل APK تحتوي كلمات حساسة (راجعها للتأكد أنها عامة وليست سرية):")
        for x in apk_hits[:25]:
            print("  •", x)
    else:
        print("✅ لا توجد سلاسل واضحة تحمل كلمات مفاتيح/أسرار داخل APK.")
else:
    print("ملف /storage/emulated/0/Download/sabri_final.apk غير موجود محلياً حالياً.")
