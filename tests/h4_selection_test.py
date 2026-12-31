import sys,pathlib,unittest
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/"tools"))
import h4_walk_forward as h
class H4Selection(unittest.TestCase):
    def test_train_only(self):
        train=[dict(asset=a,candidate="x",period="train2025",cost_per_side=".0005",trades="10",net_R="3",max_realized_dd_R="2") for a in h.SYMBOLS]
        hold=[dict(r,period="holdout2026",net_R="-100") for r in train]
        self.assertEqual(h.select(train+hold)[0],"x")
        self.assertIsNone(h.select(train+hold,"holdout2026")[0])
        train[0]["trades"]="1"
        self.assertIsNone(h.select(train)[0])
    def test_missing_assets(self):
        with self.assertRaises(ValueError):
            h.select([dict(asset="MSFT",candidate="x",period="train2025",cost_per_side=".0005",trades="30",net_R="3",max_realized_dd_R="2")])
if __name__=="__main__":unittest.main()
