"""Skip eager *default* scene shader specializations in the 4.8 Web release.

This affects only the exported copy of the official single-threaded template.
Other builds (including future versions) retain stock behavior. Upstream code:
https://github.com/godotengine/godot/blob/4.8-stable/drivers/gles3/shader_gles3.cpp#L716
https://github.com/godotengine/godot/blob/4.8-stable/drivers/gles3/shader_gles3.h#L185

Equivalent source change inside ShaderGLES3::_initialize_version, immediately
after appending each variant's empty specialization map:

    if (specialization_default_mask == 0x2800220ULL) {
        continue;
    }

_version_bind_shader already builds and caches any missing specialization
on first use. The game's actual warm-up draws still run before the tour.
"""

import hashlib
from pathlib import Path
import sys

STOCK = "ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0"
OPTIMIZED = "d516f227033b6a901c27663ed92692f2ca34838683cbce1196dfb55ec54ad021"


def optimize(folder: Path) -> None:
    wasm = folder / "index.wasm"
    html = folder / "index.html"
    code = bytearray(wasm.read_bytes())
    signature = hashlib.sha256(code).hexdigest()
    if signature == OPTIMIZED:
        return
    if signature != STOCK:
        print("Unrecognized Web template. Keeping stock shader initialization.")
        return

    # Function 1187 in this exact release. Wrap only the default compile,
    # insertion and temporary cleanup in a conditional. Local 7 points at
    # the default mask. Bits 5, 9, 23 and 25 identify scene.glsl defaults.
    guard = bytes.fromhex(
        "20 07 "          # local.get 7
        "29 03 00 "       # i64.load
        "42 a0 84 80 14 " # i64.const 0x2800220
        "52 04 40"        # i64.ne, if (void)
    )
    old_size = len(code)
    code[0xB15DC] = 3  # bounds-check br_if now crosses one extra block
    code[0xB161D:0xB161D] = b"\x0b"  # end before the loop increment
    code[0xB15B2:0xB15B2] = guard
    # Both unsigned LEB128 lengths can grow by 14 without carrying.
    code[0xB1445] += len(code) - old_size  # function body
    code[0x49695] += len(code) - old_size  # code section
    if hashlib.sha256(code).hexdigest() != OPTIMIZED:
        raise ValueError("Unexpected module output. Export left untouched.")

    page = html.read_text()
    entry = f'"index.wasm":{old_size}'
    if page.count(entry) != 1:
        raise ValueError("Unexpected loader size metadata. Export left untouched.")
    wasm.write_bytes(code)
    html.write_text(page.replace(entry, f'"index.wasm":{len(code)}'))
    print("WebGL scene programs will compile on first draw during warm-up.")


if __name__ == "__main__":
    optimize(Path(sys.argv[1]))
