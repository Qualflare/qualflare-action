#!/usr/bin/env bash
# Checks a downloaded release archive against the release's checksums.txt.
# Usage: verify-checksum.sh <archive> <checksums.txt>
set -euo pipefail

ARCHIVE="$1"
CHECKSUMS="$2"
NAME="$(basename "$ARCHIVE")"

EXPECTED="$(tr -d '\r' < "$CHECKSUMS" | awk -v name="$NAME" '$2 == name { print $1 }')"
if [ -z "$EXPECTED" ]; then
  echo "::error::${NAME} is not listed in the release's checksums.txt, so it cannot be verified. qf was not installed."
  exit 1
fi

# Linux and Windows runners have sha256sum; macOS always has shasum.
if command -v sha256sum > /dev/null; then
  ACTUAL="$(sha256sum < "$ARCHIVE")"
elif command -v shasum > /dev/null; then
  ACTUAL="$(shasum -a 256 < "$ARCHIVE")"
else
  echo "::error::Neither sha256sum nor shasum was found, so ${NAME} cannot be verified. qf was not installed."
  exit 1
fi
ACTUAL="${ACTUAL%% *}"

if [ "$ACTUAL" != "$EXPECTED" ]; then
  echo "::error::The SHA-256 of ${NAME} does not match the release's checksums.txt (expected ${EXPECTED}, got ${ACTUAL}). qf was not installed. Re-run the job; if it fails again, report it at https://github.com/Qualflare/qualflare-action/issues"
  exit 1
fi
echo "Checksum OK: ${NAME}"
