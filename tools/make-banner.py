import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
out, font_path, art1, art2, sub = sys.argv[1:6]
W, H = 1280, 640
S = 2  # dibujar al doble y reducir (bordes suaves)
img = Image.new("RGB", (W*S, H*S), "black")
d = ImageDraw.Draw(img)
red = (217, 18, 32)
# marco exterior
d.rounded_rectangle([18*S, 18*S, (W-18)*S, (H-18)*S], radius=26*S, outline="white", width=int(3*S))
# arte a la derecha, enmarcado
def framed(path, box, r=18):
    x0, y0, x1, y1 = [v*S for v in box]
    im = Image.open(path).convert("RGB")
    bw, bh = x1-x0, y1-y0
    sc = max(bw/im.width, bh/im.height)
    im = im.resize((int(im.width*sc)+1, int(im.height*sc)+1), Image.LANCZOS)
    l = (im.width-bw)//2; t = (im.height-bh)//2
    im = im.crop((l, t, l+bw, t+bh))
    m = Image.new("L", (bw, bh), 0); ImageDraw.Draw(m).rounded_rectangle([0,0,bw-1,bh-1], radius=r*S, fill=255)
    img.paste(im, (x0, y0), m)
    d.rounded_rectangle([x0, y0, x1, y1], radius=r*S, outline="white", width=int(2.5*S))
framed(art2, (700, 62, 930, 578))
framed(art1, (954, 62, 1218, 578))
# logo rojo en cursiva, girado
f = ImageFont.truetype(font_path, 104*S)
txt = "SeventySeven"
tw = int(d.textlength(txt, font=f)); th = 190*S
layer = Image.new("RGBA", (tw+60*S, th), (0,0,0,0))
ld = ImageDraw.Draw(layer)
ld.text((30*S, 10*S), txt, font=f, fill=red, stroke_width=int(1.2*S), stroke_fill=red)
layer = layer.rotate(6, resample=Image.BICUBIC, expand=True)
img.paste(layer, (36*S, 170*S), layer)
# textos finos
try:
    thin = ImageFont.truetype("/System/Library/Fonts/HelveticaNeue.ttc", 30*S, index=7)
    small = ImageFont.truetype("/System/Library/Fonts/HelveticaNeue.ttc", 19*S, index=7)
except Exception:
    thin = small = ImageFont.load_default()
d.text((70*S, 410*S), sub, font=thin, fill="white")
d.text((70*S, 456*S), "Windows games, tuned by hand for Apple Silicon Macs", font=small, fill=(255,255,255,150))
d.text((70*S, 540*S), "FOR M1 TO M4  ·  LGPL-2.1", font=small, fill=(150,150,150))
img = img.resize((W, H), Image.LANCZOS)
img.save(out, optimize=True)
