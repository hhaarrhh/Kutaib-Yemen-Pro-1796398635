import os, glob, re

print("=== 1. Dart in lib ===")
for p in sorted(glob.glob("lib/**/*.dart", recursive=True)):
    txt = open(p, encoding="utf-8", errors="ignore").read()
    b_diff = txt.count("{") - txt.count("}")
    p_diff = txt.count("(") - txt.count(")")
    issues = []
    if b_diff != 0: issues.append(f"{{}}={b_diff}")
    if p_diff != 0: issues.append(f"()={p_diff}")
    if re.search(r"\bList\s*(?:=|\s+[A-Za-z0-9_]+\s*[=;])", txt): issues.append("raw_List")
    if re.search(r"&lt;|&gt;|&amp;|\\u003c|\\u003e", txt): issues.append("encoded_html")
    if issues:
        print(f"- {p} ({len(txt.splitlines())}L): " + ", ".join(issues))

print("\n=== 2. pubspec.yaml ===")
if os.path.exists("pubspec.yaml"):
    pub = open("pubspec.yaml", encoding="utf-8", errors="ignore").read()
    pkgs = re.findall(r"^\s{2}([a-zA-Z0-9_]+)\s*:", pub, re.MULTILINE)
    print("pkgs:", ", ".join(pkgs))
    for k in ["http", "shared_preferences", "flutter_local_notifications", "open_filex", "path_provider", "url_launcher", "image_picker", "share_plus"]:
        if k not in pkgs:
            print(f"- missing: {k}")

print("\n=== 3. android & workflow ===")
for gp in glob.glob("android/**/build.gradle*", recursive=True):
    gtxt = open(gp, encoding="utf-8", errors="ignore").read()
    print(f"- {gp}: desugar={'desugar' in gtxt}, multiDex={'multiDex' in gtxt}, deps={gtxt.count('dependencies {')}")

wf_p = ".github/workflows/build_apk.yml"
if os.path.exists(wf_p):
    print(f"\n--- {wf_p} ---")
    print(open(wf_p, encoding="utf-8", errors="ignore").read().strip())
