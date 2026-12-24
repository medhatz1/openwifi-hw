"""PC check of pynq_tx.py, pynq_rx.py and pynq_common.py without a board:  python test_pynq.py"""
import numpy as np

import pynq_common as c
import pynq_tx as t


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
data = bytes(range(256)) * 9                      # 2304 bytes -> 3 packets of 1024
ps = t.make_packets(data, 1024)
assert len(ps) == 3 and all(len(p[:24]) == 24 and p[:2] == b"\x08\x00" for p in ps)
assert b"".join(p[28:] for p in ps) == data
assert [int.from_bytes(p[24:26], "little") for p in ps] == [0, 1, 2] and int.from_bytes(ps[0][26:28], "little") == 3
assert max(len(p) for p in ps) <= 24 + 4 + 1024
assert len(t.make_packets(data)) == 2              # default chunk = the largest that fits the capture

# packet length in samples: board run 2026-12-08 captured 3095 for a 1052-byte PSDU (+1 trimmed zero sample)
assert t.ht_samples(1052, 7) == 3096
assert t.max_chunk(7) == t.CHUNK == 1395
for m in range(8):                                 # largest chunk fits IQ_LEN - 100; one byte more needs another symbol
    assert t.ht_samples(t.max_chunk(m) + 28, m) <= c.IQ_LEN - 100 < t.ht_samples(t.max_chunk(m) + 29, m)

# side_ch words -> I,Q: header dropped, iq1 dropped, trailing zeros dropped
iq = np.array([[1, -2], [3, 4], [0, 0], [5, 0], [0, 0], [0, 0]], np.int16)
words = np.concatenate([np.array([7], np.uint64), np.hstack([iq, np.zeros_like(iq)]).reshape(-1).view(np.uint64)])
assert np.array_equal(t.sidech_iq(words), iq[:4])

# SG descriptors: S2MM of 4001 words needs 2 descriptors in a ring, MM2S gets SOF/EOF, tail = last descriptor
r = Regs()
d = c.SgDma(r, True, 8 * 4096, alloc)
d.start(4001 * 8)
D = d.d.reshape(-1, 16)
assert D[0, 6] == c.SgDma.MAXLEN and D[1, 6] == 4001 * 8 - c.SgDma.MAXLEN
assert D[0, 0] == d.d.physical_address + 64 and D[1, 0] == d.d.physical_address
assert D[1, 2] == d.buf.physical_address + c.SgDma.MAXLEN
assert r.w == [(0x30, 0), (0x38, d.d.physical_address), (0x30, 1), (0x40, d.d.physical_address + 64)]
D[0, 7], D[1, 7] = 0x80000000 | 16376, 0x80000000 | 15632
assert d.wait() == 32008
m = c.SgDma(Regs(), False, 8192, alloc)
m.start(1056)
assert m.d[6] == 1056 | (1 << 27) | (1 << 26)

# ---- pynq_rx.py ----
import pynq_rx as r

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
assert r.file_ext(b"\x89PNG....") == ".png" and r.file_ext(b"\xff\xd8\xff\xe0") == ".jpg" and r.file_ext(b"abc") == ".bin"

# ---- pynq_common.init_hw: TX and RX run apart, so the tx_intf -> rx_intf loopback must end up off ----
class Mmio:
    def __init__(self): self.regs = {}
    def write(self, off, v): self.regs[off // 4] = v
mm = {a: Mmio() for a in (c.OFDM_TX, c.TX_INTF, c.RX_INTF, c.OFDM_RX, c.XPU, c.SIDE_CH)}
c.init_hw(mm)
assert mm[c.RX_INTF].regs[3] == 0 and mm[c.XPU].regs[8] == 1023 and mm[c.SIDE_CH].regs[12] == c.IQ_LEN

# ---- ow_tx_headless.py (numpy part, no GNU Radio needed) ----
import tempfile
from pathlib import Path
import ow_tx_headless as o

# load: tx_iq.bin = packet, GAP zeros, packet, GAP zeros (pynq_tx.py layout), lengths from packets.csv
d = Path(tempfile.mkdtemp())
p0, p1 = np.array([[100, -5]] * 5, np.int16), np.array([[28189, 7]] * 3, np.int16)
gap = np.zeros((t.GAP, 2), np.int16)
(d / "tx_iq.bin").write_bytes(np.concatenate([p0, gap, p1, gap]).tobytes())
(d / "packets.csv").write_text("index,psdu_bytes,iq_samples\n0,40,5\n1,30,3\n")
got = o.load_packets(d / "tx_iq.bin")
assert len(got) == 2 and np.array_equal(got[0], p0) and np.array_equal(got[1], p1)
(d / "packets.csv").write_text("index,psdu_bytes,iq_samples\n0,40,5\n1,30,4\n")   # from another run
try:
    o.load_packets(d / "tx_iq.bin"); raise AssertionError("mismatch not caught")
except ValueError:
    pass

# bursts stay int16 (UHD sc16): zeros around each packet, board peak 28189 * 0.7 / 32768 = 0.602; scale 2.0 would clip
b = o.make_bursts(got, 0.7, 2, 3)
assert [len(x) for x in b] == [10, 8] and all(x.dtype == np.int16 for x in b)
assert list(b[1][2]) == [round(28189 * 0.7), round(7 * 0.7)] and list(b[0][0]) == [0, 0] and list(b[0][-1]) == [0, 0]
assert abs(max(np.abs(x.astype(np.int32)).max() for x in b) / 32768 - 0.602) < 0.001
try:
    o.make_bursts(got, 2.0, 2, 3); raise AssertionError("clipping not caught")
except ValueError:
    pass

# schedule: one burst every interval, never closer than the burst itself; repeat sends the list again
order, starts = o.schedule([np.zeros(10), np.zeros(30)], 1e-6, 10e6, 2)     # interval 10 samples
assert order == [0, 1, 0, 1] and np.allclose(starts, [0, 1e-6, 4e-6, 5e-6])
tl = o.timeline([np.ones((2, 2), np.int16), 2 * np.ones((3, 2), np.int16)], [0, 1, 0], [0, 4e-7, 1e-6], 10e6)
assert list(tl[:, 0]) == [1, 1, 0, 0, 2, 2, 2, 0, 0, 0, 1, 1] and tl.dtype == np.int16
print("all checks passed")
