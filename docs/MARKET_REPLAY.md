# RiskTrend 0.4 — Sınırlı gerçek mum verisi deneyi

**Erişim tarihi: 31 Aralık 2026, kaynak Kraken açık spot OHLC API.** Bu çalışma MT5 Strategy Tester, demo broker emri veya kârlılık doğrulaması değildir. Tüm sonuçlar varsayımsal; gerçek para kullanılmadı.

## Veri

| Varlık | Giriş | Günlük bağlam | Karşılaştırılan giriş mumları |
|---|---|---|---|
| ETH/USD | [240 dk OHLC](https://api.kraken.com/0/public/OHLC?pair=ETHUSD&interval=240), 720 kapanmış mum, 02.09–31.12.2026 | [1440 dk OHLC](https://api.kraken.com/0/public/OHLC?pair=ETHUSD&interval=1440), 720 kapalı mum | 06.10 04:00–26.11 16:00 (geliştirme); 26.11 20:00–31.12 08:00 (ayrı bölüm), UTC |
| BTC/USD | [60 dk OHLC](https://api.kraken.com/0/public/OHLC?pair=XBTUSD&interval=60), 720 kapanmış mum, 01–31.12.2026 | [1440 dk OHLC](https://api.kraken.com/0/public/OHLC?pair=XBTUSD&interval=1440), 720 kapalı mum | 10.12 01:00–22.12 22:00 (geliştirme); 22.12 23:00–31.12 14:00 (ayrı bölüm), UTC |

Günlük veri 10.01.2025–30.12.2026. API'deki son, henüz kapanmamış kayıtlar çıkarıldı. BTC H4 verisine erişilemediğinden BTC için H1 kullanıldı; bu sonuç ETH ile doğrudan piyasalar arası eşdeğer değildir. Forex, altın ve endekslerin doğrulanabilir OHLC serileri (Stooq / Yahoo denemeleri) alınamadı; bu piyasaların sonuçları uydurulmadı. Ham veri bu depoda yeniden yayımlanmaz.

## Deney modeli

- Aynı MQL5 `RiskMath.mqh` ve `TechnicalMath.mqh` saf sinyal fonksiyonları C++ aracında doğrudan kullanıldı.
- 203'üncü giriş mumunda ölçüm başlar. Karşılaştırılabilir 309 geliştirme ve 207 ayrı bölüm sinyal mumu, her iki bölümde de simüle edilen yeni işlemler birbirinden bağımsız. SMA, EMA, Wilder RSI ve ATR yerelde hesaplandı; MT5'in başlangıç/indikatör hesaplarıyla birebir eşdeğerliği doğrulanmadı.
- D1 bağlamı sadece sinyal kapanış anında gerçekten kapanmış günlük mumlardan alınır. Geleceğe bakış yok; pivot onayı son sinyal mumunu kullanmaz.
- Eski EMA (20/50/200 ve kombine tetikleyici) ile yeni teknik (H4 veya H1, SMA 50/200, D1 bağlamı) aynı giriş verisinde ayrı ayrı denenir. Alternatifler: teknik skor 2 veya isteğe bağlı çanak. Varsayılan skor 1, çanak kapalı.
- Yeni işlem, sinyalden sonraki mumun **açılışında** varsayılır. Tek varlıkta bir pozisyon; ATR 2 stop ve 2R hedef. Teknik stratejide yapısal stop ve 4 ATR tavanı var. Aynı mum iki sınırı da görürse stop önce; stop ötesi açılışta çıkış açılış fiyatından. Hedefin ötesinde açılışta hedef varsaymak konservatiftir.
- İşlem maliyeti örnek olarak her yönde %0,05 (gidiş-dönüş yaklaşık %0,10); gerçek borsaya ait oran iddiası değildir. Piyasa fiyat farkı, marjin, kontrat büyüklüğü, broker lot kuralları, swap, trailing, portföy/günlük/zirve kilidi ve emir belirsizliği burada uygulanmaz; bunlar EA'da ve sentetik testte ayrı ele alınır.
- `R` = ilgili işlemin ilk stop mesafesiyle normalize edilen fiyat sonucu; toplam R bir hesap yüzdesi/dolar kârı değildir. Açık kalan işlemler realize sonuçtan çıkarılır. Sinyal sayısı, emir sayısı değildir. Açık pozisyon nedeniyle atlanan sinyaller olabilir.

## Sonuçlar (geliştirme bölümü)

| Piyasa | Mod | Alış / satış sinyali | Stop uygun | Kapanmış | Kazanç / kayıp | Açık | Net R |
|---|---|---:|---:|---:|---:|---:|---:|
| ETH H4 | EMA | 2 / 12 | 14 | 9 | 5 / 4 | 1 | +5,672 |
| ETH H4 | Teknik, skor 1 | 0 / 0 | 0 | 0 | 0 / 0 | 0 | 0 |
| ETH H4 | Teknik, skor 2 | 0 / 0 | 0 | 0 | 0 / 0 | 0 | 0 |
| ETH H4 | Teknik, çanak açık | 0 / 0 | 0 | 0 | 0 / 0 | 0 | 0 |
| BTC H1 | EMA | 2 / 10 | 12 | 7 | 2 / 5 | 0 | -1,346 |
| BTC H1 | Teknik, skor 1 | 0 / 21 | 18 | 4 | 2 / 2 | 0 | +1,882 |
| BTC H1 | Teknik, skor 2 | 0 / 0 | 0 | 0 | 0 / 0 | 0 | 0 |
| BTC H1 | Teknik, çanak açık | 0 / 21 | 18 | 4 | 2 / 2 | 0 | +1,882 |

## Ayrı kronolojik bölüm (keşif amaçlı)

| Piyasa | Mod | Alış / satış sinyali | Stop uygun | Kapanmış | Kazanç / kayıp | Açık | Net R |
|---|---|---:|---:|---:|---:|---:|---:|
| ETH H4 | EMA | 1 / 9 | 10 | 2 | 1 / 1 | 1 | +0,966 |
| ETH H4 | Teknik, skor 1 | 0 / 11 | 11 | 4 | 2 / 2 | 0 | +1,935 |
| ETH H4 | Teknik, skor 2 | 0 / 2 | 2 | 2 | 1 / 1 | 0 | +0,965 |
| ETH H4 | Teknik, çanak açık | 0 / 11 | 11 | 4 | 2 / 2 | 0 | +1,935 |
| BTC H1 | EMA | 5 / 1 | 6 | 4 | 2 / 2 | 0 | +1,766 |
| BTC H1 | Teknik, skor 1 | 0 / 2 | 2 | 1 | 0 / 1 | 0 | -1,054 |
| BTC H1 | Teknik, skor 2 | 0 / 2 | 2 | 1 | 0 / 1 | 0 | -1,054 |
| BTC H1 | Teknik, çanak açık | 0 / 2 | 2 | 1 | 0 / 1 | 0 | -1,054 |

### Yorum

ETH'de ilk bölümde üst trend ve diğer kurallar yeni teknik girişe izin vermedi. Bu filtre tasarımı işlemi seyrekleştirebilir. BTC'nin ayrı bölümünde teknik sonuç negatifken EMA pozitifti. Skor 2 daha az giriş üretti; çanak-kulp seçeneği bu küçük örneklemde sonuçları değiştirmedi. Bu sayılardan üstünlük, güvenilir başarı oranı veya "optimal" parametre çıkarılamaz. Karşılaştırılan dört seçenek önceden tanımlandı; ayrı bölümde sonuçlara bakarak yeniden eşik ayarlanmadı. Günlük filtre, EMA ve RSI farklı trendlerde uzun tarih serisiyle ve gerçek MT5 tick testiyle yeniden değerlendirilmelidir. Bu nedenle varsayılan risk yüzdeleri değiştirilmedi ve otomatik giriş varsayılan kapalıdır.

## Tekrar çalıştırma

Kendi kaynak verini CSV olarak, artan UTC Unix saniyesi sırasıyla `time,open,high,low,close` başlığıyla kaydet. Yalnız kapalı barlar; eksik veya düzensiz aralıklar araç tarafından reddedilir.

```bash
c++ -std=c++17 -O2 -Wall -Wextra -Werror tools/market_replay.cpp -o /tmp/rt-replay
/tmp/rt-replay ETH_H4.csv ETH_D1.csv 14400
/tmp/rt-replay BTC_H1.csv BTC_D1.csv 3600
```

Örneklem kayan API penceresinden alınmıştır; sonradan aynı URL farklı günleri getirebilir. Sabit tarih karşılaştırması için kendi veri kopyanı sakla.

**Sonraki adım:** MetaEditor ve broker demo terminalinde farklı sembollerde gerçek ticklerle doğrula; bu sonuçları kârlılık garantisi veya canlı işlem önerisi olarak kullanma.
