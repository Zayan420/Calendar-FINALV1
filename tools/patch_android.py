#!/usr/bin/env python3
"""flutter create-এর পর চালানো হয়: ম্যানিফেস্ট, gradle ও নোটিফিকেশন আইকন বসায়।"""
import os, pathlib, re, shutil, sys

# ---------- ০) ধর্মভিত্তিক সংস্করণ (আলাদা Apk) ----------
# FAITH_EDITION env var: all | islam | hindu | christian | buddhist — ওয়ার্কফ্লোতে ম্যাট্রিক্স দিয়ে সেট হয়
EDITION = os.environ.get("FAITH_EDITION", "all").strip().lower()
EDITION_LABEL = {
    "all": "আমার ক্যালেন্ডার",
    "islam": "আমার ক্যালেন্ডার — ইসলামিক",
    "hindu": "আমার ক্যালেন্ডার — হিন্দু",
    "christian": "আমার ক্যালেন্ডার — খ্রিস্টান",
    "buddhist": "আমার ক্যালেন্ডার — বৌদ্ধ",
}.get(EDITION, "আমার ক্যালেন্ডার")
EDITION_SUFFIX = {"all": "", "islam": ".islamic", "hindu": ".hindu", "christian": ".christian", "buddhist": ".buddhist"}.get(EDITION, "")

root = pathlib.Path("android")
pkg_path = "com/mycalendar/my_calendar"

# ---------- ১) AndroidManifest ----------
man = root / "app/src/main/AndroidManifest.xml"
t = man.read_text(encoding="utf-8")

perms = [
    '<uses-permission android:name="android.permission.INTERNET"/>',
    '<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>',
    '<uses-permission android:name="android.permission.VIBRATE"/>',
    '<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>',
    '<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>',
    '<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>',
    '<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>',
    '<uses-permission android:name="android.permission.USE_EXACT_ALARM"/>',
    '<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" android:maxSdkVersion="32"/>',
]
add = ""
for p in perms:
    name = re.search(r'android:name="([^"]+)"', p).group(1)
    if name not in t:
        add += "    " + p + "\n"
if add:
    t = t.replace("<application", add + "    <application", 1)

receivers = """
        <receiver android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" android:exported="false"/>
        <receiver android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver" android:exported="false">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
"""
if "ScheduledNotificationReceiver" not in t:
    t = t.replace("</application>", receivers + "    </application>", 1)


# ---------- তারিখ-আইকন: MainActivity-র লঞ্চার ফিল্টার সরিয়ে Day0..Day31 alias বসানো ----------
launcher = re.compile(
    r'<intent-filter>\s*<action android:name="android.intent.action.MAIN"\s*/>\s*'
    r'<category android:name="android.intent.category.LAUNCHER"\s*/>\s*</intent-filter>')
DATE_ICON_OK = False
if "android:name=\".Day0\"" not in t and launcher.search(t):
    t = launcher.sub("", t, count=1)
    aliases = ""
    names = [("Day0", "@mipmap/ic_launcher")]
    # স্টাইল (ইংরেজি/বাংলা/আরবি) × রঙ (০–৫) × তারিখ (১–৩১) — নাম DateIcon.kt ও make_date_icons.py-র সাথে মিলতে হবে
    for pre, res in (("Day", "ic_date"), ("BnDay", "ic_bdate"), ("ArDay", "ic_adate")):
        for font in range(6):
            for k in range(1, 32):
                alias = f"{pre}{'' if font == 0 else f'F{font}_'}{k}"
                drawable = f"{res}{'' if font == 0 else f'_f{font}'}_{k}"
                names.append((alias, f"@mipmap/{drawable}"))
    for nm, icon in names:
        n = 0 if nm == "Day0" else 1
        aliases += (
            f'        <activity-alias android:name=".{nm}" android:targetActivity=".MainActivity"\n'
            f'            android:enabled="{"true" if nm == "Day0" else "false"}" android:exported="true"\n'
            f'            android:icon="{icon}" android:label="{EDITION_LABEL}">\n'
            '            <intent-filter>\n'
            '                <action android:name="android.intent.action.MAIN"/>\n'
            '                <category android:name="android.intent.category.LAUNCHER"/>\n'
            '            </intent-filter>\n'
            '        </activity-alias>\n')
    aliases += (
        '        <receiver android:name=".DateIconReceiver" android:exported="false">\n'
        '            <intent-filter>\n'
        '                <action android:name="android.intent.action.BOOT_COMPLETED"/>\n'
        '                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>\n'
        '                <action android:name="android.intent.action.TIMEZONE_CHANGED"/>\n'
        '                <action android:name="android.intent.action.TIME_SET"/>\n'
        '                <action android:name="android.intent.action.DATE_CHANGED"/>\n'
        '            </intent-filter>\n'
        '        </receiver>\n')
    t = t.replace("</application>", aliases + "    </application>", 1)
    DATE_ICON_OK = True
