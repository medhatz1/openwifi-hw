"""PC check of radio.listen with a fake UHD: replays the board's 2026-12-08 tx_iq.bin as our transmitter would send it
(66 packets x 2, every 1.2 ms, 10 Msps timeline), with noise before/after and one overflow gap in the noise.
Expect: the gate triggers on the train, listen returns, the file cuts back into ~132 packets.
    python test_radio_listen.py <board dir> <data dir>
"""
import io
import sys
import types
from pathlib import Path

import numpy as np

board, data = Path(sys.argv[1]), Path(sys.argv[2])
sys.path.insert(0, str(board))
RATE = 10e6


def fake_modules(timeline):
    """Install fake 'uhd' and 'gnuradio' so radio.py imports on a PC."""
    class Enum:
        none, timeout, overflow, late = "none", "timeout", "overflow", "late"

    class MD:
        error_code = Enum.none

        def strerror(self):
            return self.error_code

    class Cmd:
        def __init__(self, mode):
            self.mode, self.stream_now = mode, False

    class Stream:
        pos, started, cmds = 0, False, []
        gap_at = 2_000_000                       # drop 50 k samples here (inside the leading noise): one overflow

        def issue_stream_cmd(self, c):
            self.cmds.append(c.mode)
            self.started = c.mode == "start"

        def recv(self, buf, md, timeout):
            md.error_code = Enum.timeout
            if not self.started or self.pos >= len(timeline):
                return 0
            n = min(buf.shape[1], len(timeline) - self.pos)
            md.error_code = Enum.none
            if self.pos <= self.gap_at < self.pos + n:
                md.error_code = Enum.overflow
                self.pos += 50_000
                n = min(buf.shape[1], len(timeline) - self.pos)
            buf.view(np.int16).reshape(-1, 2)[:n] = timeline[self.pos:self.pos + n]
            self.pos += n
            return n

    class MultiUSRP:
        def __init__(self, addr):
            self.calls = []

        def __getattr__(self, name):             # set_rx_rate, set_rx_freq, ...: record and accept
            return lambda *a: self.calls.append(name)

        def get_rx_stream(self, st):
            return Stream()

    class StreamArgs:
        def __init__(self, cpu, otw):
            self.cpu, self.otw, self.channels = cpu, otw, []

    uhd = types.ModuleType("uhd")
    uhd.usrp = types.SimpleNamespace(MultiUSRP=MultiUSRP, StreamArgs=StreamArgs)
    uhd.types = types.SimpleNamespace(TuneRequest=lambda f: f, RXMetadata=MD, StreamCMD=Cmd,
                                      StreamMode=types.SimpleNamespace(start_cont="start", stop_cont="stop"),
                                      RXMetadataErrorCode=Enum)
    gr = types.SimpleNamespace(sync_block=type("sync_block", (), {"__init__": lambda self, **k: None}),
                               top_block=object)
    gnuradio = types.ModuleType("gnuradio")
    gnuradio.gr, gnuradio.uhd = gr, types.SimpleNamespace()
    sys.modules.update({"uhd": uhd, "gnuradio": gnuradio, "gnuradio.gr": gr, "gnuradio.uhd": gnuradio.uhd})
    return Stream


# --- build the air timeline: 0.3 s noise, 132 bursts every 1.2 ms, 1 s noise ------------------------------------
import ow_tx_headless as txh                     # noqa: E402 (needs sys.path)
packets = txh.load_packets(data / "tx_iq.bin")
bursts = txh.make_bursts(packets, 0.7, 20, 20)
order, starts = txh.schedule(bursts, 1.2e-3, RATE, 2)
air = txh.timeline(bursts, order, starts, RATE).astype(np.float32) * 0.1        # weak: peak ~2000 counts
rng = np.random.default_rng(1)
lead, tail = int(0.3 * RATE), int(1.0 * RATE)
tl = np.concatenate([np.zeros((lead, 2), np.float32), air, np.zeros((tail, 2), np.float32)])
tl += rng.normal(0, 60, tl.shape).astype(np.float32)                               # noise floor ~60 counts
timeline = np.round(tl).astype(np.int16)
Stream = fake_modules(timeline)

import radio                                      # noqa: E402
from rx_trigger import Gate                       # noqa: E402
import ow_rx_headless as cutter                   # noqa: E402

a = radio.ap.parse_args(["--addr", "fake"])
stream = radio.open_rx(a)
out = open(data / "listen_test.bin", "w+b")
gate = Gate(out, a.thresh, period=int(round(1.2e-3 * RATE)), pre=100000, idle=int(0.4 * RATE), limit=int(15e6))
radio.listen(stream, gate, timeout=5.0)
assert stream.cmds[0] == "start" and stream.cmds[-1] == "stop", stream.cmds
assert gate.saved > 0, "gate never triggered"
assert gate.done, "listen returned before the gate was done"
expect = 100000 + len(air) + int(0.4 * RATE)
assert abs(gate.saved - expect) < 3 * radio.CHUNK, (gate.saved, expect)   # pre, idle, match: each rounds up a chunk
# the saved samples cut back into the packets (what arq_fast.cut_blocks / pynq_rx get)
out.flush(); saved = np.fromfile(out.name, np.int16).reshape(-1, 2)
floor, found = cutter.find_packets(saved, 10.0, 400)
lens = [b - s for s, b in found]
assert len(found) == len(order), (len(found), len(order))
assert min(lens) > 2000 and max(lens) < 4000, (min(lens), max(lens))
# nothing saved when there is no transmitter: a bare noise stream must time out with saved == 0
Stream.pos, Stream.gap_at = len(timeline) - tail, -1
gate2 = Gate(open(data / "listen_test2.bin", "w+b"), a.thresh, period=12000, pre=100000, idle=int(0.4 * RATE), limit=int(15e6))
radio.listen(stream, gate2, timeout=0.5)
assert gate2.saved == 0 and not gate2.done
print("ok: triggered, saved %d samples (expected ~%d), %d packets cut (%d-%d samples), noise-only run saved nothing"
      % (gate.saved, expect, len(found), min(lens), max(lens)))
