#!/bin/bash
# Claude Code hook: format and lint the Python file that was just edited.
# Exit code 2 shows the findings (stderr) to Claude.

set -euo pipefail

file=$(uv run --quiet --no-project python -c \
  'import json, sys; print(json.load(sys.stdin)["tool_input"]["file_path"])')

case $file in
  *.py) ;;
  *) exit 0 ;;
esac

# F401 (unused import) is reported but not fixed: Claude often adds an import
# one edit before the code that uses it.
ruff format --quiet --force-exclude "$file" || true # ruff check reports syntax errors
ruff check --quiet --force-exclude --fix --unfixable F401 "$file" >&2 || exit 2
