# RiskTrend — MetaTrader 5 Demo Expert Advisor

**Çok sembollü trend takibi • MQL5 • Risk yönetimi • Yalnızca demo / Strategy Tester**

RiskTrend, MT5 üzerinde otomatik işlem mekanizmasını öğrenmek ve trend stratejilerini sanal bakiyeyle test etmek için yazılmış özgün bir Expert Advisor (EA) prototipidir. Gerçek ve yarışma hesaplarında açılmayı reddeder; varsayılan olarak yeni emir göndermez. Bu yazılım bir yatırım önerisi veya kâr garantisi değildir.

> **Sürüm: 0.3 / eğitim amaçlı prototip.** Taşınabilir matematik ve sentetik EA senaryo testleri geçti; MetaEditor derlemesi, MT5 backtest ve demo sunucu doğrulaması henüz yapılmadı. Bu kontroller olmadan güvenilir çalışan bir EA olduğu varsayılmamalı.

![RiskTrend mimarisi: telefon, VPS, demo sunucu, sinyal ve risk motoru](docs/images/architecture.png)

## İçindekiler

- [Özellikler](#özellikler)
- [Strateji ve karar akışı](#strateji-ve-karar-akışı)
- [Risk yönetimi](#risk-yönetimi)
- [Telefonla kurulum](#telefonla-kurulum)
- [Parametreler](#parametreler)
- [Test ve doğrulama](#test-ve-doğrulama)
- [Dosya yapısı](#dosya-yapısı)
- [Sınırlamalar ve sonraki adımlar](#sınırlamalar-ve-sonraki-adımlar)

## Özellikler

| Özellik | Açıklama |
|---|---|
| Çok sembol | Tek grafik üzerinde en çok 12 aracı-kurum sembolü; Forex, altın, kripto, endeks, emtia ve uygun diğer MT5 sözleşmeleri |
| Zaman dilimi | Varsayılan H1; giriş ayarından değiştirilebilir |
| Trend | Seçilebilir EMA 20/50 kesişimi ve trend içi geri çekilme, EMA 200 yön filtresi, ayarlanabilir RSI teyidi |
| Volatilite | ATR tabanlı stop mesafesi ve göreli spread filtresi |
| Risk bazlı lot | Hesap para birimiyle OrderCalcProfit, lot adımına aşağı yuvarlama |
| Koruma emirleri | Emirle birlikte Stop Loss ve Take Profit, tek yönlü trailing stop |
| Portföy kontrolü | Açık risk, azami pozisyon adedi, marjin ve yabancı pozisyon/bekleyen emir engeli |
| Günlük ve zirve kaybı | Hesap özkaynağı üzerinden yeni emir kilidi; demo terminal değişkenlerinde saklanır |
| İzleme | Grafik üstünde sembol durumları, limitler ve son emir yanıtı; Experts/Journal günlükleri |
| Güvenlik | Gerçek hesap kilidi, izleme modu, terminal başına hesapta tek bot örneği |
| Belirsiz emir kilidi | Emirden önce kalıcı kilit, yalnızca korumalı pozisyon ve risk doğrulaması veya açık ret sonrası serbest bırakılır |
| Doğrulama | Ortak C++ risk testleri, sentetik MT5 senaryoları, yapısal kontrol ve GitHub Actions tanımı |

Sembolleri aracı kurumunun MT5 Market Watch / Piyasa İzleme ekranındaki **tam adlarıyla** gir. BTCUSD, XAUUSD, EURUSD gibi isimler örnektir; son ek ve kontrat özellikleri aracı kuruma göre değişebilir. Kod herhangi bir piyasayı veya 7/24 işlem olanağını garanti etmez.

## Strateji ve karar akışı

Bot ilk açılışta önce mevcut mumu gözlemler; ilk defa izlediği sembolde yeni mum gelene kadar emir üretmez. İndikatörler yalnızca tamamlanmış mumlardan (shift 1 ve 2) okunur; yeni mumda en çok bir sinyal değerlendirilir. Mum verisi gecikmişse sinyal atlanır.

### Giriş modu

| `InpEntryMode` | Giriş tetikleyicisi |
|---|---|
| `RT_ENTRY_CROSSOVER` | Hızlı EMA yavaş EMA'yı yeni keser (0.2 sürümüyle aynı strateji) |
| `RT_ENTRY_PULLBACK` | İki kapanmış mumda hızlı/yavaş EMA sıralaması korunurken fiyat hızlı EMA'yı trend yönünde yeni keser |
| `RT_ENTRY_BOTH` (varsayılan) | İki tetikleyiciden herhangi biri |

**Alış:** EMA kesişimi veya yükseliş trendinde fiyatın hızlı EMA'nın altından/eşitinden üstüne geçmesi; son kapanış trend EMA'sının üzerinde, RSI varsayılan 52–70 aralığında ve alış izni açık olmalıdır.

**Satış:** EMA aşağı kesişimi veya düşüş trendinde fiyatın hızlı EMA'nın üstünden/eşitinden altına geçmesi; son kapanış trend EMA'sının altında, RSI varsayılan 30–48 aralığında ve satış izni açık olmalıdır.

Yalnızca trendin sürüyor olması sinyal değildir; yeni kapanmış mumda tetikleyici gerekir. Her iki mod da aynı spread, risk, izin ve pozisyon kontrollerinden geçer. Kombine mod sadece deneysel bir demo varsayılanıdır; farklı piyasalarda kârlılığı veya en iyi parametreleri henüz doğrulanmamıştır. Eski kesişim stratejisini karşılaştırmak için `RT_ENTRY_CROSSOVER` seçilebilir.

ATR döneminin varsayılanı 14'tür. Stop mesafesi varsayılan 2 ATR, hedef 2:1 ödül/risk oranıdır. Stop ve hedef fiyatı tick büyüklüğüne ve aracı kurum stop/freeze seviyelerine göre düzenlenir. Trailing stop yalnızca mevcut stopu iyileştirir; geri gevşetmez. Varsayılanlar sadece tekrarlanabilir demo deneyleri içindir.

![Sinyalden emre geçiş ve engelleme noktaları](docs/images/decision.png)

## Risk yönetimi

Örnek değerler ve dolar hesabı varsayımsaldır. Gerçek finansal risk ölçümü veya performans tahmini değildir.

![1.000 USD örnek hesapta risk bütçesi hesaplaması](docs/images/risk.png)

1. Özkaynak (bakiye + açık pozisyon kâr/zararı) kullanılır. Tüm pozisyonlardan hesaplanan mevcut potansiyel ek stop kaybı portföy, günlük ve toplam kayıp bütçesinden düşülür.
2. İşlem bütçesi, işlem başı limit ve kalan üç risk bütçesinin en küçüğüdür. Bütçe sıfırsa yeni emir yoktur.
3. Minimum lot için olası stop zararı, fiyat kayması varsayımı ve masraf tamponuyla OrderCalcProfit üzerinden hesaplanır. Lot büyüklüğü aşağı yuvarlanır; minimum lot bile bütçeyi aşıyorsa emir açılmaz.
4. Lot, kontrat/symbol min-maks/adım ve hacim limitiyle sınırlandırılır; OrderCalcProfit ikinci kez çağrılarak bulunan hacim doğrulanır. OrderCalcMargin ile tahmini ek marjin serbest marjinin ayarlanan oranını aşarsa emir atlanır.
5. Günlük kayıp kilidi, aracı kurumun gününde botun ilk güvenilir gözlemindeki özkaynağı baz alır; limit görülürse gün bitene kadar yeni emir vermez. Günlük kilit ertesi sunucu gününde sıfırlanır.
6. Zirve kaybı kilidi, gözlenen en yüksek özkaynağı baz alır. Kilit bir kez tetiklenince sonraki gün otomatik açılmaz. Demo hesapta kalıcı terminal değişkenleriyle saklanır.
7. Bot kendisine ait ve tanıdığı sembollere ait olmayan pozisyon veya herhangi bir bekleyen emir algılarsa yeni pozisyon açmaz. Stop/target bulunmayan kendi pozisyonunda yeni emirleri durdurur ve demo pozisyonu kapatmayı dener. Bu kapatma başarısız olabilir; Journal kontrol edilmelidir.

8. Emir yollanmadan önce kalıcı bir giriş kilidi yazılır. Broker açıkça reddederse veya gerçekleşen pozisyon SL/TP, miktar ve gerçek açılış fiyatıyla risk bütçesine uygun doğrulanırsa kilit temizlenir. Zaman aşımı, bağlantı sorunu, belirsiz/PLACED yanıt, görünmeyen pozisyon veya gerçekleşme sonrası bütçe aşımında kilit korunur; başka sembole emir gönderilmez ve yeniden başlatma da kilidi temizlemez. Açık pozisyonların koruma yönetimi devam eder. Demo History/Journal ile durum incelenmeden yeni deneme başlatılmaz.

**Önemli ayrım:** Günlük/zirve kilidi mevcut pozisyonları zorla kapatmaz; SL/TP ve trailing yönetimi sürer. Fiyat boşluğu, komisyon, swap, fiyat kayması, ağ kesintisi, stop emrinin reddi ve likidite nedenleriyle gerçekleşen kayıp hedeflenen riskin üzerinde olabilir. Tam kapsamlı risk denetimi değildir. Aynı demo hesapta başka EA veya manuel işlem kullanmamak gerekir.

## Telefonla kurulum

MT5 mobil uygulaması hesap takibi içindir; MQL5 EA çalıştırmak ve derlemek için MT5 masaüstü/MetaEditor gerekir. Windows VPS kullanarak fiziksel bilgisayarı sürekli açık tutmaya gerek kalmaz. VPS bu projeyle birlikte satın alınmaz veya kurulmaz.

1. Proje dosyalarını indir. Ücretsiz deneme için önce masaüstü MT5'e (kendi bilgisayarın veya erişebildiğin Windows sunucusu) bağlan. Telefon üzerinden uzak masaüstü uygulaması kullanabilirsin.
2. Masaüstü MT5'te bir **demo** hesap kullan; gerçek hesapla deneme yapma. Hesap açma şartlarını aracı kurumdan kontrol et.
3. MT5 menüsünde **File → Open Data Folder** seç. Projedeki `MQL5/Experts/RiskTrend/` klasörünü MT5 veri klasöründeki `MQL5/Experts/` altına kopyala.
4. MetaEditor'ı **F4** ile aç. `RiskTrend.mq5` dosyasını seç; **F7 / Compile** tuşuna bas. Hata ve uyarıları kontrol et; derleme başarılı olmazsa çalıştırma.
5. MT5 Piyasa İzleme ekranında izleyeceğin sembolleri göster. Navigator → Expert Advisors → RiskTrend'i bir grafiğe sürükle. EA için `InpSymbols` alanına tam sembol adlarını virgülle ayırarak yaz; boş bırakırsan yalnızca açık grafikteki sembolü kullanır.
6. İlk açılışta `InpEnableEntries=false` ile izleme modunda başla. Bu ayar yalnızca yeni girişleri engeller; varsa botun mevcut pozisyonlarının koruma yönetimi sürer. Grafik üstünde `MONITOR ONLY` durumunu ve sembol verilerini kontrol et.
7. Önce **Strategy Tester (Ctrl+R)** ile backtest ve hata kontrollerini yap. Daha sonra yalnızca demo hesapta `InpEnableEntries=true`, Algo Trading ve EA işlem izni ile kontrollü sanal işlem testi yapılabilir.
8. Telefonunda MT5 mobil uygulamasına aynı demo hesabı ekle; pozisyonları telefondan takip et. Botu değiştirmek, kapatmak ve grafik üstü paneli görmek için uzak masaüstü bağlantısında MT5'e geri dön.

VPS'in sürekli açık ve bağlantıda kalması, MT5'in çalışır durumda ve işlem izninin etkin olması gerekir. Telefonun ekranını kapatmak VPS'i durdurmaz; oturumu kapatmak veya Windows sunucusunu kapatmak ise botu durdurabilir.

## Parametreler

| Ayar | Varsayılan | İşlev |
|---|---:|---|
| `InpSymbols` | boş | Grafik sembolü veya 1–12 sembolün CSV listesi |
| `InpTF` | H1 | Sinyal zaman dilimi |
| `InpFastEMA` / `InpSlowEMA` / `InpTrendEMA` | 20 / 50 / 200 | Trend EMA dönemleri |
| `InpRSIPeriod` / `InpATRPeriod` | 14 / 14 | RSI ve ATR dönemleri |
| `InpEntryMode` | `RT_ENTRY_BOTH` | Kesişim, geri çekilme veya ikisi |
| `InpRSIBuyMin` / `InpRSIBuyMax` | 52 / 70 | Alış için dahil RSI aralığı |
| `InpRSISellMin` / `InpRSISellMax` | 30 / 48 | Satış için dahil RSI aralığı |
| `InpAllowLong` / `InpAllowShort` | true / true | Alış ve satış sinyallerine ayrı izin |
| `InpEnableEntries` | **false** | Yalnızca demo veya tester için manuel emir izni |
| `InpRiskPct` | %0,50 | İşlem başına hedeflenen risk üst sınırı |
| `InpPortfolioPct` | %1,50 | Toplam tahmini açık risk üst sınırı |
| `InpDailyLossPct` | %2 | Günlük özkaynak düşüşü kilidi |
| `InpDrawdownPct` | %8 | Zirveden düşüşte kalıcı kilit |
| `InpMaxPositions` | 2 | Hesapta botun azami açık pozisyon sayısı |
| `InpMaxLot` | 1 | Tek emirde ilave sabit lot tavanı |
| `InpMaxFreeMarginPct` | %20 | Serbest marjinden yeni işlem için ayrılan azami oran |
| `InpCostBufferPct` | %10 | Tahmini stop zararına ek maliyet tamponu; garanti değil |
| `InpStopATR` | 2 | Başlangıç stop uzaklığı, ATR katı |
| `InpRewardRisk` | 2 | Başlangıç hedef/stop mesafe oranı |
| `InpMaxSpreadATR` | 0,15 | Spread / ATR azami oranı |
| `InpDeviationPoints` | 10 | İstenen fiyat sapması, point (pip değil) |
| `InpMaxTickAgeSec` | 120 | Bayat fiyatı engelleme süresi |
| `InpMaxSignalDelaySec` | 300 | Yeni mumdan itibaren azami sinyal gecikmesi |
| `InpTrailing` | true | Trailing stop açık |
| `InpTrailStartATR` / `InpTrailATR` | 1,5 / 2 | Trailing başlangıcı ve mesafesi, ATR katı |
| `InpMagic` | 26012001 | Botun pozisyon tanımlama numarası |

RSI aralıkları 0–100 içinde, sıralı ve birbirinden ayrık olmalıdır (satış üst sınırı alış alt sınırından düşük). En az bir yön açık olmalıdır. EMA, RSI ve ATR dönemleri 2–2000 arasında doğrulanır; ısınma için en uzun indikatör dönemine üç mum eklenir. Sonsuz ve geçersiz sayısal ayarlar reddedilir. Risk yüzdeleri ve varsayılan limitler 0.2 ile aynıdır. Ayarların daha yüksek veya daha düşük olması kârlılık anlamına gelmez. Bu değerlerin hiçbiri gerçek para için öneri değildir.

## Test ve doğrulama

### Bu sürümde çalıştırılan kontroller

```bash
bash tests/run.sh
```

- C++ ile MQL5 EA'nın da dahil ettiği `RiskMath.mqh` dosyasındaki gerçek saf matematik fonksiyonları test edilir. 2.040 assertion: lot adımları, minimum lot, işlem/portföy/günlük/zirve bütçesi, limit eşikleri ve trend sinyalleri.
- Python ile 22 yapısal kaynak kontrolü: demo kilidi, varsayılan emir izni, SL/TP, hesap bazlı risk, tek örnek kilidi, günlük/zirve saklama ve sunucu yanıtı gibi kontroller.
- 52 sentetik işlem senaryosu ve 210 assertion: ana EA kodunun hafif C++ sözdizimi adaptasyonu ile deterministik mock MT5 API üzerinde çalıştırılması. Gerçek terminal, piyasa verisi veya performans testi değildir.
- [Sürüm 0.3 test raporu ve düzeltilen hatalar](docs/TEST_RESULTS.md).
- Bunlar MQL5 derleme testi veya backtest değildir.
- GitHub Actions yapılandırması aynı kontrolleri push/PR olaylarında çalıştıracak şekilde eklenmiştir; bu sürümün çevrim içi koşusu Actions sekmesinden doğrulanmalıdır.

### MT5 üzerinde yapılacak kontroller

[Demo test planı ve kabul kriterleri](docs/TEST_PLAN.md) dosyasını sırayla izle. İlk backtestte tek sembol, yeterli geçmiş veri ve mümkünse **Every tick based on real ticks** kullan. Aynı dönemle optimizasyon ve performans değerlendirmesi yapma. İşlem sayısı, maksimum özkaynak düşüşü, profit factor, komisyon/swap ve hatalı emirler birlikte değerlendirilmelidir. Sonuçlar sadece geçmişe dönük simülasyondur.

## Dosya yapısı

```text
MQL5/Experts/RiskTrend/
  RiskTrend.mq5       Ana Expert Advisor
  RiskMath.mqh        Paylaşılan risk ve sinyal fonksiyonları
docs/
  images/             Özgün açıklayıcı PNG şemaları
  diagrams/           Şemaların Graphviz kaynakları
  TEST_PLAN.md        Derleme, backtest ve demo kabul listesi
  TEST_RESULTS.md     Gerçekleştirilen yerel test sonuçları
tests/
  risk_math_test.cpp  Ortak fonksiyonların birim testleri
  source_checks.py    Yapısal kaynak doğrulamaları
  ea_scenarios.cpp    Ana EA için sentetik senaryolar
  mock_mt5.hpp        Sınırlı, deterministik MT5 test doubles
  translate_ea.py     MQL5 → C++ sınırlı sözdizimi adaptörü
  run.sh              Test komutu
.github/workflows/
  checks.yml          Taşınabilir test otomasyonu
```

## Sınırlamalar ve sonraki adımlar

- MetaEditor ve MT5 terminali bu geliştirme ortamında bulunmadığı için henüz gerçek MQL5 derlemesi veya broker yürütme testi yapılmadı.
- Demo ve tester dışında işlem açmaz. Gerçek hesap için sürüm yoktur. Telefon uygulamasının içinde EA çalışmaz.
- Demo taraması 1 saniyelik timer ile çalışır; Strategy Tester'da ana grafik OnTick olaylarına bağlıdır. Birçok sembolün zaman senkronizasyonu, kotasyonlar ve işlem saatleri broker'a bağlıdır. Çok sembollü test ayrı doğrulanmalıdır.
- Günlük başlangıç ve zirve, botun gözlemlediği özkaynağa dayanır; bot kapalıyken görülen gün içi değerleri yeniden oluşturmaz. Para yatırma/çekme veya başka bot/terminal işlemleri hesabı bozabilir. MT5 terminal global değişkenleri son erişimden yaklaşık dört hafta sonra silinebilir; terminal taşıması, silme veya çoklu sunucu arasında risk durumu otomatik aktarılmaz. Tek demo hesap, tek terminal kullan.
- 0.1 sürümünden kalan eski/eksik terminal durum şeması 0.2 ve 0.3 tarafından güvenli biçimde reddedilir. Önceki terminal değişkenlerini silerek kilidi sıfırlama; yeni bir ayrı demo hesabıyla ve test planıyla ilerle.
- Açılış ve stop kapatma işlemlerinde boşluk, kısmi gerçekleşme veya broker reddi olabilir. Gönderilen emir kabul edilse bile pozisyonun açıldığı kesin değildir; konsol ve Journal kontrol edilmelidir. Bekleyen emir varsa yeni giriş engellenir. Trailing stop ağ/terminal çalışırken güncellenir.
- MT5 grafiği üzerindeki metin paneli vardır; mobil bağımsız panel, Telegram bildirimleri, ekonomik haber takvimi filtresi ve otomatik VPS kurulumu henüz eklenmemiştir.
- Piyasa verisi, gerçek hesap kimliği, parola, API anahtarı ve aracı kurum bilgileri bu depoya eklenmemelidir.

### Resmî dokümantasyon

- [MQL5 hesap özellikleri ve demo hesap modu](https://www.mql5.com/en/docs/constants/environment_state/accountinformation)
- [OrderCalcProfit](https://www.mql5.com/en/docs/trading/ordercalcprofit)
- [OrderCalcMargin](https://www.mql5.com/en/docs/trading/ordercalcmargin)
- [CTrade PositionModify ve sunucu yanıtı](https://www.mql5.com/en/docs/standardlibrary/tradeclasses/ctrade/ctradepositionmodify)
- [MT5 Strategy Tester](https://www.metatrader5.com/en/terminal/help/algotrading/testing)
- [Terminal global değişkenleri](https://www.mql5.com/en/docs/globals)
