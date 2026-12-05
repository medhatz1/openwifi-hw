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
print("all checks passed")
