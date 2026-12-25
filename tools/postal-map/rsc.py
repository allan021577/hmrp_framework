# Minimal RSC7 texture dictionary reader/patcher (legacy gen8 YTD, version 13)
import struct, zlib

def size_from_flags(f):
    s = (((f >> 27) & 1) << 0) + (((f >> 26) & 1) << 1) + (((f >> 25) & 1) << 2) + (((f >> 24) & 1) << 3) \
        + (((f >> 17) & 0x7F) << 4) + (((f >> 11) & 0x3F) << 5) + (((f >> 7) & 0xF) << 6) \
        + (((f >> 5) & 0x3) << 7) + (((f >> 4) & 1) << 8)
    return (0x200 << (f & 0xF)) * s

class Ytd:
    def __init__(self, path):
        raw = open(path, 'rb').read()
        self.magic, self.version, self.sysf, self.gfxf = struct.unpack_from('<4sIII', raw, 0)
        assert self.magic == b'RSC7', self.magic
        data = zlib.decompress(raw[16:], -15)
        self.vsize, self.psize = size_from_flags(self.sysf), size_from_flags(self.gfxf)
        assert len(data) == self.vsize + self.psize, (len(data), self.vsize, self.psize)
        self.v = bytearray(data[:self.vsize]); self.p = bytearray(data[self.vsize:])
        self.textures = self._parse()

    def vptr(self, p):
        assert (p >> 28) == 5, hex(p); return p & 0x0FFFFFFF
    def pptr(self, p):
        assert (p >> 28) == 6, hex(p); return p & 0x0FFFFFFF

    def _parse(self):
        v = self.v
        tp, tc = struct.unpack_from('<QH', v, 0x30)
        out = []
        for i in range(tc):
            to = self.vptr(struct.unpack_from('<Q', v, self.vptr(tp) + 8 * i)[0])
            namep = struct.unpack_from('<Q', v, to + 0x28)[0]
            no = self.vptr(namep); name = v[no:v.index(0, no)].decode()
            w, h, d, stride, fmt = struct.unpack_from('<HHHHI', v, to + 0x50)
            levels = v[to + 0x5D]
            dp = self.pptr(struct.unpack_from('<Q', v, to + 0x70)[0])
            out.append({'name': name, 'w': w, 'h': h, 'stride': stride, 'fmt': fmt, 'levels': levels, 'data': dp, 'off': to})
        return out

    def fmt_name(self, t):
        f = t['fmt']
        return struct.pack('<I', f).decode('latin1') if f > 0xFF else str(f)

    def level_size(self, t, lvl):
        w, h = max(1, t['w'] >> lvl), max(1, t['h'] >> lvl)
        n = self.fmt_name(t)
        if n == 'DXT1': return max(1, (w + 3) // 4) * max(1, (h + 3) // 4) * 8
        if n in ('DXT3', 'DXT5', 'ATI2'): return max(1, (w + 3) // 4) * max(1, (h + 3) // 4) * 16
        if n == '21': return w * h * 4           # A8R8G8B8
        raise ValueError(n)

    def level_bytes(self, t, lvl):
        o = t['data'] + sum(self.level_size(t, i) for i in range(lvl))
        return self.p[o:o + self.level_size(t, lvl)]

    def set_level(self, t, lvl, blob):
        o = t['data'] + sum(self.level_size(t, i) for i in range(lvl))
        assert len(blob) == self.level_size(t, lvl)
        self.p[o:o + len(blob)] = blob

    def save(self, path):
        comp = zlib.compressobj(9, zlib.DEFLATED, -15)
        body = comp.compress(bytes(self.v) + bytes(self.p)) + comp.flush()
        open(path, 'wb').write(struct.pack('<4sIII', self.magic, self.version, self.sysf, self.gfxf) + body)
