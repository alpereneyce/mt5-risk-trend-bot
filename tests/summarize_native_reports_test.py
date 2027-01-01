import copy
import importlib.util
import pathlib
import unittest
spec=importlib.util.spec_from_file_location("summary",pathlib.Path(__file__).resolve().parents[1]/"tools"/"summarize_native_reports.py")
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
# Synthetic JSON fixture; never treat this as native evidence.
BASE={"symbol":"EURUSD","period":"H4","model":4,"from":"2025.05.28","to":"2026.12.30","report_exists":True,
      "report_verified":True,"readiness_checks":{"demo_account":True},"launch":{"exit_code":0,"evidence":{"categories":{"generated_tick_fallback_seen":False,"log_evidence_incomplete":False}}},
      "report_validation":{"matched_report":True,"model_confirmed":True,"sha256":"a"*64,"history_quality_percent":100,"total_trades":40,
       "performance":{"summary_available":True,"metrics":{"net_profit_usd":-100,"return_pct":-1,"equity_drawdown_relative_pct":3,"profit_factor":0.7}}}}
class Tests(unittest.TestCase):
    def test_verified(self):
        self.assertIn("| Verified | 40 | 100.00 | -100.00 | -1.0000 | 3.00 | 0.70 |",m.summarize([BASE]))
    def test_not_comparable(self):
        for field in ("generated_tick_fallback_seen","log_evidence_incomplete"):
            v=copy.deepcopy(BASE);v["launch"]["evidence"]["categories"][field]=True
            self.assertIn("Not verified",m.summarize([v]))
            self.assertNotIn("-100",m.summarize([v]))
        v=copy.deepcopy(BASE);v["report_verification"]=True;v["report_verified"]=False
        self.assertNotIn("-100",m.summarize([v]))
    def test_duplicate(self):
        with self.assertRaises(ValueError):m.summarize([BASE,BASE])
if __name__=="__main__":unittest.main()
