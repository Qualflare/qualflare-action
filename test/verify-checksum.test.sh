#!/usr/bin/env bash
# Tests verify-checksum.sh with local files. No network and no token needed.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$(mktemp -d)"
trap 'rm -rf "$DIR"' EXIT
FAILED=0

# expect <name> <exit status> <text in the output> <checksums file content>
expect() {
  printf '%s' "$4" > "$DIR/checksums.txt"
  out="$(bash "$ROOT/verify-checksum.sh" "$DIR/qf.tar.gz" "$DIR/checksums.txt" 2>&1)"
  status=$?
  if [ "$status" = "$2" ] && [[ "$out" == *"$3"* ]]; then
    echo "ok   $1"
  else
    echo "FAIL $1 (status $status): $out"
    FAILED=1
  fi
}

# SHA-256 of the five bytes "hello".
printf 'hello' > "$DIR/qf.tar.gz"
GOOD=2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824
BAD=0000000000000000000000000000000000000000000000000000000000000000

expect "matching checksum" 0 "Checksum OK" "$BAD  other.tar.gz
$GOOD  qf.tar.gz
"
expect "windows line endings" 0 "Checksum OK" "$GOOD  qf.tar.gz"$'\r\n'
expect "different checksum" 1 "does not match" "$BAD  qf.tar.gz
"
expect "archive not listed" 1 "not listed" "$GOOD  qf.tar.gz.sbom.json
"
expect "empty checksums file" 1 "not listed" ""

exit "$FAILED"
