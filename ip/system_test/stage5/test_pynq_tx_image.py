"""PC check of pynq_tx_image.py without a board:  python test_pynq_tx_image.py"""
import numpy as np

import pynq_tx_image as t


class Buf(np.ndarray):
    physical_address = 0x10000000
    def flush(self): pass
    def invalidate(self): pass


def alloc(shape, dtype):
    b = np.zeros(shape, dtype).view(Buf)
    Buf.physical_address += 0x100000
    b.physical_address = Buf.physical_address
    return b


class Regs:
    """Fake DMA registers: always halted and idle, records writes."""
    def __init__(self): self.w = []
    def write(self, off, v): self.w.append((off, v))
    def read(self, off): return 3 if off in (0x04, 0x34) else 0


# packets: header layout and the file comes back in order
data = bytes(range(256)) * 9                      # 2304 bytes -> 3 packets
ps = t.make_packets(data)
assert len(ps) == 3 and all(len(p[:24]) == 24 and p[:2] == b"\x08\x00" for p in ps)
assert b"".join(p[28:] for p in ps) == data
assert [int.from_bytes(p[24:26], "little") for p in ps] == [0, 1, 2] and int.from_bytes(ps[0][26:28], "little") == 3
assert max(len(p) for p in ps) <= 24 + 4 + t.CHUNK

# side_ch words -> I,Q: header dropped, iq1 dropped, trailing zeros dropped
iq = np.array([[1, -2], [3, 4], [0, 0], [5, 0], [0, 0], [0, 0]], np.int16)
words = np.concatenate([np.array([7], np.uint64), np.hstack([iq, np.zeros_like(iq)]).reshape(-1).view(np.uint64)])
assert np.array_equal(t.sidech_iq(words), iq[:4])

# SG descriptors: S2MM of 4001 words needs 2 descriptors in a ring, MM2S gets SOF/EOF, tail = last descriptor
r = Regs()
d = t.SgDma(r, True, 8 * 4096, alloc)
d.start(4001 * 8)
D = d.d.reshape(-1, 16)
assert D[0, 6] == t.SgDma.MAXLEN and D[1, 6] == 4001 * 8 - t.SgDma.MAXLEN
assert D[0, 0] == d.d.physical_address + 64 and D[1, 0] == d.d.physical_address
assert D[1, 2] == d.buf.physical_address + t.SgDma.MAXLEN
assert r.w == [(0x30, 0), (0x38, d.d.physical_address), (0x30, 1), (0x40, d.d.physical_address + 64)]
D[0, 7], D[1, 7] = 0x80000000 | 16376, 0x80000000 | 15632
assert d.wait() == 32008
m = t.SgDma(Regs(), False, 8192, alloc)
m.start(1056)
assert m.d[6] == 1056 | (1 << 27) | (1 << 26)

# ---- pynq_rx_iq.py ----
import struct
import pynq_rx_iq as r

# sample word layout = rx_intf adc_data: [15:0] I, [31:16] Q, [63:32] 0
w = r.iq_to_words(np.array([[0x0B7F, -2]], np.int16)).view(np.uint64)
assert w[0] == 0xFFFE0B7F

# segments: cut after the last zero sample, nothing lost
iq = np.ones((14, 2), np.int16); iq[3] = 0; iq[7] = 0
segs = list(r.segments(iq, 6))
assert [len(s) for s in segs] == [4, 4, 6] and np.array_equal(np.concatenate(segs), iq)

# S2MM slots -> frames: a frame spanning 2 descriptors is joined at RXEOF, stops at the first incomplete descriptor
s = r.Slots(Regs(), True, 4 * r.Slots.MAXLEN, alloc)
s.start(4 * r.Slots.MAXLEN)
s.buf[:3] = [1, 2, 3]; s.buf[4096:4098] = [4, 5]; s.buf[8192] = 6
s.d[7], s.d[16 + 7], s.d[32 + 7] = (1 << 31) | 3, (1 << 31) | (1 << 26) | 2, (1 << 31) | (1 << 26) | 1
assert r.frames(s) == [bytes([1, 2, 3, 4, 5]), bytes([6])]

# a TX packet comes back as its chunk: MPDU = PSDU + FCS (last byte replaced by rx_intf's flag)
p = t.make_packets(bytes(range(200)))[0]
mpdu = p + b"\x11\x22\x33\x81"
assert r.chunk_of(mpdu, len(mpdu)) == (0, 1, bytes(range(200)))
assert r.chunk_of(b"\x00" * 40, 40) is None
print("all checks passed")
