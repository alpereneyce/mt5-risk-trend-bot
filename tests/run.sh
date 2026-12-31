#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
bin="$tmp/risk-math"
c++ -std=c++17 -Wall -Wextra -Werror -O2 tests/risk_math_test.cpp -o "$bin"
"$bin"
python3 tests/source_checks.py
python3 tests/translate_ea.py "$tmp/translated_ea.hpp"
c++ -std=c++17 -Wall -Wextra -Wno-unused-parameter -Werror -O2 \
  -I"$tmp" -IMQL5/Experts/RiskTrend tests/ea_scenarios.cpp -o "$tmp/scenarios"
"$tmp/scenarios"
