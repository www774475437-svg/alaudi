"""Runs after `flutter create`: the app's name, sound with the screen off, the icon."""
import re
from pathlib import Path
from PIL import Image

manifest = Path("android/app/src/main/AndroidManifest.xml")
m = manifest.read_text(encoding="utf-8")
m = re.sub(r'android:label="[^"]*"', 'android:label="الشيخ موفق العودي"', m, count=1)
for p in ["android.permission.INTERNET", "android.permission.WAKE_LOCK", "android.permission.FOREGROUND_SERVICE",
          "android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK", "android.permission.POST_NOTIFICATIONS",
          "android.permission.ACCESS_NETWORK_STATE", "android.permission.RECEIVE_BOOT_COMPLETED", "android.permission.VIBRATE"]:
    if p not in m:
        m = m.replace("<application", f'<uses-permission android:name="{p}"/>\n    <application', 1)
if "android.intent.action.VIEW" not in m.split("<application")[0]:
    m = m.replace("<application", '<queries><intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent></queries>\n    <application', 1)
# the player's own activity and service (just_audio_background)
m = m.replace('android:name=".MainActivity"', 'android:name="com.ryanheise.audioservice.AudioServiceActivity"', 1)
if "com.ryanheise.audioservice.AudioService\"" not in m:
    m = m.replace("</application>", '''    <service android:name="com.ryanheise.audioservice.AudioService" android:foregroundServiceType="mediaPlayback" android:exported="true">
            <intent-filter><action android:name="android.media.browse.MediaBrowserService"/></intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true">
            <intent-filter><action android:name="android.intent.action.MEDIA_BUTTON"/></intent-filter>
        </receiver>
    </application>''', 1)
# the reminders come at their time, and again after the phone is restarted
if "ScheduledNotificationReceiver" not in m:
    m = m.replace("</application>", '''    <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
    </application>''', 1)
manifest.write_text(m, encoding="utf-8")

kts = Path("android/app/build.gradle.kts")
g = kts.read_text(encoding="utf-8")
g = g.replace("minSdk = flutter.minSdkVersion", "minSdk = maxOf(flutter.minSdkVersion, 23)")
g = re.sub(r"compileOptions\s*\{", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", g, count=1)
g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
# the release key: kept hidden on the build machine, never in the code
import os
key, pw = os.environ.get("KEY_PATH"), os.environ.get("KEY_PASS")
if key and pw and "signingConfigs {" not in g:
    g = g.replace("    buildTypes {", f"""    signingConfigs {{
        create("release") {{
            storeFile = file("{key}")
            storePassword = "{pw}"
            keyAlias = "alaudi"
            keyPassword = "{pw}"
        }}
    }}

    buildTypes {{""", 1)
    g = g.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("release")')
    assert 'getByName("release")' in g, "release signing not wired"
    print("release signing wired")
kts.write_text(g, encoding="utf-8")

src = Image.open("assets/images/icon.png").convert("RGB")
for name, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
    d = Path(f"android/app/src/main/res/mipmap-{name}")
    d.mkdir(parents=True, exist_ok=True)
    src.resize((px, px), Image.LANCZOS).save(d / "ic_launcher.png")
# the icon that takes the launcher's own shape: the ground behind, the calligraphy in the safe middle
mark = Image.open("assets/images/mark.png").convert("RGBA").resize((236, 236), Image.LANCZOS)
fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
fg.paste(mark, (98, 98), mark)
res = Path("android/app/src/main/res")
(res / "drawable-xxxhdpi").mkdir(parents=True, exist_ok=True)
fg.save(res / "drawable-xxxhdpi/ic_mark.png")
(res / "drawable").mkdir(parents=True, exist_ok=True)
(res / "drawable/ic_ground.xml").write_text('<shape xmlns:android="http://schemas.android.com/apk/res/android"><gradient android:type="linear" android:angle="315" android:startColor="#A23A24" android:centerColor="#742016" android:endColor="#430F0C"/></shape>')
(res / "mipmap-anydpi-v26").mkdir(parents=True, exist_ok=True)
(res / "mipmap-anydpi-v26/ic_launcher.xml").write_text('<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android"><background android:drawable="@drawable/ic_ground"/><foreground android:drawable="@drawable/ic_mark"/><monochrome android:drawable="@drawable/ic_mark"/></adaptive-icon>')
print("android patched")
