"""Offline tests for pooled, prior-only selection and source candle validation."""
from pathlib import Path
import unittest
import sys
root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/"tools"))
from walk_forward import choose,aggregate
from download_history import normalize,daily

class ResearchTests(unittest.TestCase):
    def row(self,symbol="A",name="baseline",trades=20,net=4,dd=3,cost="0.0015"):
        return dict(symbol=symbol,candidate=name,trades=str(trades),net_R=str(net),
                    max_realized_dd_R=str(dd),cost_per_side=cost,wins="5",
                    gross_win_R="10",gross_loss_R="6")
    def test_no_selection(self):
        self.assertEqual(choose([self.row(net=-1),self.row("B")],["A","B"]),(None,None))
    def test_rank_median(self):
        rows=[self.row(),self.row("B"),self.row(name="new_shapes",net=6),self.row("B",name="new_shapes",net=6)]
        self.assertEqual(choose(rows,["A","B"]),("new_shapes",.3))
    def test_baseline_tie(self):
        rows=[self.row(),self.row("B"),self.row(name="new_shapes"),self.row("B",name="new_shapes")]
        self.assertEqual(choose(rows,["A","B"]),("baseline",.2))
    def test_minimum_trades(self):
        self.assertEqual(choose([self.row(trades=2),self.row("B")],["A","B"]),(None,None))
    def test_dd_veto(self):
        self.assertEqual(choose([self.row(dd=12.01),self.row("B")],["A","B"]),(None,None))
    def test_ema_not_selected(self):
        self.assertEqual(choose([self.row(name="ema_reference"),self.row("B",name="ema_reference")],["A","B"]),(None,None))
    def test_missing_symbol_veto(self):
        with self.assertRaises(ValueError):
            choose([self.row()],["A","B"])
    def test_aggregate_not_portfolio_drawdown(self):
        r=aggregate([self.row(dd=3),self.row("B",dd=4)])
        self.assertEqual((r["trades"],r["worst_symbol_dd_R"]),(40,4))
    def test_normalize(self):
        self.assertEqual(normalize([0,"10","11","9","10","0",14399999],0),[0,"10","11","9","10"])
        for row in ([1,"10","11","9","10","0",14399999],[0,"10","11","9","10","0",14399998],[0,"12","11","9","10","0",14399999]):
            with self.assertRaises(ValueError):normalize(row,0)
    def test_daily(self):
        rows=[[i*14400,str(10+i),str(12+i),"9",str(11+i)] for i in range(6)]
        self.assertEqual(daily(rows),[[0,"10","17","9","16"]])
        with self.assertRaises(ValueError):daily(rows[:-1])
if __name__=="__main__":
    unittest.main()
