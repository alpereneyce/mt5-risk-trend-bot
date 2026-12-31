import importlib.util
import json
import pathlib
import unittest

spec = importlib.util.spec_from_file_location("session", pathlib.Path(__file__).resolve().parents[1] / "tools/session_walk_forward.py")
s = importlib.util.module_from_spec(spec)
spec.loader.exec_module(s)

class SessionTests(unittest.TestCase):
    def raw(self, timestamps):
        q = dict(open=[10,None,12],high=[11,None,11],low=[9,None,9],close=[10,None,10])
        return json.dumps({"chart":{"result":[{"meta":{"symbol":"X","dataGranularity":"1h"},"timestamp":timestamps,"indicators":{"quote":[q]}}]}}).encode()
    def test_quarantine(self):
        rows, m = s.clean(self.raw([10000,13600,20000]), "X", "1h", 10000, 30000)
        self.assertEqual(len(rows),1)
        self.assertEqual(m["null_rows"],1)
        self.assertEqual(m["invalid_ohlc_rows"],1)
    def test_duplicate(self):
        with self.assertRaises(ValueError):
            s.clean(self.raw([10000,10000,20000]),"X","1h",0,30000)
    def test_end_exclusive(self):
        rows,m=s.clean(self.raw([10000,13600,20000]),"X","1h",0,21000)
        self.assertEqual(m["outside_rows"],1)
    def test_holdout_does_not_select(self):
        train=[dict(asset=a, candidate="a",period="train2025",cost_per_side=".0015",trades="10",net_R="2",max_realized_dd_R="3") for a in s.SYMBOLS]
        holdout=[dict(r,period="holdout2026",net_R="-900") for r in train]
        self.assertEqual(s.select(train+holdout),"a")
        train[0]["net_R"]="-1"
        self.assertIsNone(s.select(train+holdout))
    def test_incomplete_universe(self):
        with self.assertRaises(ValueError):
            s.select([dict(asset="AAPL",candidate="x",period="train2025",cost_per_side=".0015",trades="40",net_R="1",max_realized_dd_R="1")])
if __name__=="__main__":
    unittest.main()
