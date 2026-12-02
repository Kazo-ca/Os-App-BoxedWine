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

# Both run in the Kazo of the host, so both pin the same Kazo OS (question 326 A): move them
# together, Os-x86 first, then this repository's two submodules.
version_of() {
  sed -n 's:.*<KazoOsVersion>\(.*\)</KazoOsVersion>.*:\1:p' "$1/wasm2/KazoOs/build/Versions.props"
}
ours="$(version_of external/KazoOs)"
theirs="$(version_of "$submodule/external/KazoOs")"
if [[ -z "$ours" || -z "$theirs" ]]; then
  echo "::error::Kazo OS version not found (ours '$ours', Os-x86's '$theirs'). Run: git submodule update --init --recursive"
  exit 1
fi
ours_commit="$(git -C external/KazoOs rev-parse HEAD)"
theirs_commit="$(git -C "$submodule/external/KazoOs" rev-parse HEAD)"
if [[ "$ours" != "$theirs" || "$ours_commit" != "$theirs_commit" ]]; then
  echo "::error::external/KazoOs is Kazo OS $ours ($ours_commit) but Os-x86 pins $theirs ($theirs_commit): move both to the same tag."
  exit 1
fi
echo "Os-x86 submodule: $(git -C "$submodule" rev-parse --short HEAD), clean, same Kazo OS $ours ($ours_commit)."
