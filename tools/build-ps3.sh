#!/usr/bin/env bash
# Standalone PS3 build of the tested OpenScreamer PPU configuration.
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
export PS3DEV="${PS3DEV:-/usr/local/ps3dev}"
export PSL1GHT="${PSL1GHT:-$PS3DEV}"
export PATH="$PS3DEV/bin:$PS3DEV/ppu/bin:$PATH"

cc="${PS3_CC:-$PS3DEV/ppu/bin/powerpc64-ps3-elf-gcc}"
ld="${PS3_LD:-$PS3DEV/ppu/bin/powerpc64-ps3-elf-ld}"
rsxkit="${RSXKIT_ROOT:-$root/third_party/rsxkit}"
# Resolve input paths before changing directory.
rsxkit="$(cd -- "$rsxkit" && pwd)"
rsxlib="${RSXKIT_LIB:-$rsxkit/build/librsxkit.a}"
rsxlib="$(realpath -m "$rsxlib")"
build="${PS3_BUILD_DIR:-$root/build-ps3-public}"
mkdir -p "$build"
build="$(cd -- "$build" && pwd)"

for f in "$cc" "$ld"; do
    test -x "$f" || { echo "Missing PS3 tool: $f" >&2; exit 1; }
done
test -f "$root/cmake/ps3-openscreamer.ld"
test -f "$rsxkit/include/rsxkit/rsxkit.h"
test -f "$PS3DEV/portlibs/ppu/include/SDL2/SDL.h"
test -f "$PS3DEV/portlibs/ppu/lib/libSDL2.a"
if ! test -f "$rsxlib"; then
    make -C "$rsxkit" OUT="$(dirname -- "$rsxlib")" -j"${JOBS:-4}"
fi
test -f "$rsxlib"

# Resolve the SDK's own start/end objects and GCC runtime, no fixed version.
sdk_file() {
    local path
    path="$("$cc" -print-file-name="$1")"
    if ! test -f "$path"; then
        path="$PS3DEV/ppu/powerpc64-ps3-elf/lib/$1"
    fi
    test -f "$path" || { echo "Missing SDK file: $1" >&2; return 1; }
    printf '%s\n' "$(realpath "$path")"
}
crti="$(sdk_file lv2-crti.o)"
crtbegin="$(sdk_file crtbegin.o)"
crt0="$(sdk_file lv2-crt0.o)"
sprx="$(sdk_file lv2-sprx.o)"
crtend="$(sdk_file crtend.o)"
crtn="$(sdk_file lv2-crtn.o)"
libgcc="$(sdk_file libgcc.a)"
gccdir="$(dirname "$libgcc")"
sdkdir="$(dirname "$crt0")"

sources=(
    main.c mesh.c unr.c scene.c drive.c sound.c cdaudio.c
    third_party/decoders.c music.c fmchip.c nuked/opl3.c
    port.c controls.c s2_hooks.c
)
flags=(
    -mcpu=cell -mhard-float -fmodulo-sched
    -ffunction-sections -fdata-sections -O3
    "-I$PS3DEV/ppu/include"
    "-I$PS3DEV/portlibs/ppu/include"
    "-I$PS3DEV/portlibs/ppu/include/SDL2"
    "-I$rsxkit/include" "-I$build"
    -DOPENSCREAMER_PS3=1 -fsigned-char -DOS_OWN_SECTIONS=1 -fno-common
    -DS2_CONVERTED -O3 -DNDEBUG -std=gnu11
    -Wall -Wextra -O2 -fno-math-errno
)

# Both linker-script section globs and object ordering match the tested build.
# Always perform a complete build to avoid mixing objects from earlier tests.
cd "$build"
printf '#define OS_VERSION "v0.9.0"\n' > os_version.h
objects=()
for src in "${sources[@]}"; do
    obj="CMakeFiles/openscreamer.dir/src/$src.obj"
    mkdir -p "$(dirname "$obj")"
    extra=()
    case "$src" in
      third_party/decoders.c) extra=(-w);;
      s2_hooks.c) extra=(-fno-strict-aliasing);;
    esac
    echo "CC $src"
    "$cc" "${flags[@]}" "${extra[@]}" -c "$root/port/src/$src" -o "$obj"
    objects+=("$obj")
done
echo "LINK openscreamer"
# Direct linker invocation avoids the SDK's automatic competing lv2.ld.
# No LTO objects are produced; the original collect2 plugin is not needed.
"$ld" --eh-frame-hdr -m elf64ppc -o openscreamer.new \
    "$crti" "$crtbegin" "$crt0" "$sprx" \
    -L"$PS3DEV/portlibs/ppu/lib" -L"$PS3DEV/ppu/lib" \
    -L"$gccdir" -L"$sdkdir" \
    -T "$root/cmake/ps3-openscreamer.ld" -Map openscreamer.map \
    "${objects[@]}" \
    -lSDL2 -lm -lgcm_sys -lrsx -lsysutil -lrt -llv2 -lio -laudio \
    -lm -lgcm_sys -lrsx -lsysutil -lrt -llv2 -lio -laudio -lgcc \
    --start-group "$rsxlib" -lrsx -lgcm_sys -lio -lsysutil -lrt -llv2 -lm \
    "$PS3DEV/ppu/lib/libsysfs.a" -lsysbase -lc -lrt -llv2 --end-group \
    -lgcc "$crtend" "$crtn"
mv openscreamer.new openscreamer
echo "ELF: $build/openscreamer"
file openscreamer
