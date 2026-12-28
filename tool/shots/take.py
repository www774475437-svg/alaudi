"""The store pictures: the app's own pages taken from its web build, then each set in a tilted phone (frame.html).
python3 tool/shots/take.py <out>   (needs build/web made with base-href /)"""
import os, subprocess, sys, time, urllib.parse
from playwright.sync_api import sync_playwright
out = os.path.abspath(sys.argv[1]); raw = out + '/raw'; os.makedirs(raw, exist_ok=True); os.makedirs(out + '/play', exist_ok=True)
sv = subprocess.Popen(['python3', '-m', 'http.server', '8767', '-d', 'build/web'], stdout=-3, stderr=-3); time.sleep(1)
seed = {'prLat': 15.3694, 'prLng': 44.1910, 'prPlace': 'صنعاء', 'mushafPage': 50}
import json
init = ''.join(f"localStorage.setItem('flutter.{k}',{json.dumps(json.dumps(v, ensure_ascii=False))});" for k, v in seed.items())
ITEMS = [('home', 'دروس الشيخ وخطبه|ومقالاته في مكان واحد', 0, 'l'), ('lessons', 'السلاسل العلمية|مرتبة على الفنون', 1, 'l'), ('khutab', 'أكثر من 250 خطبة|على موضوعاتها', 0, 'l'),
         ('ask', 'اسأل الشيخ|ويصلك الجواب', 1, 'l'), ('mushaf', 'المصحف كاملًا|بصفحات مصحف المدينة', 0, 'q'), ('article', 'مقالات الشيخ|بخط واضح مريح', 1, 'l'),
         ('prayer', 'أوقات الصلاة|والأذكار والتذكيرات', 0, 'l'), ('dark', 'يريح عينك|في الوضع الداكن', 1, 'd')]
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox', '--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--allow-file-access-from-files'])
    if '--frames' not in sys.argv:
        for th in ('light', 'dark'):
            c = b.new_context(viewport={'width': 400, 'height': 815}, device_scale_factor=2.4, color_scheme=th, timezone_id='Asia/Aden', locale='ar')
            c.add_init_script(init); g = c.new_page(); g.goto('http://localhost:8767/'); g.wait_for_timeout(9000)
            S = lambda n: g.screenshot(path=f'{raw}/{n}.png'); t = lambda x, y, w=1800: (g.mouse.click(x, y), g.mouse.move(2, 2), g.wait_for_timeout(w))
            Y = 773; back = lambda: t(371, 28, 1100)
            if th == 'dark': S('dark'); break
            S('home'); t(300, Y); S('lessons'); t(240, Y); S('ask'); t(357, Y)
            t(245, 280); S('khutab'); back()
            t(332, 372); t(200, 170); t(200, 385); S('article'); back(); back(); back()
            t(68, 465, 2200); S('prayer'); back()
            t(245, 465, 3000); t(200, 130, 3000); S('mushaf')
    f = lambda n: 'file://' + f'{raw}/{n}.png'
    page = 'file://' + os.path.abspath('tool/shots/frame.html')
    for pre, w, h, t in (('phone_', 1290, 2796, 26), ('play/0', 1440, 2560, 27.5), ('ipad_', 2064, 2752, 27), ('play/tab_', 1600, 2560, 27)):
        g = b.new_page(viewport={'width': w, 'height': h})
        for i, (n, title, d, k) in enumerate(ITEMS):
            nx = ITEMS[(i + 1) % len(ITEMS)]
            g.goto(page + '?' + urllib.parse.urlencode({'h': title, 'd': d, 'side': 'l' if i % 2 else 'r', 'i1': f(n), 'k1': k, 'i2': f(nx[0]), 'k2': nx[3], 'ic': 'file://' + os.path.abspath('assets/images/icon.png'), 't': t}))
            g.evaluate('document.fonts.ready'); g.wait_for_timeout(350); g.screenshot(path=f'{out}/{pre}{i + 1}.png')
        g.close()
    g = b.new_page(viewport={'width': 1024, 'height': 500})
    fonts = os.path.abspath('assets/fonts/Tajawal-ExtraBold.ttf')
    open(out + '/f.html', 'w').write(f'''<html dir=rtl><meta charset=utf-8><style>@font-face{{font-family:T;src:url(file://{fonts})}}body{{margin:0;width:1024px;height:500px;background:radial-gradient(circle at 72% 40%,#A23A24,#742016 48%,#430F0C);font-family:T;color:#fff;display:flex;align-items:center;justify-content:center;gap:56px}}img{{width:290px}}h1{{font-size:58px;margin:0;line-height:1.35}}p{{font-size:31px;margin:10px 0 0;color:#FFC98F}}</style><img src="file://{os.path.abspath('assets/images/mark.png')}"><div><h1>الشيخ<br>موفق الفاضلي العودي</h1><p>دروس وخطب ومقالات</p></div>''')
    g.goto('file://' + out + '/f.html'); g.wait_for_timeout(500); g.screenshot(path=out + '/play/feature.png')
    b.close()
sv.kill(); os.remove(out + '/f.html')
from PIL import Image
Image.open('assets/images/icon.png').convert('RGB').resize((512, 512), Image.LANCZOS).save(out + '/play/icon512.png')
