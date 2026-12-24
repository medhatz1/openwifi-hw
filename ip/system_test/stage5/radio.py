"""Runs inside jammy for arq_fast.py: opens the USRP once, then obeys commands on stdin.

    send <dir> <repeat> <interval_ms>    transmit <dir>/tx_iq.bin + packets.csv
    listen <file> <timeout_s>            record once the transmitter's timing is seen
Every command ends with a line '## done <number>'.

Receive is bare UHD (python3-uhd), not GNU Radio: GNU Radio's usrp_source overflowed on the ZC702 at 10 Msps
(board 2026-12-24: 'D' every 1-2 s, 'link dead', a 0.13 s burst took 27 s to come out), while UHD's own C++ recorder
was clean. recv() here is that same C++ path into a 262 k-sample buffer; Python runs ~38 times a second, not per sample.
Transmit stays on GNU Radio (timed bursts, proven clean at 1.2 ms).
"""
import argparse
import signal
import sys
import time
from pathlib import Path

import numpy as np
import uhd as libuhd                    # bare UHD API; 'from gnuradio import uhd' below is gr-uhd, a different module
from gnuradio import gr, uhd

import ow_tx_headless as txh
from rx_trigger import Gate

ap = argparse.ArgumentParser()
ap.add_argument("--addr", required=True)
ap.add_argument("--freq", type=float, default=2437e6)
ap.add_argument("--rate", type=float, default=10e6)
ap.add_argument("--tx-gain", type=float, default=0.9)
ap.add_argument("--rx-gain", type=float, default=0.7)
ap.add_argument("--thresh", type=int, default=500)

CHUNK = 1 << 18                         # samples per recv(): 26 ms at 10 Msps, 1 MB; the gate decides once per chunk


def done(n):
    print("\n## done %d" % n, flush=True)


class Bursts(gr.sync_block):
    """One timed burst per packet (same tags as ow_tx_headless.py)."""

    def __init__(self, bursts, order, starts, lead):
        gr.sync_block.__init__(self, name="bursts", in_sig=None, out_sig=[(np.int16, 2)])
        self.stream = np.concatenate([bursts[k] for k in order])
        self.lens = [len(bursts[k]) for k in order]
        self.offs = np.cumsum([0] + self.lens[:-1])
        self.starts, self.lead, self.i, self.k = starts, lead, 0, 0

    def work(self, input_items, output_items):
        import pmt
        out = output_items[0]
        n = min(len(out), len(self.stream) - self.i)
        if n <= 0:
            return -1
        while self.k < len(self.lens) and self.offs[self.k] < self.i + n:
            at = self.lead + self.starts[self.k]
            tag = self.nitems_written(0) + int(self.offs[self.k]) - self.i
            self.add_item_tag(0, tag, pmt.intern("packet_len"), pmt.from_long(self.lens[self.k]))
            self.add_item_tag(0, tag, pmt.intern("tx_time"),
                              pmt.make_tuple(pmt.from_uint64(int(at)), pmt.from_double(at - int(at))))
            self.k += 1
        out[:n] = self.stream[self.i:self.i + n]
        self.i += n
        return n


def open_rx(a):
    """-> UHD rx_streamer on the same N210 the GNU Radio sink uses (UHD shares one device per process)."""
    u = libuhd.usrp.MultiUSRP("addr=" + a.addr)
    u.set_rx_rate(a.rate)
    u.set_rx_freq(libuhd.types.TuneRequest(a.freq), 0)
    u.set_normalized_rx_gain(a.rx_gain, 0)
    u.set_rx_antenna("TX/RX", 0)
    st = libuhd.usrp.StreamArgs("sc16", "sc8")
    st.channels = [0]
    return u.get_rx_stream(st)


def listen(stream, gate, timeout):
    """Stream into the gate until it is done, or until timeout with nothing saved. Prints 'D' per overflow."""
    buf = np.empty((1, CHUNK), np.int32)             # one 4-byte element per sc16 sample: UHD counts elements
    iq = buf.view(np.int16).reshape(-1, 2)
    md = libuhd.types.RXMetadata()
    cmd = libuhd.types.StreamCMD(libuhd.types.StreamMode.start_cont)
    cmd.stream_now = True
    stream.issue_stream_cmd(cmd)
    t0 = time.time()
    try:
        while not gate.done and (gate.saved or time.time() - t0 < timeout):
            n = stream.recv(buf, md, 1.0)
            if md.error_code == libuhd.types.RXMetadataErrorCode.overflow:
                print("D", end="", flush=True)
            elif md.error_code not in (libuhd.types.RXMetadataErrorCode.none, libuhd.types.RXMetadataErrorCode.timeout):
                print(md.strerror(), flush=True)
            if n:
                gate.feed(iq[:n])
    finally:
        stream.issue_stream_cmd(libuhd.types.StreamCMD(libuhd.types.StreamMode.stop_cont))
        while stream.recv(buf, md, 0.2):             # drain what the USRP had already sent
            pass


def main():
    a = ap.parse_args()
    signal.signal(signal.SIGTERM, signal.default_int_handler)
    snk = uhd.usrp_sink("addr=" + a.addr, uhd.stream_args(cpu_format="sc16", otw_format="sc16", channels=[0]),
                        "packet_len")
    snk.set_samp_rate(a.rate)
    snk.set_center_freq(a.freq, 0)
    snk.set_normalized_gain(a.tx_gain, 0)
    snk.set_antenna("TX/RX", 0)
    rx = open_rx(a)
    done(0)
    for line in iter(sys.stdin.readline, ""):
        word = line.split()
        if not word or word[0] == "quit":
            break
        if word[0] == "listen":
            path, timeout = word[1], float(word[2])
            with open(path, "wb") as f:
                gate = Gate(f, a.thresh, period=int(round(1.2e-3 * a.rate)), pre=100000,
                            idle=int(0.4 * a.rate), limit=int(15e6))
                print("listening", flush=True)
                listen(rx, gate, timeout)
                gate.trim(int(0.02 * a.rate))
            done(gate.saved)
        elif word[0] == "send":
            folder, repeat, interval = Path(word[1]), int(word[2]), float(word[3]) * 1e-3
            bursts = txh.make_bursts(txh.load_packets(folder / "tx_iq.bin"), 0.7, 20, 20)
            order, starts = txh.schedule(bursts, interval, a.rate, repeat)
            src_block = Bursts(bursts, order, starts, lead=0.3)
            tx = gr.top_block()
            tx.connect(src_block, snk)
            snk.set_time_now(uhd.time_spec(0.0))
            t0 = time.time()
            tx.start()
            tx.wait()
            left = t0 + 0.3 + starts[-1] + src_block.lens[-1] / a.rate + 0.2 - time.time()
            if left > 0:
                time.sleep(left)
            tx.stop()
            tx.wait()
            tx.disconnect_all()
            done(len(order))


if __name__ == "__main__":
    main()
