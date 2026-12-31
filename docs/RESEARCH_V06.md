# RiskTrend v0.6 — Tarihsel araştırma ve ileri dönem testi

**31 Aralık 2026. Eğitim amaçlı, çevrimdışı simülasyon; gerçek hesap, broker emri, yerel MT5 Strategy Tester veya kazanç garantisi değildir.**

## 1. Veri

[Binance Spot kamuya açık Kline API](https://developers.binance.com/docs/binance-spot-api-docs/rest-api/market-data-endpoints) (GET `https://api.binance.com/api/v3/klines`), 01.01.2022 00:00–31.12.2026 00:00 UTC (bitiş hariç; son H4: 30.12.2026 20:00). BTCUSDT, ETHUSDT ve SOLUSDT: her biri 10.950 H4, toplam **32.850 kapanmış H4**; her biri 1.825 D1, toplam 5.475 günlük mum (H4'ten birleştirildi, bağımsız gözlem değildir). 2022 ısınma yılıdır; 2023, 2024 ve 2025 eğitim/parametre seçimi yılları, 2024–2026 bir sonraki yıl değerlendirmesidir. 2023–2026 yalnızca bir sonraki yılın parametre seçiminde birbirini izler; aynı yıl aday seçimine ve seçilen adayın ileri testine birlikte sokulmaz. Son tarih henüz kapanmamış 31 Aralık mumlarını kapsamaz.

- Yalnız kapanmış H4 barlar, boşluk/tekrar ve geçersiz OHLC reddi; altı H4 mumundan UTC D1.
- [Veri manifestosu ve SHA-256](research-v06/manifest.json). Ham spot OHLC yeniden dağıtılmaz.
- Fiyatlar USDT cinsindedir. Spot piyasa mumları CFD, marjin, kaldıraç, gerçek short işlemi, broker spread/swap/komisyon veya emir yürütmesi kanıtı değildir.
- DXY, dominans, TOTAL serileri ile Forex, altın, hisse, endeks ve broker gerçek tick verisi bu deneyde yer almadı. Bu filtreler kapalıdır. Üç kripto varlık birbiriyle ilişkili olabilir.

## 2. Önceden belirlenmiş adaylar

Temel v0.5 teknik mantığı: H4, günlük SMA 50/200, RSI 14, yapısal stop ve 4 ATR tavanı; varsayılan 2 ATR/2R. Ortak MQL5 sinyal matematiği doğrudan C++ içinde kullanılır. Aşağıdaki 12 aday, fiyat sonuçları hesaplanmadan tanımlandı. Farklı risk lotları veya kaldıraç taranmadı.

| Aday | Temele göre fark |
|---|---|
| baseline | Yok |
| score2 | Teyit skoru 2 |
| new_shapes | OBO/TOBO + üçgen |
| cup | Çanak-kulp |
| divergence | RSI uyumsuzluğu zorunlu |
| no_doji | Doji veto |
| directional | Yönlü mum veya fitil |
| three_methods | Üç yöntem |
| stop_1_5 / stop_2_5 | ATR minimum stop 1,5 / 2,5 |
| reward_1_5 | Hedef 1,5R |
| ema_reference | Eski EMA modu, yalnız karşılaştırma; seçime dahil değil |

## 3. İleri test modeli

| Önceki yıl (seçim) | Sonraki yıl (değerlendirme) |
|---|---|
| 2023 | 2024 |
| 2024 | 2025 |
| 2025 | 01.01–30.12.2026 |

Her aday aynı tarih ve maliyetle her sembolde, bağımsız tek pozisyonla test edilir. Seçim sadece önceki yılın **%0,15/yön** stresli maliyet senaryosuna bakar: toplam ≥30 kapanmış işlem, her sembolde ≥5 kapanmış işlem ve net R > 0, her sembolde gerçekleşmiş maksimum düşüş ≤12R. Bu eşikler araştırma amaçlıdır, güvenilirlik garantisi değildir. Uygun adaylar sembol başına ortalama R değerinin medyanıyla sıralanır; eşitlikte temel aday tercih edilir. Hiçbiri geçmezse `NONE` (seçim yok). Gelecek yıl değerlendirmesi aday seçimini değiştirmez.

Sinyal kapanmış mumdan hesaplanır, varsayımsal pozisyon sonraki mum açılışında başlar. Üst zaman dilimi verisi sadece kapanmış günlerden. Aynı mum stop ve hedefe dokunursa stop öncelikli; gap stop açılışından, hedef gap'i hedef fiyatından. Dönem sonunda açık konum son kapanıştan realize edilir (zarar/kazanç gizlenmez). Varsayımsal %0,05 ve %0,15 tek yön maliyeti (iki yön fiyat tutarına uygulanır). Model maliyeti spread/fee/slippage için basit bir yaklaşım, doğrulanmış tarife değildir.

R = ilk stop fiyat uzaklığına bölen net fiyat sonucu; **R toplamı dolar, yüzde, portföy getirisi veya gerçek kâr değildir**. Düşüş sadece gerçekleşmiş, ayrı ayrı sembol-yıl sonuçlarından en kötü değerdir; ortak özkaynak eğrisi değildir. Trailing, swap, haber filtresi, likidite, gecikme, broker risk/marjin/portföy limitleri bu modelde uygulanmaz.

## 4. Sonuçlar (ileri dönem, %0,15/yön varsayımsal stres maliyeti)

| Dönem | Teknik temel işlem / net R | Eski EMA işlem / net R | Seçilen aday |
|---|---:|---:|---|
| 2024 | 67 / -10,967 | 136 / -8,359 | Yok |
| 2025 | 52 / -20,777 | 126 / +1,410 | Yok |
| 2026 (30 Aralık dahil) | 69 / -12,952 | 111 / -1,158 | Yok |
| Toplam (bağımsız işlemlerin toplamı) | 188 / **-44,696** | 373 / **-8,107** | **0 işlem / 0 R** (seçimsizlik) |

![İleri dönem net R karşılaştırması, varsayımsal stres maliyeti](images/research-v06.png)

Düşük maliyet (%0,05/yön) karşılaştırması: teknik temel 188 işlem ve -35,753 R; eski EMA 373 işlem ve +13,730 R. Stres maliyetinde eski EMA da toplam negatif. Temel modelin stres PF'si 0,687 (97,970 / 142,667 R); en kötü gerçekleşmiş sembol-yıl düşüşü 14,229 R. Eski EMA stres PF'si 0,969 (250,892 / 259,000 R). Bu sonuçlar adayların üstünlüğü veya güvenilir kârlılık göstermez.

Seçim yılı başına 11 teknik adayın tamamı en az bir sembolde net R > 0 şartını sağlayamadı. Aşağıdaki sütunlar örtüşür; aynı aday birden fazla koşuldan elenebilir.

| Seçim yılı | Yetersiz işlem sayısı | En az bir sembolde net R ≤ 0 | En az bir sembolde düşüş > 12R |
|---|---:|---:|---:|
| 2023 | 3/11 | 11/11 | 0/11 |
| 2024 | 3/11 | 11/11 | 5/11 |
| 2025 | 3/11 | 11/11 | 8/11 |

**Karar:** üç seçim döneminde de hiçbir aday ölçütleri geçmedi. Geçmeyen adaydan otomatik olarak yeni EA ayarı üretilmez. Mevcut risk limitleri ve varsayılan `InpEnableEntries=false` korunur; gerçek hesap engeli değişmez. İleri test sonuçlarına bakılarak yeniden eşik ayarlanmadı. Optimizasyon çalışması tamamlandı, fakat güvenilir aday bulunmadı. Yeni filtre veya farklı strateji ancak yeni, bağımsız veri ve ayrı araştırmayla değerlendirilmelidir.

## 5. Yeniden üretim

```bash
python3 tools/download_history.py --start 2022-01-01 --end 2026-12-31 --output /tmp/risktrend-data
c++ -std=c++17 -O2 -Wall -Wextra -Werror tools/research_replay.cpp -o /tmp/risktrend-research
python3 tools/walk_forward.py --binary /tmp/risktrend-research --data /tmp/risktrend-data --output /tmp/risktrend-results
bash tests/run.sh
```

Tüm 288 aday/sembol/yıl/maliyet satırı [candidate_results.csv](research-v06/candidate_results.csv); seçilmiş/temel/EMA ileri dönem özeti [walk_forward.csv](research-v06/walk_forward.csv). API geçmiş kayıt revizyonları farklı hash üretebilir; bu durumda sonuçların birebir aynı olması beklenmemeli. Bu çalışmada gerçek MT5 backtest ve demo sunucu forward testi yapılmadı. [Native doğrulama adımları](NATIVE_VALIDATION.md) ile devam edilmeli.
