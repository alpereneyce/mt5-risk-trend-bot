"""Optional matplotlib figure from the aggregated (not price) research CSV."""
import csv
from pathlib import Path
import matplotlib.pyplot as plt
from matplotlib.colors import TwoSlopeNorm
import numpy as np

root=Path(__file__).resolve().parents[1]
with (root/"docs/research-v07/candidate_results.csv").open() as f:
    rows=[r for r in csv.DictReader(f) if float(r["cost_per_side"])==.0015]
assets=["EURUSDX","GCF","ESF","AAPL"]
candidates=list(dict.fromkeys(r["candidate"] for r in rows))
fig, axes=plt.subplots(1,2,figsize=(10,5),layout="constrained",sharey=True)
for ax,period,title in zip(axes,["train2025","holdout2026"],["2025 · seçim","2026 · ileri kontrol"]):
    values=np.array([[float(next(r["net_R"] for r in rows if r["candidate"]==c and r["asset"]==a and r["period"]==period)) for a in assets] for c in candidates])
    im=ax.imshow(values, cmap="RdYlGn",norm=TwoSlopeNorm(vmin=-80,vcenter=0,vmax=20),aspect="auto")
    ax.set_xticks(range(4),["EUR/USD","Altın*","S&P 500*","AAPL"],rotation=25,ha="right")
    ax.set_yticks(range(len(candidates)),candidates)
    ax.set_title(title)
    for i in range(len(candidates)):
        for j in range(4):
            v=values[i,j]
            ax.text(j,i,f"{v:.1f}", ha="center",va="center",fontsize=8,color="white" if v < -60 else "black")
fig.colorbar(im, ax=axes, label="Net R (renk sınırları: −80 / +20)", extend="both", shrink=.82)
fig.suptitle("Simülasyon net R · %0,15/işlem yönü maliyet\n* Vadeli, sürekli seri · broker backtest değil",fontsize=12)
fig.savefig(root/"docs/images/session-research-v07.png",dpi=125)
