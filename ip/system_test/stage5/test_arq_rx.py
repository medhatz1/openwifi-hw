"""PC check of arq_fast.run_rx's reply loop with a fake radio/FPGA/arq: the RX must repeat its reply while it hears
nothing, save the file when all chunks are in, and stop after the final reply window.
    python test_arq_rx.py <board dir> <tmp dir>
"""
import sys
import time
import types
from pathlib import Path

board, tmp = Path(sys.argv[1]), Path(sys.argv[2])
sys.path.insert(0, str(board))
arq = types.ModuleType("arq")
arq.WORK, arq.JAMMY, arq.MAGIC = tmp / "work", "/opt/jammy", "ARQ"
arq.fpga_dir, arq.mount_jammy, arq.write_subset = (lambda: tmp), (lambda: None), (lambda *a: None)
arq.reply_text = lambda total, have: "ARQ %d missing %s" % (total, sorted(set(range(total)) - set(have)))
arq.parse_reply = lambda good, total: None
sys.modules["arq"] = arq
import arq_fast  # noqa: E402

arq.WORK.mkdir(parents=True, exist_ok=True)


class Radio:
    calls = []

    def call(self, *w):
        self.calls.append(w)
        time.sleep(min(float(w[2]), 0.15) if w[0] == "listen" else 0.02)   # a real listen blocks for its timeout
        return 10000 if w[0] == "listen" else 1


class Fpga:
    def __init__(self, script):
        self.script, self.made = script, []

    def decode(self, path, enough):
        return self.script.pop(0) if self.script else {}

    def make(self, data, mcs, out_dir):
        self.made.append(data.rstrip())
        return 1


heard = [{0: (0, 2, b"AA")},       # first half of the file
         {},                       # nothing: the TX missed our reply, so we must say it again
         {1: (1, 2, b"BB")}]       # second half: file complete
a = types.SimpleNamespace(wait=1.0, reply_timeout=0.1, turnaround=0.0)
radio, fpga = Radio(), Fpga(heard)
t0 = time.time()
ok = arq_fast.run_rx(a, radio, fpga)
took = time.time() - t0
sends = [c for c in radio.calls if c[0] == "send"]
assert ok, "run_rx did not report the file as saved"
assert (tmp / "received.bin").read_bytes() == b"AABB"
assert fpga.made[0] == b"ARQ 2 missing [1]" and fpga.made[1] == b"ARQ 2 missing [1]", fpga.made[:2]
assert fpga.made[2] == b"ARQ 2 missing []", fpga.made[2]
assert len(sends) >= 4 and all(c[2] == arq_fast.MIN_PACKETS for c in sends), sends
assert len(sends) <= took / a.reply_timeout + 5, len(sends)       # repeats are rate-limited to one per reply_timeout
assert 15 < took < 17, took            # after the file is saved it stays reply_timeout + 15 s, repeating the final reply
print("ok: %d replies sent (repeated after silence), file saved, finished in %.2f s" % (len(sends), took))
