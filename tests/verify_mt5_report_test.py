import importlib.util
import pathlib
import tempfile
import unittest
spec=importlib.util.spec_from_file_location("verify_mt5_report",pathlib.Path(__file__).resolve().parents[1]/"tools"/"verify_mt5_report.py")
v=importlib.util.module_from_spec(spec);spec.loader.exec_module(v)
# A synthetic fixture only. Never create a fake native test report or publish this fixture as evidence.
BASE="""<html><table><tr><td>Expert:</td><td>RiskTrend</td></tr>
<tr><td>Symbol:</td><td>EURUSD</td></tr>
<tr><td>Period:</td><td>H4 (2025.01.01 - 2026.12.30)</td></tr>
<tr><td>Inputs:</td><td>InpEnableEntries=true</td></tr>
<tr><td>History Quality:</td><td>100%</td><td>Bars:</td><td>12 345</td><td>Ticks:</td><td>200 000</td></tr>
<tr><td>Total Trades:</td><td>0</td></tr>
<tr><td>Model:</td><td>Every tick based on real ticks</td></tr></table></html>"""
class Gate(unittest.TestCase):
    def check(self, html, encoding="utf-16"):
        with tempfile.TemporaryDirectory() as tmp:
            p=pathlib.Path(tmp)/"fixture.htm";p.write_text(html,encoding=encoding)
            return v.verify(p,"EURUSD","2025.01.01","2026.12.30")
    def test_valid_fixture(self):
        x=self.check(BASE)
        self.assertTrue(x["matched_report"]);self.assertTrue(x["report_explicit_real_tick_model"])
        self.assertEqual(x["total_trades"],0)
    def test_invalid(self):
        for a,b in [("EURUSD","GBPUSD"),("RiskTrend</td>","WrongExpert</td>"),("2026.12.30","2026.12.29"),("InpEnableEntries=true","InpEnableEntries=false"),("100%","98%"),("200 000","0"),("Total Trades:","Unknown:")]:
            with self.subTest(a=a):self.assertFalse(self.check(BASE.replace(a,b))["matched_report"])
    def test_wrong_order_or_extra_date(self):
        for html in (BASE.replace("2025.01.01 - 2026.12.30","2026.12.30 - 2025.01.01"),
                     BASE.replace("2025.01.01 - 2026.12.30","2025.01.01 - 2025.02.02 - 2026.12.30")):
            self.assertFalse(self.check(html)["matched_report"])
    def test_no_model(self):
        self.assertFalse(self.check(BASE.replace("Every tick based on real ticks","Every tick"))["report_explicit_real_tick_model"])
    def test_empty(self):
        self.assertFalse(self.check("<html>RiskTrend EURUSD 2025 2026</html>","utf-8")["matched_report"])
if __name__=="__main__":unittest.main()
