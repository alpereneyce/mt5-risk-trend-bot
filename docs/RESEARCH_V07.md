# v0.7 — Piyasa seansları ve bağımsız ileri bölüm

31 Aralık 2026. **Yalnızca tarihsel OHLC araştırması; broker backtest, kâr garantisi veya gerçek işlem değildir.** EA kaynakları ve varsayılan risk parametreleri v0.6 ile aynıdır.

## Veri

| Piyasa | Sağlayıcı sembolü | H1 geçerli | D1 geçerli |
|---|---|---:|---:|
| Forex | EURUSD=X | 12.323 | 1.259 |
| Altın vadeli | GC=F | 11.478 | 1.256 |
| S&P 500 vadeli | ES=F | 11.460 | 1.256 |
| Apple hisse | AAPL | 3.484 | 1.253 |
| Toplam | | 38.745 | 5.024 |

Yahoo Finance Chart uç noktasının doğrudan gözlemlenen yanıtları: H1 2025-01-01 → 2026-12-31 (UTC bitiş hariç), D1 2022-01-01 → aynı bitiş. [Veri manifestosu](research-v07/data_manifest.csv): SHA-256, sınır, geçerli ve dışlanan satır sayıları. EUR/USD D1'de 38 aralık tutarsızlığı; diğer null ve sınır dışı satırlar karantinaya alındı, OHLC düzeltilmedi veya doldurulmadı. Vadeli seriler sağlayıcının sürekli serileri olup rollover etkisi, vade sözleşmesi ve maliyetleri tam modellenmez; hisse kurumsal işlem ve temettü etkileri ayrı modellenmez. Ham fiyatı dağıtmıyoruz. Eksik veri ile planlı seans boşluğunu kesin ayırt etmiyoruz.

## Yöntem ve sonuç

- 8 önceden belirlenen aday: teknik temel, iki teyit, yeni formasyonlar, doji filtresi, EMA referansı ve üç **Donchian** kırılım araştırma kuralı (20/55 kapanmış H1 mum, 2 veya 3 ATR stop, 2R hedef). Kanal adayları D1 yönü ile uyumlu kapanışı ister; gerçek EA'ya eklenmedi.
- H1 araştırması, varsayılan H4 EA'nın eşdeğeri değildir. İlk 202 H1 mum ısınma. D1 için etiket +48 saat erişim gecikmesi, 5 gün eskime sınırı. D1 trend SMA50/200. Sonraki gözlenen açılış 1–4 saat aralığı dışında ise giriş atlanır. Boşlukta stop açılış fiyatından, aynı mum içinde hedef+stop görülürse stop önceliklidir. Açık pozisyon dönem sonu kapatılır. Ara saatlerde eksik kotasyon varsa gerçek stop gerçekleşmesi bilinemez; OHLC bunu çözmez.
- %0,05 ve %0,15 her alış/satış yönü maliyet varsayımı; spread, swap, marjin, broker lotu, kayma, trailing ve portföy bütçesi birebir değildir. R ilk stop mesafesine normalize edilmiş net getiridir; drawdown yalnızca gerçekleşmiş R üzerinden ölçülür, özkaynak drawdown değildir.
- 2025 seçim kapısı: dört varlığın her birinde stres maliyetinde pozitif net R, en az 5 işlem, gerçekleşmiş düşüş en çok 12R ve toplam en az 30 işlem. Geçenler medyan işlem başı R ile sıralanır. 2026 sonuçları seçimi etkilemez.
- **0/8 aday seçildi.** 128 satırlık [tam aday sonuçları](research-v07/candidate_results.csv) (8 × 4 × 2 × 2); [seçim](research-v07/selection.json). Önceki v0.6 kripto araştırmasıyla birlikte ele al; farklı zaman dilimleri ve maliyet varsayımları karşılaştırılabilir kâr tahmini değildir. Sonradan parametre seçimi için 2026 kullanılırsa artık bağımsız ileri test olarak kabul edilemez.

![Stres maliyetindeki geçmiş simülasyon net R karşılaştırması](images/session-research-v07.png)

Örneğin temel kuralın 2026 stres maliyetinde EUR/USD -77,9R; GC=F -2,8R; ES=F -50,7R; AAPL +2,5R sonuçları vardır. AAPL pozitif diye tek başına seçilmedi. Hiçbir otomatik demo giriş ayarı açılmadı. Sonraki bağımsız doğrulama broker gerçek tickleriyle, işlem maliyetleri ve zaman dilimi eşleşmesi ile yapılmalıdır.

## Yeniden üretim

```bash
c++ -std=c++17 -O2 tools/session_replay.cpp -o /tmp/session-replay
python3 tools/session_walk_forward.py --raw-dir /tmp/rt07-data --work-dir /tmp/rt07-csv --output /tmp/rt07-results --binary /tmp/session-replay --download
# --download olmadan manifestteki SHA-256'lerle eşleşen mevcut ham JSON dosyaları kullanılabilir.
python3 tools/plot_session_results.py # depodaki özet CSV'den; matplotlib/numpy gerektirir
bash tests/run.sh
```

Veri sağlayıcısı geçmişi düzeltirse veya saatlik tutma penceresi sona ererse aynı snapshot tekrar indirilemeyebilir. Yerel test, veri indirmesi ve broker bağlantısı gerektirmeden deterministik çalışır.
