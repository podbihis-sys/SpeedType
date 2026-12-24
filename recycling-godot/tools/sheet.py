# Packt die freigestellten Figuren (tools/sprites.tscn) und die Schriftzüge in intro/show.webp und schreibt intro/sheet.json
import json, os, subprocess, sys
from PIL import Image, ImageDraw, ImageFont
src, here = sys.argv[1], os.path.dirname(os.path.abspath(__file__)) + '/../'
SIZE = dict(lkw=300, muell=200, tonne=190, b0=130, b1=130, b2=130, b3=130, flasche=110, dose=110, zeitung=120, glas=110, becher=120, karton=130, press=330, platte=170, ballen0=190, ballen2=150, halle1=280, halle3=300, halle5=340, presse5=230, kuppel=230, wasch=230, robo=230, d5=170, mia=170, p0=170, p3=170, p4=170, heli=230, stapler=190, auto=190, polizei=190)
TEXT = {'hey': ('HEY!', '#ffd02e', 100), 'letsgo': ("LET'S GO!", '#ffffff', 92), 'pick': ('PICK IT UP', '#ffffff', 84), 'sort': ('SORT IT RIGHT', '#ffd02e', 84), 'turn': ('TURN THAT TRASH', '#ffffff', 76), 'gold': ('TO GOLD', '#ffd02e', 112), 'tonight': ('TONIGHT!', '#ffffff', 84), 'build': ('BUILD IT UP', '#ffffff', 84), 'grow': ('WATCH IT GROW', '#ffd02e', 84), 'rec': ('Recycling', '#ffffff', 124), 'chaos': ('Chaos', '#ffd02e', 160), 'herewego': ('HERE WE GO!', '#ffffff', 84), 'oh': ('OH', '#ffffff', 110), 'recycle': ("LET'S RECYCLE!", '#ffd02e', 80)}
pics = {}
for n, h in SIZE.items():
    im = Image.open(f'{src}/{n}.png').convert('RGBA'); im = im.crop(im.getbbox()); k = h / max(im.size); pics[n] = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
for n, (t, c, s) in TEXT.items():
    f = ImageFont.truetype(here + 'fonts/LilitaOne-Regular.ttf', s); o = s // 9; b = f.getbbox(t, stroke_width=o); im = Image.new('RGBA', (b[2] - b[0] + 4, b[3] - b[1] + 4 + s // 12)); d = ImageDraw.Draw(im)
    d.text((2 - b[0], 2 - b[1] + s // 12), t, font=f, fill='#2b1b3d', stroke_width=o, stroke_fill='#2b1b3d'); d.text((2 - b[0], 2 - b[1]), t, font=f, fill=c, stroke_width=o, stroke_fill='#2b1b3d'); pics[n] = im
im = Image.new('RGBA', (440, 440)); d = ImageDraw.Draw(im); d.ellipse((8, 8, 432, 432), fill='#c97a00'); d.ellipse((8, 8, 432, 412), fill='#ffc72e'); d.ellipse((60, 52, 380, 368), fill='#ffb000'); d.ellipse((60, 62, 380, 372), fill='#ffdc5e'); d.ellipse((96, 90, 170, 150), fill='#fff3b8'); pics['muenze'] = im.resize((88, 88), Image.LANCZOS)
W, x, y, row, out = 1024, 0, 0, 0, {}; sheet = Image.new('RGBA', (W, 4096))
for n, im in sorted(pics.items(), key=lambda q: -q[1].height):
    if x + im.width + 4 > W: x, y, row = 0, y + row + 4, 0
    sheet.paste(im, (x, y)); out[n] = [x, y, im.width, im.height]; x += im.width + 4; row = max(row, im.height)
sheet = sheet.crop((0, 0, W, (y + row + 3) // 4 * 4)); sheet.save(here + 'intro/show.webp', quality=86, method=6); json.dump({'size': sheet.size, 'at': out}, open(here + 'intro/sheet.json', 'w')); print(sheet.size, os.path.getsize(here + 'intro/show.webp'))
