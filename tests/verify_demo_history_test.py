import copy
import datetime as dt
import importlib.util
import pathlib
import unittest
spec=importlib.util.spec_from_file_location("monitor_history",pathlib.Path(__file__).resolve().parents[1]/"tools"/"verify_demo_history.py")
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
def fixture(gap=5,n=13):
    start=dt.datetime(2025,1,1,tzinfo=dt.timezone.utc)
    return [{"timestamp_utc":(start+dt.timedelta(minutes=i*gap)).isoformat(),
             "status":"demo_monitor_only","process_count":1,"heartbeat_fresh":True,
             "ea_self_report":{"connected":True,"entries_enabled":False,"state_ok":True,"guard":"MONITOR ONLY"}}
            for i in range(n)]
class Tests(unittest.TestCase):
    def test_healthy(self):
        self.assertTrue(m.assess(fixture(),1)["verified_sampled_monitor_window"])
    def test_insufficient_and_gap(self):
        self.assertFalse(m.assess(fixture(),168)["verified_sampled_monitor_window"])
        self.assertFalse(m.assess(fixture(11),1)["verified_sampled_monitor_window"])
    def test_unsafe_and_reordered(self):
        for field,val in [("entries_enabled",True),("connected",False),("state_ok",False)]:
            rows=fixture();rows[3]["ea_self_report"][field]=val
            self.assertFalse(m.assess(rows,1)["verified_sampled_monitor_window"])
        rows=fixture();rows[1]=copy.deepcopy(rows[0])
        self.assertFalse(m.assess(rows,1)["verified_sampled_monitor_window"])
if __name__=="__main__":unittest.main()
