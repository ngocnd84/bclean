# Ảnh mẫu cho iPhone ảo: 4 bộ ảnh trùng, 4 bộ ảnh chụp liên tiếp gần giống, 10 ảnh khác (PNG nhỏ, sau đó sips phóng to + đổi JPEG)
import os, random, struct, zlib

def png(path, w, h, pixel):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            raw.extend(pixel(x, y))
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b""))

os.makedirs("samples", exist_ok=True)
W, H = 320, 240
random.seed(3)
palettes = [((255, 183, 77), (66, 165, 245)), ((129, 199, 132), (38, 50, 56)), ((240, 98, 146), (255, 241, 118)),
            ((77, 208, 225), (94, 53, 177)), ((255, 138, 101), (46, 125, 50)), ((161, 136, 127), (255, 255, 255))]

def scene(seed, shift=0):
    rnd = random.Random(seed)
    a, b = palettes[seed % len(palettes)]
    cx, cy, r = rnd.randint(80, 240), rnd.randint(60, 180), rnd.randint(30, 70)
    def px(x, y):
        if (x - cx - shift) ** 2 + (y - cy) ** 2 < r * r:
            return (250, 250, 250)
        t = y / H
        return tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3))
    return px

n = 0
for s in range(4):                      # ảnh trùng: 3 bản giống hệt
    png(f"samples/dup{s}_a.png", W, H, scene(s))
    for k in "bc":
        open(f"samples/dup{s}_{k}.png", "wb").write(open(f"samples/dup{s}_a.png", "rb").read())
for s in range(4, 8):                   # ảnh liên tiếp: lệch nhẹ vị trí
    for k, sh in enumerate((0, 6, 12)):
        png(f"samples/burst{s}_{k}.png", W, H, scene(s, sh))
for s in range(8, 18):                  # ảnh khác nhau
    png(f"samples/uniq{s}.png", W, H, scene(s * 7 + 1))
print(len(os.listdir("samples")), "samples")
