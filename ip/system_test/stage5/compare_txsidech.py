"""Check that side_ch delivered the TX samples it taps: every sample, in order, exactly once.

Reads the files tb_stage5_txsidech.v writes into stage5/sim/ and prints a PASS/FAIL report per side_ch source.
  python compare_txsidech.py [sim_dir]
"""
import sys
from pathlib import Path

SIM = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent / "sim"


def read_words(path):
    """side_ch DMA words: '<16 hex digits> <tlast>' per line -> list of 64-bit ints."""
    return [int(l.split()[0], 16) for l in path.read_text().split("\n") if l.strip()]


def read_iq(path):
    """reference files: one 32-bit {Q,I} hex word per line."""
    return [int(l, 16) for l in path.read_text().split() if l]


def find(hay, needle):
    """index of the first place needle[0:] starts in hay, or -1."""
    if not needle:
        return -1
    for i in range(len(hay) - len(needle) + 1):
        if hay[i] == needle[0] and hay[i:i + len(needle)] == needle:
            return i
    return -1


def first_diff(a, b):
    for i, (x, y) in enumerate(zip(a, b)):
        if x != y:
            return i
    return min(len(a), len(b))


def check(src, ref_name):
    words = read_words(SIM / f"sidech_src{src}.txt")
    ref = read_iq(SIM / f"{ref_name}_src{src}.txt")
    if not words:
        print(f"  side_ch delivered nothing -> FAIL")
        return False
    tsf, samples = words[0], [w & 0xFFFFFFFF for w in words[1:]]   # word 0 = TSF header, iq0 in the low 32 bits
    # source 2 keeps sending zeros after the packet (tx_intf pads with 0): compare the packet part only
    while samples and samples[-1] == 0:
        samples.pop()
    while ref and ref[-1] == 0:
        ref.pop()
    print(f"  side_ch words: {len(words)} (1 header TSF=0x{tsf:x} + {len(words) - 1} samples), non-zero span {len(samples)}")
    print(f"  reference ({ref_name}): {len(ref)} samples")
    start = find(ref, samples[:64]) if len(samples) >= 64 else find(ref, samples)
    if start < 0:
        print("  first 64 side_ch samples are not found in the reference -> FAIL")
        return False
    n = min(len(samples), len(ref) - start)
    d = first_diff(samples[:n], ref[start:start + n])
    ok = d == n and len(samples) == len(ref) - start
    print(f"  aligned at reference sample {start}; equal for {d} of {n} samples; "
          f"lengths side_ch {len(samples)} vs reference {len(ref) - start}")
    if d < n:
        print(f"  first difference at sample {d}: side_ch 0x{samples[d]:08x} vs reference 0x{ref[start + d]:08x}")
    print("  -> PASS" if ok else "  -> FAIL")
    return ok


def main():
    results = {}
    # source 1 records every openofdm_tx valid cycle, also while tx_intf holds it, so it repeats samples: compare to ref_tx_valid, not ref_tx_xfer
    for src, refs in ((1, ("ref_tx_valid",)), (2, ("ref_txintf",))):
        if not (SIM / f"sidech_src{src}.txt").exists():
            continue
        for ref in refs:
            print(f"side_ch source {src} vs {ref}:")
            results[(src, ref)] = check(src, ref)
    if not results:
        sys.exit(f"no sidech_src*.txt in {SIM}")
    sys.exit(0 if all(results.values()) else 1)


if __name__ == "__main__":
    main()
