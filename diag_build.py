import os, glob, subprocess, json, re

print("=== 1. فحص ملفات Android و pubspec ===")
for gp in sorted(glob.glob("android/**/build.gradle*", recursive=True)):
    txt = open(gp, encoding="utf-8", errors="ignore").read()
    print(f"- {gp}: minSdk={re.findall(r'minSdk(?:Version)?\s*[=:]?\s*\d+', txt)} | compileSdk={re.findall(r'compileSdk(?:Version)?\s*[=:]?\s*\d+', txt)} | deps_blocks={txt.count('dependencies {')}")

if os.path.exists("android/gradle.properties"):
    print("- gradle.properties:", [l.strip() for l in open("android/gradle.properties", encoding="utf-8", errors="ignore").read().splitlines() if l.strip() and not l.strip().startswith("#")])

print("\n=== 2. آخر خطأ فعلي من سجل GitHub Actions ===")
rem = subprocess.check_output(["git", "remote", "get-url", "origin"], text=True).strip()
m = re.search(r"https://([^:@]+:)?([^@]+)@github\.com", rem)
tok = m.group(2) if m else [l.split("=",1)[1] for l in subprocess.run(["git", "credential", "fill"], input="protocol=https\nhost=github.com\n\n", text=True, capture_output=True).stdout.splitlines() if l.startswith("password=")][0]
r = json.loads(subprocess.check_output(["curl","-sL","--max-time","20","-H",f"Authorization: token {tok}","-H","Accept: application/vnd.github+json","https://api.github.com/repos/hhaarrhh/Kutaib-Yemen-Pro-1796398635/actions/runs?per_page=1"],text=True))["workflow_runs"][0]
jid = json.loads(subprocess.check_output(["curl","-sL","--max-time","20","-H",f"Authorization: token {tok}","-H","Accept: application/vnd.github+json",r["jobs_url"]],text=True))["jobs"][0]["id"]
log = subprocess.check_output(["curl","-sL","--max-time","30","-H",f"Authorization: token {tok}",f"https://api.github.com/repos/hhaarrhh/Kutaib-Yemen-Pro-1796398635/actions/jobs/{jid}/logs"],text=True,errors="ignore").splitlines()
for i, l in enumerate(log):
    if "Run flutter build apk" in l:
        sub = [x.split("Z ",1)[-1] for x in log[i:]]
        for j, line in enumerate(sub):
            if "FAILURE:" in line or "What went wrong:" in line or "Execution failed" in line:
                print("\n".join(sub[max(0, j-2):min(len(sub), j+25)]))
                break
        else:
            print("\n".join(sub[-30:]))
        break
