# Malt die Schriftzüge und die Münze der Start-Show nach intro/show.webp und schreibt intro/sheet.json
import json, os
from PIL import Image, ImageDraw, ImageFont
here = os.path.dirname(os.path.abspath(__file__)) + '/../'
WORDS = "HEY! LET'S GO! PICK IT UP SORT RIGHT TURN THAT TRASH TO GOLD TONIGHT! BUILD WATCH GROW HERE WE OH RECYCLE!".split()
TEXT = {f'{k}_{w}': (w, c, 84) for w in WORDS for k, c in (('w', '#ffffff'), ('y', '#ffd02e'))} | {'w_Recycling-': ('Recycling-', '#ffffff', 112), 'y_Recycling-': ('Recycling-', '#ffd02e', 112), 'w_Chaos': ('Chaos', '#ffffff', 140), 'y_Chaos': ('Chaos', '#ffd02e', 140), 'w_Recycling': ('Recycling', '#ffffff', 112)}
pics = {}
for n, (t, c, s) in TEXT.items():
    f = ImageFont.truetype(here + 'fonts/LilitaOne-Regular.ttf', s); o = s // 9; b = f.getbbox(t, stroke_width=o); im = Image.new('RGBA', (b[2] - b[0] + 4, b[3] - b[1] + 4 + s // 12)); d = ImageDraw.Draw(im)
    d.text((2 - b[0], 2 - b[1] + s // 12), t, font=f, fill='#2b1b3d', stroke_width=o, stroke_fill='#2b1b3d'); d.text((2 - b[0], 2 - b[1]), t, font=f, fill=c, stroke_width=o, stroke_fill='#2b1b3d'); pics[n] = im
im = Image.new('RGBA', (440, 440)); d = ImageDraw.Draw(im); d.ellipse((8, 8, 432, 432), fill='#c97a00'); d.ellipse((8, 8, 432, 412), fill='#ffc72e'); d.ellipse((60, 52, 380, 368), fill='#ffb000'); d.ellipse((60, 62, 380, 372), fill='#ffdc5e'); d.ellipse((96, 90, 170, 150), fill='#fff3b8'); pics['muenze'] = im.resize((88, 88), Image.LANCZOS)
W, x, y, row, out = 1024, 0, 0, 0, {}; sheet = Image.new('RGBA', (W, 4096))
for n, im in sorted(pics.items(), key=lambda q: -q[1].height):
    if x + im.width + 4 > W: x, y, row = 0, y + row + 4, 0
    sheet.paste(im, (x, y)); out[n] = [x, y, im.width, im.height]; x += im.width + 4; row = max(row, im.height)
sheet = sheet.crop((0, 0, W, (y + row + 3) // 4 * 4)); sheet.save(here + 'intro/show.webp', quality=86, method=6); json.dump({'size': sheet.size, 'at': out}, open(here + 'intro/sheet.json', 'w')); print(sheet.size, os.path.getsize(here + 'intro/show.webp'))
