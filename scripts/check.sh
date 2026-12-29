#!/bin/bash
# One command that says whether this project works. Exit 0 green, 1 red, 75 cannot run here.
#   scripts/check.sh          Python model, static detector, forge build and test
#   scripts/check.sh --full   the same plus the mutation oracle, run on a temporary copy
cd "$(dirname "$0")/.." || exit 1
root="$PWD"
export FOUNDRY_FFI=false
cannot() { echo "CANNOT RUN: $1"; echo "fix: $2"; exit 75; }
command -v forge >/dev/null || cannot "forge is not on PATH" "foundryup"
command -v python3 >/dev/null || cannot "python3 is not on PATH" "brew install python"
[ -f lib/forge-std/src/Test.sol ] || cannot "lib/forge-std is missing" "cd '$root' && git submodule update --init --recursive"

failed=()
step() {  # step <name> <command...>
  local name="$1" out; shift
  if out="$("$@" 2>&1)"; then echo "ok   $name"; else echo "FAIL $name"; echo "$out" | tail -30; failed+=("$name"); fi
}
sim() { local o; o="$(python3 -B sim/stableswap_sim.py)" || return 1; echo "$o"; echo "$o" | grep -q 'D_leak=0' && echo "$o" | grep -q 'D_leak=1'; }
# src/ holds one planted bug on purpose, so the detector must report exactly it (and then exits 1).
detector() { local o; o="$(python3 -B detector/roundhound_detector.py src)"; echo "$o"; echo "$o" | grep -q 'summary: 1 HIGH, 0 MEDIUM, 1 OK'; }
mutation() {
  local copy; copy="$(mktemp -d "${TMPDIR:-/tmp}/roundhound-mutation.XXXXXX")" || return 1
  cp -R src test mutation foundry.toml remappings.txt "$copy/" && ln -s "$root/lib" "$copy/lib" || return 1
  (cd "$copy" && bash mutation/run_mutations.sh)  # the script runs forge in the current folder
}

step sim      sim
step detector detector
step build    forge build --offline
step tests    env -u ROUNDHOUND_BUGGY forge test --offline
[ "${1:-}" = "--full" ] && step mutation mutation

if [ ${#failed[@]} -gt 0 ]; then echo "CHECK FAILED: ${failed[*]}"; exit 1; fi
echo "CHECK OK"
