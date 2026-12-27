#!/usr/bin/env python3
import re
import sys

TOHOST_ADDR = 0x800FFF00

# Matches Spike --log-commits lines, e.g.:
#   core   0: 3 0x80000000 (0x00500e13) x28 0x00000005
#   core   0: 3 0x80000018 (0x0062a023) mem 0x800fff00 0x00000001
#   core   0: 3 0x8000001c (0x0000006f)
SPIKE_LINE_RE = re.compile(
    r"^core\s+\d+:\s+\d+\s+0x([0-9a-fA-F]+)\s+\(0x([0-9a-fA-F]+)\)(.*)$"
)
REG_WRITE_RE = re.compile(r"\bx(\d+)\s+0x([0-9a-fA-F]+)")
MEM_STORE_RE = re.compile(r"\bmem\s+0x([0-9a-fA-F]+)\s+0x([0-9a-fA-F]+)")


def parse_spike_log(path):
    commits = []
    with open(path, "r", encoding="utf-8") as f:
        for line in f:
            m = SPIKE_LINE_RE.match(line.strip())
            if not m:
                continue

            pc = int(m.group(1), 16)
            insn = int(m.group(2), 16)
            rest = m.group(3)

            rd = 0
            wdata = 0
            rm = REG_WRITE_RE.search(rest)
            if rm:
                rd = int(rm.group(1))
                wdata = int(rm.group(2), 16) if rd != 0 else 0

            commits.append((pc, insn, rd, wdata))

            # Stop right after the store to tohost (ignore trailing halt loop)
            mm = MEM_STORE_RE.search(rest)
            if mm and int(mm.group(1), 16) == TOHOST_ADDR:
                break

    return commits


def parse_kytev_log(path):
    # Expected format from Verilator harness (one line per retired instruction):
    #   0x80000000 0x00500e13 28 0x00000005
    # Use rd=0 and wdata=0x00000000 for instructions that do not write a register.
    commits = []
    with open(path, "r", encoding="utf-8") as f:
        for line_no, raw in enumerate(f, start=1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split()
            if len(parts) != 4:
                raise ValueError(f"{path}:{line_no}: expected 4 columns, got: {line}")

            pc = int(parts[0], 16)
            insn = int(parts[1], 16)
            rd = int(parts[2], 10)
            wdata = int(parts[3], 16) if rd != 0 else 0
            commits.append((pc, insn, rd, wdata))

    return commits


def fmt_entry(entry):
    pc, insn, rd, wdata = entry
    return f"PC=0x{pc:08x} INSN=0x{insn:08x} RD=x{rd:<2d} WDATA=0x{wdata:08x}"


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "--dump":
        spike_commits = parse_spike_log(sys.argv[2])
        for i, entry in enumerate(spike_commits, start=1):
            print(f"{i:4d}: {fmt_entry(entry)}")
        print(f"Total golden commits (stopped at tohost): {len(spike_commits)}")
        return 0

    if len(sys.argv) != 3:
        print("Usage:")
        print("  python3 sim/diff_trace.py --dump <spike.log>")
        print("  python3 sim/diff_trace.py <spike.log> <kytev.log>")
        return 2

    spike_commits = parse_spike_log(sys.argv[1])
    kytev_commits = parse_kytev_log(sys.argv[2])

    if not spike_commits:
        print("[FAIL] Spike log contained 0 commits.")
        return 1

    limit = min(len(spike_commits), len(kytev_commits))
    for i in range(limit):
        if spike_commits[i] != kytev_commits[i]:
            print(f"[FAIL] Mismatch at instruction #{i + 1}:")
            print(f"  Spike: {fmt_entry(spike_commits[i])}")
            print(f"  KyteV: {fmt_entry(kytev_commits[i])}")
            return 1

    if len(spike_commits) != len(kytev_commits):
        print(
            f"[FAIL] Commit count mismatch: Spike={len(spike_commits)}, "
            f"KyteV={len(kytev_commits)} (first {limit} instructions matched)."
        )
        return 1

    print(f"[PASS] All {len(spike_commits)} committed instructions match Spike.")
    return 0


if __name__ == "__main__":
    sys.exit(main())