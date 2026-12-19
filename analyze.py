"""Recalculate the archived power and switching summaries with Python 3.9+."""

import argparse
import csv
import hashlib
import io
import re
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DATA = ROOT / "data"
CORES = ("DES", "AES-256", "ASCON")
VARIANTS = ("Golden", "T500", "T2300", "T2600", "DoS")
RECORD = re.compile(
    r"\(T0 (\d+)\) \(T1 (\d+)\) \(TX (\d+)\) \(TZ (\d+)\) \(TB (\d+)\) \(TC (\d+)\)"
)


def verify_inputs(folder):
    expected = {f"{c}_{v}.{ext}" for c in CORES for v in VARIANTS
                for ext in ("power.txt", "saif")}
    with (folder / "manifest.csv").open(encoding="utf-8", newline="") as stream:
        for entry in csv.DictReader(stream):
            name = entry["file"]
            if name not in expected:
                raise ValueError(f"Unexpected or duplicate entry: {name}")
            expected.remove(name)
            content = (folder / name).read_bytes().replace(b"\r\n", b"\n")
            if hashlib.sha256(content).hexdigest() != entry["sha256_lf"]:
                raise ValueError(f"Input differs from manifest: {name}")
    if expected:
        raise ValueError(f"Missing entries: {sorted(expected)}")


def power(text):
    """Read the report summary. Use total power as printed, including rounding."""
    def field(name):
        match = re.search(r"^\|\s*" + re.escape(name) + r"\s*\|\s*([^|\n]+)\|", text, re.M)
        if not match:
            raise ValueError(f"Missing report field: {name}")
        return match[1].strip()

    version = re.search(r"Tool Version\s*:\s*Vivado v\.?([\d.]+)", text)
    device = re.search(r"\| Device\s*:\s*(\S+)", text)
    matched = re.fullmatch(r"(\d+)%\s+\((\d+)/(\d+)\)", field("Design Nets Matched"))
    if not (version and device and matched):
        raise ValueError("Unexpected report header or net coverage")
    return {
        "dynamic_w": Decimal(field("Dynamic (W)")),
        "static_w": Decimal(field("Device Static (W)")),
        "total_w": Decimal(field("Total On-Chip Power (W)")),
        "vivado": version[1],
        "device": device[1],
        "confidence": field("Confidence Level"),
        "matched_pct": int(matched[1]),
        "matched_nets": int(matched[2]),
        "design_nets": int(matched[3]),
        "ambient_c": Decimal(field("Ambient Temp (C)")),
        "junction_c": Decimal(field("Junction Temperature (C)")),
        "theta_ja_c_per_w": Decimal(field("ThetaJA (C/W)")),
    }


def switching(text):
    """Parse this archive's single-line XSim records, counting every hierarchy."""
    duration = re.search(r"\(DURATION\s+(\d+)\)", text)
    if not duration or not re.search(r"\(TIMESCALE\s+1\s+ps\)", text):
        raise ValueError("Expected a duration with a 1 ps timescale")
    ps = int(duration[1])
    if ps <= 0:
        raise ValueError("Nonpositive capture duration")
    records = toggling = tc_sum = tz_any = tz_full = 0
    for match in RECORD.finditer(text):
        t0, t1, tx, tz, tb, tc = map(int, match.groups())
        if tb or t0 + t1 + tx + tz != ps:
            raise ValueError("Record time budget differs from the capture duration")
        records += 1
        toggling += tc > 0
        tc_sum += tc
        tz_any += tz > 0
        tz_full += tz == ps
    if not records or any(records != len(re.findall(r"\(" + k + r"\s", text))
                          for k in ("T0", "TC", "TZ")):
        raise ValueError("Unrecognized or incomplete switching records")
    return {
        "duration_ps": ps, "records": records, "toggling": toggling,
        "tc": tc_sum, "tz_positive": tz_any, "tz_full": tz_full,
        "tc_per_us": (Decimal(tc_sum) * 1_000_000 / ps).quantize(
            Decimal("0.001"), rounding=ROUND_HALF_UP),
    }


def deviation(value, reference):
    if reference <= 0:
        raise ValueError("A positive reference is required")
    return (value - reference) * 100 / reference


def percent(value):
    return value.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)


def analyze(folder=DATA):
    verify_inputs(folder)
    for core in CORES:
        for variant in VARIANTS:
            prefix = f"{core}_{variant}"
            watts = power((folder / f"{prefix}.power.txt").read_text(encoding="utf-8"))
            events = switching((folder / f"{prefix}.saif").read_text(encoding="utf-8"))
            if variant == "Golden":
                base, baseline = watts, events
            if watts["device"] != base["device"] or watts["vivado"] != base["vivado"]:
                raise ValueError(f"Device or tool mismatch within {core}")
            dyn = deviation(watts["dynamic_w"], base["dynamic_w"])
            total = deviation(watts["total_w"], base["total_w"])
            yield {
                "core": core, "variant": variant,
                "scope": ("reference" if variant == "Golden" else
                          "paper" if variant in ("T500", "T2300") else "supplement"),
                "dynamic_npd_pct": percent(dyn), "total_npd_pct": percent(total),
                "delta_tc": events["tc"] - baseline["tc"],
                "delta_tz_positive": events["tz_positive"] - baseline["tz_positive"],
                "same_duration": events["duration_ps"] == baseline["duration_ps"],
                "abs_dynamic_gt_5pct": abs(dyn) > 5,
                **watts, **events,
            }


def csv_text(rows):
    stream = io.StringIO(newline="")
    writer = csv.DictWriter(stream, fieldnames=rows[0].keys(), lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    return stream.getvalue()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="compare with results.csv")
    mode.add_argument("--write", action="store_true", help="regenerate results.csv")
    args = parser.parse_args()
    rows = list(analyze())
    output = ROOT / "results.csv"
    computed = csv_text(rows)
    if args.write:
        output.write_bytes(computed.encode("utf-8"))
    elif args.check and computed != output.read_text(encoding="utf-8"):
        parser.error("results.csv differs from the recalculated data")
    print("Core     Variant     Dynamic      Total    Delta TC   Same duration")
    for row in rows:
        if row["scope"] == "paper":
            print(f"{row['core']:<9}{row['variant']:<9}{row['dynamic_npd_pct']:+9.2f}%"
                  f"{row['total_npd_pct']:+10.2f}%{row['delta_tc']:+12,d}"
                  f"   {row['same_duration']}")
    if args.check:
        print(f"Verified 30 inputs, {len(rows)} designs and {sum(r['records'] for r in rows):,} records.")


if __name__ == "__main__":
    main()
