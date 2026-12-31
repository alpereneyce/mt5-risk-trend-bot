"""Plot aggregate H4 research output; no underlying market prices."""
import csv
from pathlib import Path
import matplotlib.pyplot as plt
from matplotlib.colors import TwoSlopeNorm
import numpy as np
root=Path(__file__).resolve().parents[1]
with (root/"docs/research-v08/candidate_results.csv").open() as f:
    rows=[r for r in csv.DictReader(f) if float(r["cost_per_side"])==.0005]
assets=["GBPUSDX","USDJPYX","SIF","NQF","MSFT","LTCUSD"]
candidates=list(dict.fromkeys(r["candidate"] for r in rows))
vmin=min(-1,min(float(r["net_R"]) for r in rows))
vmax=max(1,max(float(r["net_R"]) for r in rows))
fig,axes=plt.subplots(1,2,figsize=(13,5.4),layout="constrained",sharey=True)
for ax,period,title in zip(axes,["train2025","holdout2026"],["2025 · aday seçimi","2026 · ileri dönem kontrolü"]):
    values=np.array([[float(next(r["net_R"] for r in rows if r["candidate"]==c and r["asset"]==a and r["period"]==period)) for a in assets] for c in candidates])
    im=ax.imshow(values,cmap="RdYlGn",norm=TwoSlopeNorm(vmin=vmin,vcenter=0,vmax=vmax),aspect="auto")
    ax.set_xticks(range(6),["GBP/USD","USD/JPY","Gümüş*","Nasdaq*","MSFT","LTC/USD"],rotation=32,ha="right")
    ax.set_yticks(range(len(candidates)),candidates)
    ax.set_title(title)
    for i in range(len(candidates)):
        for j in range(6):
            v=values[i,j];color="white" if v<.7*vmin or v>.85*vmax else "black"
            ax.text(j,i,f"{v:.1f}",ha="center",va="center",fontsize=8,color=color)
fig.colorbar(im,ax=axes,label="Net R",shrink=.85)
fig.suptitle("H4 sinyal / H1 çıkış · %0,05 işlem yönü maliyeti\n* Sürekli vadeli seri; çevrimdışı OHLC, broker testi değil",fontsize=13)
fig.savefig(root/"docs/images/h4-research-v08.png",dpi=120)
