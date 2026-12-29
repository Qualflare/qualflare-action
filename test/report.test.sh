#!/usr/bin/env bash
# Tests report.sh with a stand-in for qf that writes down how it was called.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir "$TMP/bin"
cat > "$TMP/bin/qf" <<'QF'
#!/usr/bin/env bash
if [ "${*: -1}" = "--help" ]; then
  [ "$FAKE_QF" = "old" ] && echo "Get launch details" || echo "      --github-comment   Also write a comment"
  exit 0
fi
printf '[%s]' "$@" >> "$CALLS"
[ "$FAKE_QF" = "broken" ] && { echo "ERR no access" >&2; exit 4; }
echo '**Qualflare: 3 tests passed**'
QF
chmod +x "$TMP/bin/qf"

FAILED=0
# check <name> <wanted call> <wanted summary> <wanted output> VAR=value...
check() {
  local name="$1" call="$2" summary="$3" output="$4" got
  shift 4
  : > "$TMP/calls"
  : > "$TMP/summary"
  got="$(env PATH="$TMP/bin:$PATH" CALLS="$TMP/calls" GITHUB_STEP_SUMMARY="$TMP/summary" \
    FAKE_QF=new QF_PROJECT=myapp LAUNCH=12 SUMMARY=true COMMENT=false COMMENT_NAME= "$@" bash "$ROOT/report.sh" 2>&1)"
  local code=$?
  if [ "$code" != "0" ] || [ "$(cat "$TMP/calls")" != "$call" ] || [ "$(cat "$TMP/summary")" != "$summary" ] || [[ "$got" != *"$output"* ]]; then
    echo "FAILED: $name (exit $code)"
    echo "  call:    $(cat "$TMP/calls")"
    echo "  summary: $(cat "$TMP/summary")"
    echo "  output:  $got"
    FAILED=1
  else
    echo "ok: $name"
  fi
}

BASE='[myapp][launch][summary][12]'
REPORT='**Qualflare: 3 tests passed**'
check "summary only" "$BASE" "$REPORT" ""
check "comment and summary" "${BASE}[--github-comment]" "$REPORT" "" COMMENT=true
check "comment only" "${BASE}[--github-comment]" "" "" COMMENT=true SUMMARY=false
# shellcheck disable=SC2016 # the name must arrive unexpanded
check "a name with spaces and quotes stays one argument" "${BASE}[--github-comment][--comment-name=a \"b\" \$(c)]" "$REPORT" "" COMMENT=true 'COMMENT_NAME=a "b" $(c)'
check "a name that looks like a flag stays a name" "${BASE}[--github-comment][--comment-name=--help]" "$REPORT" "" COMMENT=true COMMENT_NAME=--help
check "no launch number" "" "" "no launch number" LAUNCH=
check "launch 0" "" "" "no launch number" LAUNCH=0
check "an older qf, summary only: no warning" "" "" "No report on the summary page" FAKE_QF=old
check "an older qf, comment asked for: a warning" "" "" "::warning title=Qualflare::No comment" FAKE_QF=old COMMENT=true
check "qf fails: a warning, never a failed job" "$BASE" "" "::warning title=Qualflare::The results are uploaded" FAKE_QF=broken
exit $FAILED
