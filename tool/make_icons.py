"""يبني أيقونات التطبيق وصور الشعار من ملف اللوجو الشفاف.
الاستخدام: python3 tool/make_icons.py path/to/logo.png
"""
import sys, os
from PIL import Image

BG = (26, 29, 27, 255)  # #1A1D1B
RES = 'android/app/src/main/res'

def trimmed(im):
    bbox = im.split()[-1].getbbox()
    return im.crop(bbox) if bbox else im

def square(im, size, bg=None, fill=1.0):
    """يرسم الصورة داخل مربع بحجم size مع نسبة تعبئة fill"""
    canvas = Image.new('RGBA', (size, size), bg or (0, 0, 0, 0))
    target = int(size * fill)
    w, h = im.size
    k = min(target / w, target / h)
    nw, nh = max(1, int(w * k)), max(1, int(h * k))
    small = im.resize((nw, nh), Image.LANCZOS)
    canvas.alpha_composite(small, ((size - nw) // 2, (size - nh) // 2))
    return canvas

def main(path):
    logo = trimmed(Image.open(path).convert('RGBA'))
    w, h = logo.size

    # علامة المسجد فقط (النصف العلوي) للهيدر والإشعارات
    mark = trimmed(logo.crop((0, 0, w, int(h * 0.50))))

    os.makedirs('assets/images', exist_ok=True)
    square(logo, 1024, fill=0.98).save('assets/images/logo_full.png')
    square(mark, 512, fill=0.96).save('assets/images/logo_mark.png')

    legacy = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
    fg = {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}
    notif = {'mdpi': 24, 'hdpi': 36, 'xhdpi': 48, 'xxhdpi': 72, 'xxxhdpi': 96}

    for d, size in legacy.items():
        p = f'{RES}/mipmap-{d}'
        os.makedirs(p, exist_ok=True)
        square(logo, size, bg=BG, fill=0.78).save(f'{p}/ic_launcher.png')

    for d, size in fg.items():
        p = f'{RES}/mipmap-{d}'
        os.makedirs(p, exist_ok=True)
        square(logo, size, fill=0.62).save(f'{p}/ic_launcher_foreground.png')

    for d, size in notif.items():
        p = f'{RES}/drawable-{d}'
        os.makedirs(p, exist_ok=True)
        square(mark, size, fill=0.96).save(f'{p}/ic_notification.png')

    os.makedirs(f'{RES}/mipmap-anydpi-v26', exist_ok=True)
    with open(f'{RES}/mipmap-anydpi-v26/ic_launcher.xml', 'w') as f:
        f.write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
''')
    os.makedirs(f'{RES}/values', exist_ok=True)
    with open(f'{RES}/values/colors.xml', 'w') as f:
        f.write('''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#1A1D1B</color>
</resources>
''')
    print('icons built')

if __name__ == '__main__':
    main(sys.argv[1])
