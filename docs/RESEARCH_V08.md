# v0.8 — H4 araştırması ve demo işletim gözlemi

1 Ocak 2027. **Tarihsel araştırmadır; gerçek broker tick testi değildir.** v0.6–0.7 sonuçlarını gözlemledikten sonra yeni bir sembol kümesi seçildi. Bu yüzden sonuçlar bağımsız ileri zaman testi yerine geçmez; yalnız önceden tanımlanan 2025 seçim / 2026 dönem kontrolü olarak raporlanır.

| Piyasa | Sağlayıcı sembolü | H1 | Tam H4 grup | D1 |
|---|---|---:|---:|---:|
| GBP/USD | GBPUSD=X | 12.325 | 3.006 | 1.267 |
| USD/JPY | JPY=X | 12.236 | 3.002 | 1.227 |
| Gümüş vadeli | SI=F | 11.474 | 2.500 | 1.255 |
| Nasdaq 100 vadeli | NQ=F | 11.460 | 2.500 | 1.256 |
| Microsoft | MSFT | 3.484 | 494 | 1.253 |
| Litecoin/USD | LTC-USD | 17.306 | 4.324 | 1.825 |
| Toplam | | 68.285 | 15.826 | 8.083 |

Kaynak Yahoo Finance Chart yanıtları, saatlik 2025-01-01–2026-12-31 ve günlük 2022-01-01–2026-12-31 UTC bitiş hariç. [Manifest](research-v08/data_manifest.csv) ham yanıt SHA-256, null, aralık dışı ve tutarsız OHLC sayıları. GBP/USD ve USD/JPY D1'de toplam 100 tutarsız OHLC satırı dışlandı. Ham fiyat dağıtılmadı. Sürekli vadeli sözleşmelerde rollover, hisse bölünmesi/temettü, piyasa seansları ve eksik veri sınırlamaları geçerlidir.

## Önceden kodlanan deney

- Kesintisiz dört gözlenen H1 mumdan H4 oluştur; boşlukta yeniden başlat, kısmi grubu at. Bu **broker H4 hizalaması değildir**. D1 bağlam +48 saat konservatif gecikme. 202 tamamlanmış H4 grup ısınma.
- Sinyal, tam dört saat bitince değerlendirilir. Yalnız hemen sonraki gözlenen H1 açılışında işlem; gap varsa yeni giriş atlanır. SL/hedef ham H1 mumlarında incelenir; aynı mumda ikisi görülürse stop, olumsuz boşlukta ilk gözlenen açılış. Dönem sonunda tasfiye. H1 içi gerçek sıra, kayma veya eksik kotasyonların etkisi belirsiz.
- 8 aday: teknik temel, teknik + maliyet kapısı, EMA + D1 teyidi, Donchian20, Donchian55, Donchian55 + verimlilik/maliyet, geniş stoplu Donchian55 (3 ATR) ve geniş stop + verimlilik/maliyet. Kanal adayları D1 yönünü kullanır. Verimlilik oranı son 20 H4 mumda mutlak net değişim / mutlak hareket toplamı; eşik 0,30. Tahmini iki yön maliyeti ilk stop riskinin %20'sini aşarsa maliyet kapısı girişe izin vermez.
- Her işlem yönü %0,01 / %0,05 / %0,15 varsayımsal maliyet; gerçek komisyon, spread, swap, lot, kontrat, marjin, portföy ve trailing eşdeğerliği değildir. R ilk stop mesafesine normalize; gerçekleşmiş drawdown, hesap özkaynak düşüşü değildir.
- 2025 seçiminde %0,05 senaryosunda **altı varlığın her birinde** pozitif net R, ≥5 işlem, maksimum 12R gerçekleşmiş düşüş; toplam ≥30 işlem. Başarılı adaylar medyan işlem başı R ile sıralanır. 2026 aday seçimine dahil edilmez.
- **0/8 seçim kapısını geçti.** Özellikle MSFT'nin 2025'te ısınma sonrasında yalnız 45 değerlendirme mumu kalması düşük test gücüdür. Gümüşte bazı adaylar pozitif net R verdi, ancak diğer varlıklar da aynı koşulları geçmedi. v0.8 araştırma adayları EA'ya aktarılmadı; varsayılan **InpEnableEntries=false** ve risk limitleri değişmedi.

![H4 adayları sonuç tablosu](images/h4-research-v08.png)

[Tüm 288 sonuç satırı](research-v08/candidate_results.csv) · [Seçim ve reddetme nedenleri](research-v08/selection.json).

## Yeniden üretim

```bash
c++ -std=c++17 -O2 tools/h4_replay.cpp -o /tmp/h4-replay
python3 tools/h4_walk_forward.py --raw-dir /tmp/rt08-data --work-dir /tmp/rt08-csv --output /tmp/rt08-results --binary /tmp/h4-replay --download
python3 tools/plot_h4_results.py  # yayınlanan özet CSV; matplotlib/numpy
bash tests/run.sh
```

`--download` olmadan özgün hash'lerle eşleşen yerel JSON kullanılabilir. Sağlayıcı geçmişi düzeltebilir veya saatlik sorgu aralığını değiştirebilir. Eski başarısız adayları kazançlı göstermek için sonuçlara göre parametre değiştirilmedi.

## Demo altyapısı

EA artık yalnız geçerli demo hesabındaki, aynı hesapta çalışan tek örneği için 30 saniyede bir anonim yerel CSV heartbeat yazar. Tester ve gerçek hesaplarda yazılmaz; hiçbir hesap kimliği, bakiye veya emir bilgisi içermez. Windows monitörü tazelik, bağlantı ve risk durumu öz bildirimiyle eski günlük kontrolünden daha ayrıntılı durum verir; VPS'de kurulu/çalışan demo oturumu yine gereklidir. [VPS işletim planı](VPS_RUNBOOK.md).
