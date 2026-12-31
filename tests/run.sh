#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bin="$(mktemp)"
trap 'rm -f "$bin"' EXIT
c++ -std=c++17 -Wall -Wextra -Werror -O2 tests/risk_math_test.cpp -o "$bin"
"$bin"
python3 tests/source_checks.py
