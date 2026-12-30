#!/usr/bin/env bash
# Puts a short report of the launch on the summary page of the run and, when asked, on the
# pull request. The results are already uploaded, so nothing here may fail the job.
#
# Reads LAUNCH, QF_PROJECT, QF_TOKEN, SUMMARY, COMMENT, COMMENT_NAME and GITHUB_TOKEN.
set -uo pipefail

if [ -z "${LAUNCH:-}" ] || [ "$LAUNCH" = "0" ]; then
  echo "No report: the upload returned no launch number."
  exit 0
fi

HELP="$(qf "$QF_PROJECT" launch summary --help 2>/dev/null)"
if [[ "$HELP" != *--github-comment* ]]; then
  if [ "${COMMENT:-}" = "true" ]; then
    echo "::warning title=Qualflare::No comment on the pull request: it needs qf 0.12.0 or later. Raise the version input, or remove it."
  else
    echo "No report on the summary page: it needs qf 0.12.0 or later."
  fi
  exit 0
fi

args=()
if [ "${COMMENT:-}" = "true" ]; then
  args+=(--github-comment)
  if [ -n "${COMMENT_NAME:-}" ]; then args+=("--comment-name=$COMMENT_NAME"); fi
fi

# "${args[@]+...}" because bash 3.2, on macOS, takes an empty array for an unset variable.
if ! REPORT="$(qf "$QF_PROJECT" launch summary "$LAUNCH" ${args[@]+"${args[@]}"})"; then
  echo "::warning title=Qualflare::The results are uploaded, but the report of launch $LAUNCH could not be made. The lines above say why."
  exit 0
fi

if [ "${SUMMARY:-}" = "true" ] && [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  printf '%s\n' "$REPORT" >> "$GITHUB_STEP_SUMMARY" || true
fi
exit 0
