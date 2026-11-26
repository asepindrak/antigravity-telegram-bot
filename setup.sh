#!/bin/bash
cd "$(dirname "$0")"

# Prefer project virtualenv if present
if [ -x ".venv/bin/python" ]; then
    PY=".venv/bin/python"
elif command -v python3 &>/dev/null; then
    PY="python3"
elif command -v python &>/dev/null; then
    PY="python"
else
    echo "Error: Python 3 is not installed or not in PATH."
    exit 1
fi

"$PY" setup.py "$@"
