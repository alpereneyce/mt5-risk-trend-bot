"""Minimal syntax adapter for C++ scenarios, NOT an MQL5 compiler.

Leaves executable EA statements unchanged except MQL string concatenation
and dynamic-array declarations. No indicator or trade logic reimplemented.
"""
from pathlib import Path
import sys, re
p = Path(__file__).resolve().parents[1] / 'MQL5/Experts/RiskTrend/RiskTrend.mq5'
s = p.read_text()
s = re.sub(r'^#property.*$|^#include <Trade/Trade\.mqh>.*$|^input group.*$', '', s, flags=re.M)
s = re.sub(r'^input\s+', '', s, flags=re.M)
s = s.replace('Market markets[];', 'std::vector<Market> markets;').replace('string names[];', 'std::vector<string> names;')
s, n = re.subn(r'(string panel=)("(?:[^"\\]|\\.)*")\+', r'\1string(\2)+', s, count=1)
assert n == 1, "Expected MQL string concatenation adaptation changed"
Path(sys.argv[1]).write_text(s)
