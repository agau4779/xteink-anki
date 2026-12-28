#!/usr/bin/env bash
set -euo pipefail

# Usage: [CROSSPOINT_VERSION=1.4.1] build.sh [x4|x4c|all] [source_dir]
#   x4   Xteink X4 (ESP32-C3)
#   x4c  Xteink X4 Classic (ESP32-S3), CrossPoint 2.1.0 only
#   all  every device of the selected CrossPoint version (default)

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="$(cd "${script_dir}/.." && pwd)"
export CROSSPOINT_VERSION="${CROSSPOINT_VERSION:-2.1.0}"

device="all"
case "${1:-}" in
  x4|x4c|all)
    device="$1"
    shift
    ;;
esac

if [[ "${CROSSPOINT_VERSION}" == "1.4.1" ]]; then
  if [[ "${device}" == "x4c" ]]; then
    printf 'CrossPoint 1.4.1 does not support the X4 Classic.\n' >&2
    exit 1
  fi
  devices=(x4)
elif [[ "${device}" == "all" ]]; then
  devices=(x4 x4c)
else
  devices=("${device}")
fi

# Resolve PlatformIO even when not on PATH (common: ~/.platformio/penv).
platformio_command=()
if command -v pio >/dev/null 2>&1; then
  platformio_command=(pio)
elif command -v platformio >/dev/null 2>&1; then
  platformio_command=(platformio)
elif [[ -x "${HOME}/.platformio/penv/bin/pio" ]]; then
  platformio_command=("${HOME}/.platformio/penv/bin/pio")
elif [[ -x "${HOME}/.platformio/penv/bin/platformio" ]]; then
  platformio_command=("${HOME}/.platformio/penv/bin/platformio")
else
  printf 'PlatformIO/pioarduino was not found in PATH or ~/.platformio/penv/bin.\n' >&2
  exit 1
fi

if [[ $# -gt 0 ]]; then
  prepare_output="$("${script_dir}/prepare.sh" "$1")"
else
  prepare_output="$("${script_dir}/prepare.sh")"
fi
source_dir="$(printf '%s\n' "${prepare_output}" | tail -n 1)"

# UI_12 (small/large) and UI_18 (native medium) must both carry DE/Greek/romanization.
for font_header in \
  "${source_dir}/lib/EpdFont/builtinFonts/ubuntu_12_regular.h" \
  "${source_dir}/lib/EpdFont/builtinFonts/ubuntu_18_regular.h"
do
  for required_glyph in U+00DF U+00E4 U+037E U+0387 U+03B1 U+03C9 U+1F00 U+1E53; do
    if ! grep -Fq "${required_glyph}" "${font_header}"; then
      printf 'Required Anki font glyph %s is missing from %s\n' \
        "${required_glyph}" "${font_header}" >&2
      exit 1
    fi
  done
done

# app0/app1 in CrossPoint's partitions.csv
readonly APP_SLOT_BYTES=6553600
# Same pin as CrossPoint 2.1.0 CI; see pioarduino/platform-espressif32#529.
readonly PIOARDUINO_CORE="6.1.19"

for target in "${devices[@]}"; do
  case "${target}" in
    x4) environment="gh_release" ;;
    x4c) environment="x4c-gh_release" ;;
  esac
  if [[ "${CROSSPOINT_VERSION}" == "1.4.1" ]]; then
    output_file="${repo_dir}/dist/crosspoint-1.4.1-xteink-anki.bin"
  else
    output_file="${repo_dir}/dist/crosspoint-${CROSSPOINT_VERSION}-xteink-anki-${target}.bin"
  fi

  if ! "${platformio_command[@]}" run --project-dir "${source_dir}" -e "${environment}"; then
    penv="${PLATFORMIO_CORE_DIR:-${HOME}/.platformio}/penv"
    core_version="$("${penv}/bin/pio" --version 2>/dev/null | awk '{print $NF}' || true)"
    if [[ "${target}" == "x4" && -n "${core_version}" && "${core_version}" != "${PIOARDUINO_CORE}" ]]; then
      # The X4 build runs a nested pio from this penv; a newer core replaces SCons mid-build.
      printf '\nThe build failed with pioarduino core %s in %s; CrossPoint %s needs %s.\n' \
        "${core_version}" "${penv}" "${CROSSPOINT_VERSION}" "${PIOARDUINO_CORE}" >&2
      printf 'If the error is "No module named SCons.Tool.FortranCommon", pin it and run this script again:\n' >&2
      printf '  uv pip install --python "%s/bin/python" "pioarduino==%s"\n' "${penv}" "${PIOARDUINO_CORE}" >&2
    fi
    exit 1
  fi
  firmware="${source_dir}/.pio/build/${environment}/firmware.bin"

  size="$(wc -c < "${firmware}" | tr -d ' ')"
  if (( size > APP_SLOT_BYTES )); then
    printf '%s firmware is %s bytes; the app partition holds %s\n' "${target}" "${size}" "${APP_SLOT_BYTES}" >&2
    exit 1
  fi
  # CrossPoint 2.x refuses images whose board tag names another device.
  if [[ "${CROSSPOINT_VERSION}" != "1.4.1" ]] && ! LC_ALL=C grep -aFq "CROSSPOINT-BOARD-V1:${target};" "${firmware}"; then
    printf 'Board tag for %s is missing from %s\n' "${target}" "${firmware}" >&2
    exit 1
  fi

  install -m 0644 "${firmware}" "${output_file}"
  printf 'Firmware: %s (%s bytes)\n' "${output_file}" "${size}"
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "${output_file}"
  fi
done
