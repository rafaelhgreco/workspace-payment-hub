#!/usr/bin/env bash
# RTK output compression hook — fail-open.
# If rtk is available, compress shell command output; otherwise run the command normally.
set -euo pipefail

if command -v rtk >/dev/null 2>&1; then
  rtk gain "$@"
else
  "$@"
fi
