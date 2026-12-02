#!/usr/bin/env bash
# The contracts of Os-x86 (OsX86.Interface, Ix86) come from the submodule external/Os-x86
# (question 320). It is never modified from this repository, and the Kazo OS it pins in its own
# submodule must not be newer than the one this repository pins: BoxedWine and Os-x86 run in the
# same Kazo.
set -euo pipefail

submodule="external/Os-x86"
interface="$submodule/src/OsX86.Interface/OsX86.Interface.csproj"
if [[ ! -f "$interface" ]]; then
  echo "::error::$interface not found. Run: git submodule update --init --recursive"
  exit 1
fi

if [[ -n "$(git -C "$submodule" status --porcelain --ignore-submodules=dirty)" ]]; then
  echo "::error::$submodule has local changes. Os-x86 is not modified from this repository."
  git -C "$submodule" status --short
  exit 1
fi

# Both run in the Kazo of the host: the Kazo OS that Os-x86 is built against must not be newer than
# this repository's, and must have the same major version (the SDK of a minor release still runs
# the apps of an older one). Question 326: equal versions once Os-x86 moves to the same tag.
version_of() {
  sed -n 's:.*<KazoOsVersion>\(.*\)</KazoOsVersion>.*:\1:p' "$1/wasm2/KazoOs/build/Versions.props"
}
ours="$(version_of external/KazoOs)"
theirs="$(version_of "$submodule/external/KazoOs")"
if [[ -z "$ours" || -z "$theirs" ]]; then
  echo "::error::Kazo OS version not found (ours '$ours', Os-x86's '$theirs'). Run: git submodule update --init --recursive"
  exit 1
fi
if [[ "${ours%%.*}" != "${theirs%%.*}" ]]; then
  echo "::error::Os-x86 is built against Kazo OS $theirs, another major version than this repository's $ours."
  exit 1
fi
if [[ "$(printf '%s\n%s\n' "$theirs" "$ours" | sort -V | tail -n 1)" != "$ours" ]]; then
  echo "::error::Os-x86 is built against Kazo OS $theirs, newer than this repository's $ours: move external/KazoOs to v$theirs."
  exit 1
fi
if [[ "$ours" != "$theirs" ]]; then
  echo "::warning::Os-x86 is built against Kazo OS $theirs, older than this repository's $ours (question 326)."
fi
echo "Os-x86 submodule: $(git -C "$submodule" rev-parse --short HEAD), clean, Kazo OS $theirs (this repository: $ours)."
