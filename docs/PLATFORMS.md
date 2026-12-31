# Kanal araştırması — analiz araçları ve v0.5

31 Aralık 2026. RiskTrend'in özgün eğitim amaçlı uygulaması; kanal veya eğitim sağlayıcısıyla ilişkili değildir. Kanalın özel göstergelerine, ücretli eğitim içeriğine veya işlem hesaplarına erişilmedi.

## Kaynak ve kanıt ayrımı

- [Baran Özcan YouTube kanalı](https://www.youtube.com/@baranozcan)
- [Önceki araştırma: 3 kamuya açık video ve transkript notları](CHANNEL_RESEARCH.md). Yeni kurallar bu çalışmayı genişletir.
- [Kamuya açık eğitim müfredatı: Baran Özcan](https://www.udemy.com/course/baranozcan/): TradingView, DXY, BTC dominansı, TOTAL/TOTAL2, doji, çekiç, ters çekiç, üç yöntem, OBO/TOBO, W ve üçgen konuları. Müfredat başlıkları bir yöntemin birebir kurallarını veya başarısını göstermemektedir.
- [TradingView — Crypto market cap and dominance indices](https://www.tradingview.com/support/solutions/43000550480-where-do-i-find-crypto-market-capitalization-and-dominance/): TOTAL (en büyük 125), TOTAL2 (BTC hariç), TOTAL3 (BTC ve ETH hariç), BTC.D (BTC piyasa değeri/TOTAL).
- [Pine Script v6](https://www.tradingview.com/pine-script-docs/), [higher timeframe data](https://www.tradingview.com/pine-script-docs/concepts/other-timeframes-and-data/), [repainting](https://www.tradingview.com/pine-script-docs/concepts/repainting/).
- Yeni videoların tamamı bu turda doğrudan transkript üzerinden incelenemedi. İkincil arama özetleri yalnızca konu keşfi amaçlıdır; özel kurallar olarak aktarılmadı.

## Programların rolleri

| Program/veri | Kullanım |
|---|---|
| TradingView | Grafik, gösterge, izleme listesi ve isteğe bağlı sinyal bildirimi. Yeni Pine Script kaynak kodu. |
| MT5 | Demo/tester emir simülasyonu ve risk kontrolü. Mevcut MQL5 EA. |
| DXY | Dolar endeksi; isteğe bağlı yön filtresi. Ters ilişki her piyasada/geçmiş dönemde geçerli değildir. |
| BTC.D | Bitcoin piyasa değeri payı; altcoin kıyaslaması için gözlem. |
| TOTAL/TOTAL2/TOTAL3 | Kripto piyasa değeri endeksleri; broker sembolü olduğu varsayılmamalı. |

## Yeni kurallar

| Kural | Özgün mekanik yaklaşım |
|---|---|
| OBO/TOBO | Üç taze doğrulanmış swing; ortadaki daha uç seviyede, omuzlar tolerans içinde, aradaki iki boyun pivotu üzerinden kapanışla taze kırılım |
| Simetrik üçgen | En az iki doğrulanmış tepe ve dip; alçalan tepe, yükselen dip, daralan pozitif genişlik, ATR toleranslı taze kırılım |
| Doji | Mum gövdesi toplam aralığın %10'u veya daha az |
| Yönlü mum | Güçlü yönlü gövde veya yönü destekleyen fitil; tek başına işlem tetikleyicisi değil |
| Üç yöntem | Güçlü ilk ve son mum, ilk aralıkta kalan üç küçük zıt yönlü mum, son kapanış ilk uç seviyeyi aşar |
| Dış piyasa filtresi | Kapanmış üst zaman dilimi 50/200 SMA ve kapanış; Off/Same/Inverse; belirsiz ve eksik veri girişe izin vermez |

Bunlar v0.4'teki RSI, trend, seviye ve diğer risk filtrelerinin yerine geçmez. Yeni modüllerin tamamı varsayılan kapalıdır. Pine gösterge, MQL5 EA'nın tamamını ve emir yürütmesini taklit etmez; sinyal zamanlaması ve veri sağlayıcısı farklı olabilir.

## MT5 ve TradingView veri ayrımı

TradingView sembolleri otomatik olarak MT5'e aktarılmaz. Aracı kurumunuz ilgili sembolü sunmuyorsa filtreyi kapalı bırakın; benzer isimli başka bir CFD'yi doğrulamadan kullanmayın. API anahtarı, webhook veya üçüncü taraf bağlantısı eklenmedi. Broker'ın gerçek sembol adını kullanarak ilk önce tek sembol ve demo hesapla test edin. İlişki yönünü dönem dışında doğrulamadan kullanmayın.

## Doğrulama ve sınırlar

Taşınabilir testler GitHub Actions üzerinden çalıştırılır; MQL5 ve Pine kodunun kendi editörlerinden gerçek derlemesi, MT5 Strategy Tester (gerçek tick, spread, swap, komisyon) ve demo forward testi ayrıca gereklidir. Gelir tahmini, gerçek hesap işlemi veya performans garantisi yoktur.
