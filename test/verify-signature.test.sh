#!/usr/bin/env bash
# Tests verify-signature.sh with the real files of qf 0.15.0 (test/signed/qf) and with files that
# another workflow of ours signed the same way (test/signed/other). No network and no token needed.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$(mktemp -d)"
trap 'rm -rf "$DIR"' EXIT
FAILED=0

# expect <name> <exit status> <text in the output> <version>; checks the files in $DIR
expect() {
  out="$(bash "$ROOT/verify-signature.sh" "$DIR/checksums.txt" "$4" 2>&1)"
  status=$?
  if [ "$status" = "$2" ] && [[ "$out" == *"$3"* ]]; then
    echo "ok   $1"
  else
    echo "FAIL $1 (status $status): $out"
    FAILED=1
  fi
}
files() { cp "$ROOT/test/signed/$1/"checksums.txt* "$DIR/"; }

files qf
expect "the real release" 0 "Signature OK" 0.15.0
expect "an older release passed off as a newer one" 1 "not signed by the release workflow" 0.16.0
expect "a version that only starts the same" 1 "not signed by the release workflow" 0.15.0-rc.1

echo "0000  qf.tar.gz" >> "$DIR/checksums.txt"
expect "a changed checksums.txt" 1 "not the file that was signed" 0.15.0

files qf
cp "$ROOT/test/signed/other/checksums.txt.sig" "$DIR/"
expect "the signature of another file" 1 "not the file that was signed" 0.15.0

files other
expect "signed by another workflow" 1 "not signed by the release workflow" 0.15.0

files qf
rm "$DIR/checksums.txt.sig"
expect "no signature" 1 "can't be read" 0.15.0
files qf
echo "no certificate" > "$DIR/checksums.txt.pem"
expect "a broken certificate" 1 "can't be read" 0.15.0

# A certificate that anyone can make: the right name in it, but not from Sigstore.
files qf
cat > "$DIR/own.cnf" <<'CNF'
[req]
distinguished_name = name
x509_extensions = extensions
prompt = no
[name]
O = sigstore.dev
CN = sigstore-intermediate
[extensions]
subjectAltName = critical,URI:https://github.com/Qualflare/qualflare-cli/.github/workflows/release.yml@refs/tags/v0.15.0
CNF
openssl req -x509 -newkey rsa:2048 -nodes -config "$DIR/own.cnf" -keyout "$DIR/own.key" -out "$DIR/own.pem" -days 1 2> /dev/null
openssl dgst -sha256 -sign "$DIR/own.key" -out "$DIR/own.sig" "$DIR/checksums.txt"
openssl base64 -A -in "$DIR/own.pem" -out "$DIR/checksums.txt.pem"
openssl base64 -A -in "$DIR/own.sig" -out "$DIR/checksums.txt.sig"
expect "a home-made certificate with the right name" 1 "not from Sigstore" 0.15.0

# Without openssl the upload still works, with a warning. bash is called by its full path.
files qf
if out="$(PATH="$DIR" "$BASH" "$ROOT/verify-signature.sh" "$DIR/checksums.txt" 0.15.0 2>&1)" && [[ "$out" == *"openssl was not found"* ]]; then
  echo "ok   no openssl"
else
  echo "FAIL no openssl: $out"
  FAILED=1
fi

exit "$FAILED"
