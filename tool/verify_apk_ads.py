#!/usr/bin/env python3
"""
Verification tool to ensure no live AdMob ad units enter test APK/AAB builds.
Checks:
1. No kernel_blob.bin (ensures strictly --release build, never debug).
2. Scans all files in APK (libapp.so, classes.dex, assets, etc.) for ca-app-pub-<16 digits>/<10 digits>.
3. For mode=test: fails if ANY live publisher unit (0000000000000000/) is found.
4. Prints a detailed Markdown report table.
"""

import sys
import os
import re
import zipfile

LIVE_PUB = b"0000000000000000"
TEST_PUB = b"3940256099942544"
UNIT_REGEX = re.compile(rb"ca-app-pub-(\d{16})/(\d{10})")


def verify_apk(apk_path, mode="test"):
    if not os.path.exists(apk_path):
        print(f"ERROR: File not found: {apk_path}", file=sys.stderr)
        return False, f"File not found: {apk_path}"

    rows = []
    total_test = 0
    total_live = 0
    total_other = 0
    has_kernel_blob = False

    with zipfile.ZipFile(apk_path, "r") as z:
        for entry in z.infolist():
            name = entry.filename
            if "kernel_blob.bin" in name:
                has_kernel_blob = True

            data = z.read(entry)
            matches = UNIT_REGEX.findall(data)
            direct_live = data.count(LIVE_PUB + b"/")

            if matches or direct_live > 0 or "kernel_blob.bin" in name:
                test_count = sum(1 for pub, _ in matches if pub == TEST_PUB)
                live_count = max(sum(1 for pub, _ in matches if pub == LIVE_PUB), direct_live)
                other_count = len(matches) - (test_count + (sum(1 for pub, _ in matches if pub == LIVE_PUB)))

                total_test += test_count
                total_live += live_count
                total_other += other_count

                status = "OK"
                if mode == "test" and live_count > 0:
                    status = "VIOLATION (Live units found!)"
                elif has_kernel_blob and "kernel_blob.bin" in name:
                    status = "VIOLATION (Debug build!)"

                rows.append((name, test_count, live_count, other_count, status))

    # Build report
    report_lines = []
    report_lines.append(f"### Ad Unit Security Audit Report: `{os.path.basename(apk_path)}`")
    report_lines.append(f"- **Target Mode**: `{mode}`")
    report_lines.append(f"- **APK Path**: `{apk_path}`")
    report_lines.append(f"- **Kernel Blob (Debug Artifact)**: `{'DETECTED (FAIL)' if has_kernel_blob else 'CLEAN (Release)'}`")
    report_lines.append("")
    report_lines.append("| File Entry in APK | Test Units | Live Units | Other Units | Status |")
    report_lines.append("| :--- | :---: | :---: | :---: | :--- |")

    if not rows:
        report_lines.append("| *(no ad units found)* | 0 | 0 | 0 | CLEAN |")
    else:
        for name, tc, lc, oc, st in rows:
            report_lines.append(f"| `{name}` | {tc} | {lc} | {oc} | **{st}** |")

    report_lines.append("")
    report_lines.append(f"**Totals**: Test Units: **{total_test}**, Live Units: **{total_live}**, Other Units: **{total_other}**")

    report_text = "\n".join(report_lines)
    print(report_text)

    # Verification decision
    passed = True
    fail_reasons = []

    if has_kernel_blob:
        passed = False
        fail_reasons.append("APK contains kernel_blob.bin: it is a DEBUG build, not a RELEASE build.")

    if mode == "test":
        if total_live > 0:
            passed = False
            fail_reasons.append(f"Found {total_live} LIVE ad unit(s) in test build! Zero live units allowed.")
    elif mode == "live":
        if total_live == 0:
            passed = False
            fail_reasons.append("No LIVE ad units found in live build!")

    if passed:
        print("\n>>> VERIFICATION RESULT: PASSED <<<")
    else:
        print("\n>>> VERIFICATION RESULT: FAILED <<<", file=sys.stderr)
        for r in fail_reasons:
            print(f"  - {r}", file=sys.stderr)

    return passed, report_text


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python verify_apk_ads.py <path-to-apk> [--mode test|live]")
        sys.exit(2)

    apk = sys.argv[1]
    mode = "test"
    if len(sys.argv) >= 4 and sys.argv[2] == "--mode":
        mode = sys.argv[3]
    elif len(sys.argv) >= 3 and not sys.argv[2].startswith("--"):
        mode = sys.argv[2]

    passed, _ = verify_apk(apk, mode=mode)
    sys.exit(0 if passed else 1)
