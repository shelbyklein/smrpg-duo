#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
mkdir -p tools/headless/out

SNES9X_SRCS=(
  third_party/snes9x/apu/apu.cpp
  third_party/snes9x/apu/bapu/dsp/sdsp.cpp
  third_party/snes9x/apu/bapu/smp/smp.cpp
  third_party/snes9x/apu/bapu/smp/smp_state.cpp
  third_party/snes9x/bsx.cpp
  third_party/snes9x/c4.cpp
  third_party/snes9x/c4emu.cpp
  third_party/snes9x/cheats.cpp
  third_party/snes9x/cheats2.cpp
  third_party/snes9x/clip.cpp
  third_party/snes9x/conffile.cpp
  third_party/snes9x/controls.cpp
  third_party/snes9x/cpu.cpp
  third_party/snes9x/cpuexec.cpp
  third_party/snes9x/cpuops.cpp
  third_party/snes9x/crosshairs.cpp
  third_party/snes9x/dma.cpp
  third_party/snes9x/dsp.cpp
  third_party/snes9x/dsp1.cpp
  third_party/snes9x/dsp2.cpp
  third_party/snes9x/dsp3.cpp
  third_party/snes9x/dsp4.cpp
  third_party/snes9x/fxinst.cpp
  third_party/snes9x/fxemu.cpp
  third_party/snes9x/gfx.cpp
  third_party/snes9x/globals.cpp
  third_party/snes9x/memmap.cpp
  third_party/snes9x/obc1.cpp
  third_party/snes9x/msu1.cpp
  third_party/snes9x/ppu.cpp
  third_party/snes9x/stream.cpp
  third_party/snes9x/sa1.cpp
  third_party/snes9x/sa1cpu.cpp
  third_party/snes9x/screenshot.cpp
  third_party/snes9x/sdd1.cpp
  third_party/snes9x/sdd1emu.cpp
  third_party/snes9x/seta.cpp
  third_party/snes9x/seta010.cpp
  third_party/snes9x/seta011.cpp
  third_party/snes9x/seta018.cpp
  third_party/snes9x/snapshot.cpp
  third_party/snes9x/snes9x.cpp
  third_party/snes9x/spc7110.cpp
  third_party/snes9x/srtc.cpp
  third_party/snes9x/tile.cpp
  third_party/snes9x/tileimpl-n1x1.cpp
  third_party/snes9x/tileimpl-n2x1.cpp
  third_party/snes9x/tileimpl-h2x1.cpp
  third_party/snes9x/sha256.cpp
  third_party/snes9x/bml.cpp
  third_party/snes9x/movie.cpp
  third_party/snes9x/fscompat.cpp
)

clang++ -std=c++17 -O2 -w \
  -DRIGHTSHIFT_IS_SAR -D__LIBRETRO__ -DALLOW_CPU_OVERCLOCK -DHAVE_STDINT_H -DHAVE_STRINGS_H \
  -Ithird_party/snes9x -Ithird_party/snes9x/apu -Ithird_party/snes9x/apu/bapu \
  -Ithird_party/stb -Icore \
  "${SNES9X_SRCS[@]}" \
  core/smrpg_engine.cpp \
  tools/headless/main.cpp \
  -lz -o tools/headless/smrpg-headless

echo "Built tools/headless/smrpg-headless"
