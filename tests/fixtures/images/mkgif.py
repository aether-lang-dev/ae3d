# Writes GIF test fixtures by hand (a plain LZW encoder): the variants
# ae3d.picture's GIF decoder is held to stb_image on. MIT.
import struct, sys, random

def lzw(indices, min_size):
    clear = 1 << min_size; end = clear + 1
    size = min_size + 1; nxt = end + 1
    table = {bytes([i]): i for i in range(clear)}
    out, bitbuf, nbits = bytearray(), 0, 0
    def emit(code):
        nonlocal bitbuf, nbits
        bitbuf |= code << nbits; nbits += size
        while nbits >= 8:
            out.append(bitbuf & 255); bitbuf >>= 8; nbits -= 8
    emit(clear)
    w = b''
    for i in indices:
        c = bytes([i]); wc = w + c
        if wc in table: w = wc; continue
        emit(table[w])
        if nxt < 4096:
            table[wc] = nxt; nxt += 1
            if nxt > (1 << size) and size < 12: size += 1
        else:
            emit(clear); table = {bytes([k]): k for k in range(clear)}
            size = min_size + 1; nxt = end + 1
        w = c
    if w: emit(table[w])
    emit(end)
    if nbits: out.append(bitbuf & 255)
    blocks = bytearray()
    for k in range(0, len(out), 255):
        chunk = out[k:k+255]; blocks.append(len(chunk)); blocks += chunk
    blocks.append(0)
    return bytes([min_size]) + bytes(blocks)

def table(n, seed):
    r = random.Random(seed)
    return [(r.randrange(256), r.randrange(256), r.randrange(256)) for _ in range(n)]

def pal_bytes(p, bits):
    p = p + [(0, 0, 0)] * ((2 << bits) - len(p))
    return b''.join(bytes(c) for c in p)

def interlace_order(h):
    rows = list(range(0, h, 8)) + list(range(4, h, 8)) + list(range(2, h, 4)) + list(range(1, h, 2))
    return rows

def gif(path, W, H, gbits=None, gpal=None, bg=0, frames=()):
    b = bytearray(b'GIF89a') + struct.pack('<HH', W, H)
    flags = 0
    if gpal is not None: flags = 0x80 | (gbits << 4) | gbits
    b += bytes([flags, bg, 0])
    if gpal is not None: b += pal_bytes(gpal, gbits)
    for f in frames:
        if 'transparent' in f:
            b += bytes([0x21, 0xF9, 4, 1]) + struct.pack('<H', 0) + bytes([f['transparent'], 0])
        if f.get('comment'):
            b += bytes([0x21, 0xFE, 5]) + b'hello' + b'\x00'
        x, y, w, h = f['rect']
        lf = 0
        if f.get('interlace'): lf |= 0x40
        if 'lpal' in f: lf |= 0x80 | f['lbits']
        b += b'\x2c' + struct.pack('<HHHH', x, y, w, h) + bytes([lf])
        if 'lpal' in f: b += pal_bytes(f['lpal'], f['lbits'])
        px = f['pixels']  # rows top first
        rows = interlace_order(h) if f.get('interlace') else range(h)
        idx = [px[r][c] for r in rows for c in range(w)]
        b += lzw(idx, max(2, f.get('min', 8)))
    b += b'\x3b'
    open(path, 'wb').write(bytes(b))

def pattern(w, h, n, seed):
    r = random.Random(seed)
    return [[(x * 7 + y * 3 + r.randrange(3)) % n for x in range(w)] for y in range(h)]

gif('gif_global.gif', 16, 12, 2, table(8, 1), frames=[dict(rect=(0, 0, 16, 12), pixels=pattern(16, 12, 8, 2), min=3)])
gif('gif_local.gif', 20, 10, frames=[dict(rect=(0, 0, 20, 10), lpal=table(16, 3), lbits=3, pixels=pattern(20, 10, 16, 4), min=4)])
gif('gif_interlaced.gif', 13, 19, 7, table(256, 5), frames=[dict(rect=(0, 0, 13, 19), interlace=True, pixels=pattern(13, 19, 256, 6), min=8)])
gif('gif_transparent.gif', 9, 9, 2, table(8, 7), frames=[dict(rect=(0, 0, 9, 9), transparent=3, comment=True, pixels=pattern(9, 9, 8, 8), min=3)])
gif('gif_bg_partial.gif', 24, 16, 3, table(16, 9), bg=5, frames=[dict(rect=(4, 3, 10, 7), pixels=pattern(10, 7, 16, 10), min=4)])
gif('gif_big_codes.gif', 96, 96, 7, table(256, 11), frames=[dict(rect=(0, 0, 96, 96), pixels=[[random.Random(y * 1000 + x).randrange(256) for x in range(96)] for y in range(96)], min=8)])
