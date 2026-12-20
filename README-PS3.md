# OpenScreamer PS3 — v0.9.0

A native PlayStation 3 port of [OpenScreamer](https://github.com/ItsDanik/openscreamer), focused on Screamer 2. The original OpenScreamer project, its authors and its license are retained. The PS3-specific port uses PSL1GHT and RSXKit.

## Features
- Hardware-accelerated RSX rendering at 640×400 (HIRES).
- Near 60 FPS in the two tracks profiled on real PS3 hardware with TEST115.
- Controller input, cockpit and external views, Championship, and two-player Combat Mode.
- Replay and attract mode; automatic progress saving; sound effects.
- Music playback is not supported in this release. Occasional loading-time hitches may occur.

## Installation
1. Install the release PKG on a homebrew-capable PS3.
2. Copy your own legally obtained Screamer 2 data to `/dev_hdd0/game/SCRM00002/USRDIR/screamer2/`, retaining the original directory layout.
3. Launch OpenScreamer from the XMB.

No original game data are included in this repository. Back up your game data and `USRDIR/openscreamer.s2choice` before updating. Do not remove the previous installation just to update it.

## Building the PS3 ELF
Requirements:
- PS3DEV / PSL1GHT with the PPU GCC toolchain (tested release originally built with GCC 7.2.0).
- PS3 SDL2 portlibs and SDK libraries.
- RSXKit source and its compiled static library (or the tools to compile it, including cgcomp and bin2s).
- Bash, GNU Make and standard Linux tools.

Set the SDK path and build the ELF:
```sh
export PS3DEV=/usr/local/ps3dev
export PSL1GHT="$PS3DEV"
export PATH="$PS3DEV/bin:$PS3DEV/ppu/bin:$PATH"
# If not using the bundled RSXKit source, point to the compatible checkout:
# export RSXKIT_ROOT=/path/to/rsxkit
bash tools/build-ps3.sh
```
The output is `build-ps3-public/openscreamer`. The script uses the PS3-specific linker script, including the state sections required for the game's menu/race transitions. It builds separately from the original CMake target; the original desktop build is unchanged.

## Credits and licenses
- Upstream [OpenScreamer](https://github.com/ItsDanik/openscreamer) and its contributors. See the upstream README and LICENSE.
- RSXKit by ricowp81 and contributors; see its LICENSE and THIRD_PARTY.md.
- PSL1GHT and PS3DEV contributors.
- SDL2 and the other libraries credited in the source tree.

Keep all copyright and license notices with distributed code. Original game content is not part of this port.
