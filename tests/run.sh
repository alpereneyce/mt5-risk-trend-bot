#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
bin="$tmp/risk-math"
c++ -std=c++17 -Wall -Wextra -Werror -O2 tests/risk_math_test.cpp -o "$bin"
"$bin"
c++ -std=c++17 -Wall -Wextra -Werror -O2 tests/technical_math_test.cpp -o "$tmp/technical"
"$tmp/technical"
c++ -std=c++17 -Wall -Wextra -Werror -O2 tests/extended_math_test.cpp -o "$tmp/extended"
"$tmp/extended"
python3 tests/source_checks.py
python3 tests/translate_ea.py "$tmp/translated_ea.hpp"
c++ -std=c++17 -Wall -Wextra -Wno-unused-parameter -Werror -O2 \
  -I"$tmp" -IMQL5/Experts/RiskTrend tests/ea_scenarios.cpp -o "$tmp/scenarios"
"$tmp/scenarios"

c++ -std=c++17 -Wall -Wextra -Werror -O2 tools/market_replay.cpp -o "$tmp/market-replay"
echo "PASS: offline candle replay utility compiled (not a broker backtest)."

c++ -std=c++17 -Wall -Wextra -Werror -O2 tests/research_replay_test.cpp -o "$tmp/research-test"
"$tmp/research-test"
c++ -std=c++17 -Wall -Wextra -Werror -O2 tools/research_replay.cpp -o "$tmp/research-replay"
python3 tests/walk_forward_test.py
echo "PASS: research replay compiled and chronological selection tested."

c++ -std=c++17 -Wall -Wextra -Werror -O2 tests/session_replay_test.cpp -o "$tmp/session-test"
"$tmp/session-test"
c++ -std=c++17 -Wall -Wextra -Werror -O2 tools/session_replay.cpp -o "$tmp/session-replay"
python3 tests/session_history_test.py
echo "PASS: session-aware replay and prior-year-only selection."

c++ -std=c++17 -Wall -Wextra -Werror -O2 tests/h4_replay_test.cpp -o "$tmp/h4-test"
"$tmp/h4-test"
c++ -std=c++17 -Wall -Wextra -Werror -O2 tools/h4_replay.cpp -o "$tmp/h4-replay"
python3 tests/h4_selection_test.py

python3 tests/verify_mt5_report_test.py

python3 tests/summarize_native_reports_test.py

python3 tests/verify_demo_history_test.py
