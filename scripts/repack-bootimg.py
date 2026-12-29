#!/usr/bin/env python3
"""Pack AOSP boot image header v0 for OnePlus 3 (msm8996) Halium 11."""
import argparse
import hashlib
import struct
from pathlib import Path

PAGE_SIZE = 4096
HEADER_FMT = "<8sIIIIIIIIII16s512s32s1024s"

def pad(data: bytes, page_size: int = PAGE_SIZE) -> bytes:
    rem = len(data) % page_size
    return data if rem == 0 else data + b"\x00" * (page_size - rem)

def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("--kernel", required=True)
    p.add_argument("--ramdisk", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--kernel-addr", type=lambda x: int(x, 0), default=0x80008000)
    p.add_argument("--ramdisk-addr", type=lambda x: int(x, 0), default=0x82200000)
    p.add_argument("--second-addr", type=lambda x: int(x, 0), default=0x80F00000)
    p.add_argument("--tags-addr", type=lambda x: int(x, 0), default=0x82000000)
    p.add_argument("--os-version", type=lambda x: int(x, 0), default=0x16000183)
    p.add_argument(
        "--cmdline",
        default=(
            "androidboot.hardware=qcom user_debug=31 msm_rtb.filter=0x237 "
            "ehci-hcd.park=3 lpm_levels.sleep_disabled=1 cma=32M@0-0xffffffff "
            "firmware_class.path=/vendor/firmware_mnt/image loop.max_part=7 "
            "droidian.lvm.disable quiet loglevel=1 console=ttyMSM0,115200,n8 "
            "androidboot.selinux=permissive ramoops.mem_address=0xac000000 "
            "ramoops.mem_size=0x200000 ramoops.console_size=0x100000 "
            "ramoops.record_size=0x20000 ramoops.pmsg_size=0x80000"
        ),
    )
    args = p.parse_args()

    kernel = Path(args.kernel).read_bytes()
    ramdisk = Path(args.ramdisk).read_bytes()

    h = hashlib.sha1()
    h.update(kernel); h.update(struct.pack("<I", len(kernel)))
    h.update(ramdisk); h.update(struct.pack("<I", len(ramdisk)))
    h.update(b""); h.update(struct.pack("<I", 0))
    boot_id = h.digest() + b"\x00" * 12

    cmdline_bytes = args.cmdline.encode("ascii")
    if len(cmdline_bytes) > 511:
        raise ValueError("cmdline exceeds 511 bytes")

    header = struct.pack(
        HEADER_FMT,
        b"ANDROID!",
        len(kernel), args.kernel_addr,
        len(ramdisk), args.ramdisk_addr,
        0, args.second_addr,
        args.tags_addr, PAGE_SIZE,
        0,  # header_version = 0
        args.os_version,
        b"",  # name
        cmdline_bytes.ljust(512, b"\x00"),
        boot_id,
        b"\x00" * 1024,
    )
    out = pad(header) + pad(kernel) + pad(ramdisk)
    Path(args.output).write_bytes(out)
    print(f"Wrote {args.output} ({len(out)} bytes, sha256={hashlib.sha256(out).hexdigest()})")

if __name__ == "__main__":
    main()