else:
    print("সতর্কতা: লঞ্চার ফিল্টার পাওয়া যায়নি — তারিখ-আইকন বাদ")

t = re.sub(r'android:label="[^"]*"', f'android:label="{EDITION_LABEL}"', t, count=1)
man.write_text(t, encoding="utf-8")

# ---------- ২) gradle: core library desugaring (নোটিফিকেশন প্লাগইনের জন্য) ----------
gradle = None
for name in ("build.gradle.kts", "build.gradle"):
    f = root / "app" / name
    if f.exists():
        gradle = f
        break
if gradle is None:
    sys.exit("app gradle ফাইল পাওয়া যায়নি")

g = gradle.read_text(encoding="utf-8")

# ধর্মভিত্তিক সংস্করণের জন্য আলাদা applicationId (namespace একই থাকে, তাই Kotlin কোড অপরিবর্তিত থাকে —
# একাধিক সংস্করণ এক ফোনে পাশাপাশি আলাদা অ্যাপ হিসেবে ইনস্টল করা যায়)
if EDITION_SUFFIX:
    m = re.search(r'applicationId(\s*=?\s*)"([^"]+)"', g)
    if m and not m.group(2).endswith(EDITION_SUFFIX):
        g = g[: m.start()] + f'applicationId{m.group(1)}"{m.group(2)}{EDITION_SUFFIX}"' + g[m.end():]
    else:
        print("সতর্কতা: applicationId লাইন খুঁজে পাওয়া যায়নি — সব সংস্করণ একই Apk আইডি ব্যবহার করবে")
if "coreLibraryDesugaring" not in g and "CoreLibraryDesugaring" not in g:
    if gradle.suffix == ".kts":
        g = re.sub(r"(compileOptions\s*\{)", r"\1\n        isCoreLibraryDesugaringEnabled = true", g, count=1)
        g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    else:
        g = re.sub(r"(compileOptions\s*\{)", r"\1\n        coreLibraryDesugaringEnabled true", g, count=1)
        g += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n"
    gradle.write_text(g, encoding="utf-8")

# ---------- ২-ক) প্লাগইনের release-lint ক্র্যাশ এড়ানো ----------
# লিন্ট টুল জাভা-২১ এর মেথড ডাকলে (NoSuchMethodError: List.removeLast) প্লাগইনের lintVitalAnalyzeRelease ক্র্যাশ করে
# ও পুরো বিল্ড ফেল হয়। APK-র কোডে এর প্রভাব নেই; তাই সব সাবপ্রজেক্টে lintVital টাস্ক বন্ধ।
rootg = None
for name in ("build.gradle.kts", "build.gradle"):
    f = root / name
    if f.exists():
        rootg = f
        break
if rootg is not None:
    rg = rootg.read_text(encoding="utf-8")
    if "lintVital" not in rg:
        if rootg.suffix == ".kts":
            rg += '\nallprojects {\n    tasks.configureEach {\n        if (name.startsWith("lintVital")) { enabled = false }\n    }\n}\n'
        else:
            rg += "\nallprojects {\n    tasks.configureEach { task ->\n        if (task.name.startsWith('lintVital')) { task.enabled = false }\n    }\n}\n"
        rootg.write_text(rg, encoding="utf-8")
else:
    print("সতর্কতা: root gradle ফাইল পাওয়া যায়নি — lintVital বন্ধ করা যায়নি")

# ---------- ৩) নোটিফিকেশন আইকন ----------
ov = pathlib.Path("android_overlay")
# পুরনো PNG তারিখ-আইকন (এখন WebP) থাকলে সরানো — একই নামে দুই ফরম্যাট থাকলে রিসোর্স-সংঘাত হয়
for old_png in (ov / "res").rglob("ic_*date*.png"):
    old_png.unlink()
shutil.copytree(ov / "res", root / "app/src/main/res", dirs_exist_ok=True)
if DATE_ICON_OK:
    kt = root / "app/src/main/kotlin" / pkg_path
    kt.mkdir(parents=True, exist_ok=True)
    for f in (ov / "kotlin").glob("*.kt"):
        shutil.copy(f, kt / f.name)
    # প্রজেক্টে পুরনো Java MainActivity থাকলে সরানো
    for j in (root / "app/src/main/java").rglob("MainActivity.java") if (root / "app/src/main/java").exists() else []:
        j.unlink()
else:
    # আইকন বাদ গেলে ড্রয়েবল রিসোর্স অপ্রয়োজনীয় হলেও ক্ষতি নেই
    pass
print("android patch সম্পন্ন")
