# RiskTrend — MetaTrader 5 Demo Expert Advisor

**Çok sembollü trend takibi • MQL5 • Risk yönetimi • Yalnızca demo / Strategy Tester**

RiskTrend, MT5 üzerinde otomatik işlem mekanizmasını öğrenmek ve trend stratejilerini sanal bakiyeyle test etmek için yazılmış özgün bir Expert Advisor (EA) prototipidir. Gerçek ve yarışma hesaplarında açılmayı reddeder; varsayılan olarak yeni emir göndermez. Bu yazılım bir yatırım önerisi veya kâr garantisi değildir.

> **Sürüm: 0.8 / eğitim amaçlı prototip.** Altı yeni piyasada 68.285 H1 mumdan 15.826 tamamlanmış H4 grup üretildi; 8 aday ve 3 maliyet senaryosu incelendi. Seçim kapısını hiçbir aday geçmedi, risk varsayılanları korunuyor. Demo için yerel heartbeat ve Windows gözlem görevi eklendi. [v0.8 araştırma raporu](docs/RESEARCH_V08.md) · [VPS planı](docs/VPS_RUNBOOK.md). [v0.8 gerçek MetaEditor derlemesi ve Windows gözlem testleri](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53038757626) başarılı (0 hata, 0 uyarı); aynı koşuda tester yeniden rapor üretmedi. Gerçek broker raporu ve Pine Editor doğrulaması ayrı kabul kapılarıdır. **CI düzeltmesi (1 Ocak 2027):** [kontrollü tanılama ve demo bağlantısı kanıtı](docs/MT5_TESTER_DIAGNOSIS.md); temiz Windows runner’da demo oturumu olmadığı doğrudan ölçüldü. Gerçek tester raporu olmadan başarılı sayılmaz. Demo bağlantısı ve geçmiş veri yükleme daha sonra doğrulandı; EURUSD/H4 için gerçek rapor oluştu, gerçek tick modeli günlüklerle doğrulandı. Tam dönem (2025.01.01–2026.12.30) 27 Mayıs 2025 tarihli 599 dakikalık broker tick boşluğu nedeniyle katı kabulden geçmedi ([kanıt](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53131612305/artifacts/18397064927)). **İlk katı gerçek tick doğrulaması başarılı:** [2025.05.28–2026.12.30 EURUSD/H4](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53131911880), %100 history quality, 63.654.341 tick, 48 simüle işlem, sıfır geri dönüş bildirimi. Gerçek rapor doğrulandı; bu tam dönem veya kârlılık onayı değildir. [Telefondan aynı testin tekrarı](docs/MT5_TESTER_DIAGNOSIS.md#6-kök-neden-27-mayıs-2025-eurusd-tick-geçmişindeki-boşluk).

> **Çoklu piyasa doğrulaması:** [EURUSD, GBPUSD, XAUUSD ve US500 için gerçek MT5 raporları, güvenli performans tablosu ve demo gözlem kanıtı](docs/MULTI_MARKET_VALIDATION.md). 2025.05.28–2026.12.30 ortak pencere; dört raporda %100 history quality ve sıfır fallback bildirimi. GBPUSD ve US500 zarar gösterdi, kârlılık garantisi yok. 110 saniyelik gerçek demo EA gözlemi geçti; 7/24 çalışma/forward emir testi değildir. **2 Ocak 2027:** Windows masaüstü kurulumu ve ilk sağlıklı salt okunur örnek [belgelendi](docs/WINDOWS_DEMO_SETUP.md#ilk-yerel-gözlem--2-ocak-2027); 168 saatlik kayıt kabulü henüz tamamlanmadı. **TradingView gerçek Pine v6 derlemesi ve AAPL, EURUSD, BTCUSD, USOIL H4 görsel kontrolleri başarılı;** gösterge özel olarak kaydedildi. H4 Bar Replay Basic planla engelli. Broker veri kısıtları belgede açık.

![RiskTrend mimarisi: telefon, VPS, demo sunucu, sinyal ve risk motoru](docs/images/architecture.png)

## İçindekiler

- [Özellikler](#özellikler)
- [Strateji ve karar akışı](#strateji-ve-karar-akışı)
- [Kanal araştırması ve yöntemler](docs/CHANNEL_RESEARCH.md)
- [Analiz programları ve genişletilmiş araştırma (v0.5)](docs/PLATFORMS.md)
- [TradingView göstergesi ve kurulum](TradingView/README.md)
- [Geçmiş piyasa verisi deneyi (v0.4)](docs/MARKET_REPLAY.md)
- [v0.8 H4 araştırması ve demo operasyonu](docs/RESEARCH_V08.md)
- [v0.7 seans piyasaları araştırması](docs/RESEARCH_V07.md)
- [VPS demo işletim planı](docs/VPS_RUNBOOK.md)
- [v0.6 çok yıllı ileri test ve parametre araştırması](docs/RESEARCH_V06.md)
- [Gerçek MetaEditor, MT5 ve Pine doğrulama adımları](docs/NATIVE_VALIDATION.md)
- [Strategy Tester hatası: kanıtlar ve ücretsiz demo doğrulama akışı](docs/MT5_TESTER_DIAGNOSIS.md)
- [Çoklu piyasada gerçek MT5 testleri ve performans tablosu](docs/MULTI_MARKET_VALIDATION.md)
- [Risk yönetimi](#risk-yönetimi)
- [Telefonla kurulum](#telefonla-kurulum)
- [Windows masaüstü demo kurulum paketi](docs/WINDOWS_DEMO_SETUP.md)
- [Parametreler](#parametreler)
- [Test ve doğrulama](#test-ve-doğrulama)
- [Dosya yapısı](#dosya-yapısı)
- [Sınırlamalar ve sonraki adımlar](#sınırlamalar-ve-sonraki-adımlar)

## Özellikler

| Özellik | Açıklama |
|---|---|
| Çok sembol | Tek grafik üzerinde en çok 12 aracı-kurum sembolü; Forex, altın, kripto, endeks, emtia ve uygun diğer MT5 sözleşmeleri |
| Zaman dilimi | Varsayılan H4, üst zaman dilimi D1; giriş ayarından değiştirilebilir |
| Trend | SMA 50/200, kapalı mumla kırılım/retest, destek-direnç, trend çizgisi, RSI uyumsuzluğu, ikili formasyonlar; eski EMA modu korunur |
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

### Yeni varsayılan: teknik yapı modu

Kamuya açık Baran Özcan kanalındaki üç zaman damgalı video transkripti, kanal paylaşımları ve kamuya açık kurs müfredatı incelendi. Sonuç: [kaynaklar ve ayrıntılı yöntem–algoritma eşlemesi](docs/CHANNEL_RESEARCH.md). Bu proje kanalın resmî botu değildir; ölçülebilir kurallar RiskTrend'in kendi deneysel tasarımıdır.

![H4 / D1 teknik analiz karar akışı](docs/images/technical.png)

`InpStrategy=RT_STRATEGY_TECHNICAL` ile H4 SMA50/200, yatay seviyeler, iki onaylı pivottan trend çizgisi, ikili dip/tepe ve RSI uyumsuzluğu kullanılır. D1 SMA50/200 yönü ve H4 RSI aralığı zorunludur. Çanak-kulp ve ters çanak-kulp geometrik yaklaşımı seçilebilir ancak varsayılan kapalıdır. D1 referans sembolü ve haftalık RSI filtresi isteğe bağlıdır. Formasyonlar yalnızca **yeni** kırılım veya retest sonrası adaydır; yalnız formasyonun görünmesi yeterli değildir.

Başlangıç stopu ATR ve geçerli yapısal pivotun daha geniş olanından hesaplanır, 4 ATR'yi aşarsa yeni işlem açılmaz. Her durumda aynı risk motoru ve broker SL/TP kullanılır. Diğer veri kaynakları bulunmadan dominans/DXY/TOTAL/temel analiz otomatik hesaplanmaz; kademeli çıkış henüz uygulanmadı.

### Eski EMA modu (0.3)

`InpStrategy=RT_STRATEGY_EMA` ve eski H1 davranışı için `InpTF=PERIOD_H1` seç. Aşağıdaki giriş modu yalnızca EMA stratejisine aittir.

| `InpEntryMode` | Giriş tetikleyicisi |
|---|---|
| `RT_ENTRY_CROSSOVER` | Hızlı EMA yavaş EMA'yı yeni keser (0.2 sürümüyle aynı strateji) |
| `RT_ENTRY_PULLBACK` | İki kapanmış mumda hızlı/yavaş EMA sıralaması korunurken fiyat hızlı EMA'yı trend yönünde yeni keser |
| `RT_ENTRY_BOTH` (varsayılan) | İki tetikleyiciden herhangi biri |

**Alış:** EMA kesişimi veya yükseliş trendinde fiyatın hızlı EMA'nın altından/eşitinden üstüne geçmesi; son kapanış trend EMA'sının üzerinde, RSI varsayılan 52–70 aralığında ve alış izni açık olmalıdır.

**Satış:** EMA aşağı kesişimi veya düşüş trendinde fiyatın hızlı EMA'nın üstünden/eşitinden altına geçmesi; son kapanış trend EMA'sının altında, RSI varsayılan 30–48 aralığında ve satış izni açık olmalıdır.

Yalnızca trendin sürüyor olması sinyal değildir; yeni kapanmış mumda tetikleyici gerekir. Her iki mod da aynı spread, risk, izin ve pozisyon kontrollerinden geçer. Kombine mod eski EMA stratejisinin deneysel varsayılanıdır; farklı piyasalarda kârlılığı veya en iyi parametreleri henüz doğrulanmamıştır. Eski kesişim stratejisini karşılaştırmak için `RT_ENTRY_CROSSOVER` seçilebilir.

ATR döneminin varsayılanı 14'tür. Stop mesafesi varsayılan 2 ATR, hedef 2:1 ödül/risk oranıdır. Stop ve hedef fiyatı tick büyüklüğüne ve aracı kurum stop/freeze seviyelerine göre düzenlenir. Trailing stop yalnızca mevcut stopu iyileştirir; geri gevşetmez. Varsayılanlar sadece tekrarlanabilir demo deneyleri içindir.

![Sinyalden emre geçiş ve engelleme noktaları](docs/images/decision.png)

## v0.7 seans araştırması

![Dört seans piyasasında stres maliyeti karşılaştırması](docs/images/session-research-v07.png)

Forex, altın vadeli, S&P 500 vadeli ve AAPL için H1 OHLC verisiyle 2025 seçim / 2026 ileri kontrolü tamamlandı. [Sonuçlar, veri kapsamı ve sınırlamalar](docs/RESEARCH_V07.md). Varsayılan H4 EA’ya araştırma adayları aktarılmadı.

## v0.8 — yeni H4 aday araştırması

![Altı piyasada H4 net R karşılaştırması](docs/images/h4-research-v08.png)

Yeni strateji adayları yalnız çevrimdışı araştırma araçlarında; EA giriş mantığına aktarılmadı. [288 sonuç ve yöntem](docs/RESEARCH_V08.md).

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
| `InpTF` | H4 | Sinyal zaman dilimi; eski EMA modu için H1 seçilebilir |
| `InpStrategy` | `RT_STRATEGY_TECHNICAL` | Yeni teknik yapı veya eski EMA stratejisi |
| `InpFastEMA` / `InpSlowEMA` / `InpTrendEMA` | 20 / 50 / 200 | Trend EMA dönemleri |
| `InpRSIPeriod` / `InpATRPeriod` | 14 / 14 | RSI ve ATR dönemleri |
| `InpEntryMode` | `RT_ENTRY_BOTH` | Yalnız eski EMA modu: kesişim, geri çekilme veya ikisi |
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

### Teknik yapı parametreleri

| Ayar | Varsayılan | İşlev |
|---|---:|---|
| `InpContextTF` | D1 | Girişten büyük zaman dilimi, zorunlu MA trendi |
| `InpTechFastMA` / `InpTechSlowMA` | 50 / 200 | SMA dönemleri, H4 ve D1 için |
| `InpLookback` / `InpPivotWing` | 80 / 2 | Kapalı mum penceresi ve pivot iki yan komşusu (24–128 mum) |
| `InpLevelToleranceATR` / `InpPatternDepthATR` | 0,25 / 1 | ATR cinsinden seviye yakınlığı ve formasyon derinliği |
| `InpGoldenCross` / `InpMAPullback` | true / true | MA kesişimi ve geri dönüş |
| `InpLevelBreakRetest` / `InpTrendlineBreak` | true / true | Yatay seviye ve eğimli çizgi kırılımı |
| `InpDoublePattern` / `InpCupHandle` | true / false | İkili dip/tepe, deneysel çanak-kulp |
| `InpHeadShoulders` / `InpTriangles` | false / false | OBO/TOBO ve simetrik üçgen kırılımı (isteğe bağlı) |
| `InpCandleMode` | `RT_CANDLE_OFF` | Doji engeli, yönlü mum veya üç yöntem teyidi |
| `InpRSIDivergence` / `InpRequireDivergence` | true / false | Uyumsuzluk tespiti ve zorunluluk tercihi |
| `InpMinRSIDifference` / `InpDivergenceMaxAge` | 3 / 16 | En az RSI puan farkı ve pivot yaşı (mum) |
| `InpMinConfirmations` | 1 | Taze tetikleyici + aile puanı (1–3); D1 ve RSI ayrıca zorunlu |
| `InpUseWeeklyRSI` | false | İsteğe bağlı kapalı haftalık RSI guard |
| `InpWeeklyBuyFloor` / `InpWeeklySellCeiling` | 37 / 63 | Aktif haftalık filtrenin alış alt / satış üst eşiği |
| `InpReferenceSymbol` | boş | İsteğe bağlı broker referans sembolü; ör. yalnız altcoin grubu için BTC |
| `InpMacroSymbol1` / `2` / `3` | boş | Broker'daki isteğe bağlı üç dış piyasa sembolü |
| `InpMacroMode1` / `2` / `3` | `RT_MACRO_OFF` | Kapalı, aynı yön veya ters yön; veri yoksa giriş engellenir |
| `InpStructureStop` | true | Geçerli pivotun arkasında başlangıç stopu; yoksa giriş yok |
| `InpStructureBufferATR` / `InpMaximumStopATR` | 0,25 / 4 | Pivot tamponu ve maksimum başlangıç stopu |

RSI aralıkları 0–100 içinde, sıralı ve birbirinden ayrık olmalıdır (satış üst sınırı alış alt sınırından düşük). En az bir yön açık olmalıdır. EMA, RSI ve ATR dönemleri 2–2000 arasında doğrulanır; ısınma için en uzun indikatör dönemine üç mum eklenir. Sonsuz ve geçersiz sayısal ayarlar reddedilir. Risk yüzdeleri ve varsayılan limitler 0.2 ile aynıdır. Ayarların daha yüksek veya daha düşük olması kârlılık anlamına gelmez. Bu değerlerin hiçbiri gerçek para için öneri değildir.

## Test ve doğrulama

**Native MetaEditor:** [Windows derleme koşusu](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53015733492) başarılı (0 hata, 0 uyarı). [EX5 + derleme logu (GitHub Actions artifact)](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53015733492/artifacts/18350183214). İndirilebilir artifact GitHub oturumu ve saklama süresine bağlıdır.

**v0.6 sonuçları:** 2022 ısınma, 2023–2025 seçim yılları, 2024–2026 ayrı ileri test. Üç dönem de aday seçemedi; sonuçlar gizlenmedi ve varsayılan risk ayarları değiştirilmedi.

![Semboller arası bağımsız ileri dönem R sonuçları](docs/images/research-v06.png)

[Detaylı rapor](docs/RESEARCH_V06.md) ve [tüm aday sonuçları](docs/research-v06/candidate_results.csv). Tarihsel spot OHLC simülasyonu, MT5 broker backtest değil.

### Bu sürümde çalıştırılan kontroller

```bash
bash tests/run.sh
```

- C++ ile MQL5 EA'nın da dahil ettiği `RiskMath.mqh` dosyasındaki gerçek saf matematik fonksiyonları test edilir. 2.040 assertion: lot adımları, minimum lot, işlem/portföy/günlük/zirve bütçesi, limit eşikleri ve trend sinyalleri.
- v0.4 `TechnicalMath.mqh` temelinde 36 assertion: pivot, retest, trend çizgisi, ikili formasyon, RSI uyumsuzluğu ve çanak-kulp.
- Python ile 33 MQL5 yapısal kaynak kontrolü ve 7 Pine yapısal kontrolü: demo kilidi, varsayılan emir izni, SL/TP, hesap bazlı risk, tek örnek kilidi, günlük/zirve saklama ve sunucu yanıtı gibi kontroller.
- 79 sentetik işlem senaryosu ve 308 assertion: ana EA kodunun hafif C++ sözdizimi adaptasyonu ile deterministik mock MT5 API üzerinde çalıştırılması. Gerçek terminal, piyasa verisi veya performans testi değildir.
- `extended_math_test.cpp`: 28 ek OBO/TOBO, üçgen, mum ve dış piyasa kontrolü.
- `session_replay_test.cpp` ve `session_history_test.py`: seans boşlukları, günlük veri kullanılabilirliği, stop önceliği, veri karantinası ve kronolojik seçim.
- `research_replay_test.cpp`: 30 replay model kontrolü; `walk_forward_test.py`: 10 veri ve kronolojik aday seçimi testi.
- [Windows native derleme denemeleri ve platform kabul listesi](docs/NATIVE_VALIDATION.md).
- [Sürüm 0.4 test raporu ve düzeltilen hatalar](docs/TEST_RESULTS.md).
- [ETH/USD H4 ve BTC/USD H1 gerçek geçmiş mumlarıyla sınırlı çevrimdışı karşılaştırma](docs/MARKET_REPLAY.md). Bu yalnızca sinyal ve sabit SL/TP deneyi; MT5 backtest değildir.
- Bunlar MQL5 derleme testi veya broker doğrulaması değildir.
- GitHub Actions yapılandırması aynı kontrolleri push/PR olaylarında çalıştıracak şekilde eklenmiştir; bu sürümün çevrim içi koşusu Actions sekmesinden doğrulanmalıdır.

### MT5 üzerinde yapılacak kontroller

[Demo test planı ve kabul kriterleri](docs/TEST_PLAN.md) dosyasını sırayla izle. İlk backtestte tek sembol, sinyal periyoduna ek en az 202 kapalı D1 mum, yeterli geçmiş veri ve mümkünse **Every tick based on real ticks** kullan. Aynı dönemle optimizasyon ve performans değerlendirmesi yapma. İşlem sayısı, maksimum özkaynak düşüşü, profit factor, komisyon/swap ve hatalı emirler birlikte değerlendirilmelidir. Sonuçlar sadece geçmişe dönük simülasyondur.

## Dosya yapısı

```text
MQL5/Experts/RiskTrend/
  RiskTrend.mq5       Ana Expert Advisor
  RiskMath.mqh        Paylaşılan risk ve eski EMA fonksiyonları
  TechnicalMath.mqh   Özgün teknik analiz fonksiyonları
  CandleMath.mqh      Mum ve dış piyasa teyidi
docs/
  images/             Özgün açıklayıcı PNG şemaları
  diagrams/           Şemaların Graphviz kaynakları
  CHANNEL_RESEARCH.md Kanal kaynakları ve algoritma eşlemesi
  MARKET_REPLAY.md    v0.4 OHLC karşılaştırması
  RESEARCH_V06.md     Çok yıllı ileri test ve aday araştırması
  NATIVE_VALIDATION.md Gerçek platform doğrulama adımları
  research-v06/       CSV sonuçları ve veri manifestosu
  TEST_PLAN.md        Derleme, backtest ve demo kabul listesi
  TEST_RESULTS.md     Gerçekleştirilen yerel test sonuçları
TradingView/
  RiskTrend_Analysis.pine  Pine v6 grafik yardımcısı
  watchlist_example.txt    Araştırma izleme listesi
  README.md               Kurulum ve kapsam
tests/
  risk_math_test.cpp  Ortak fonksiyonların birim testleri
  technical_math_test.cpp Teknik kuralların birim testleri
  extended_math_test.cpp Yeni formasyon ve mum testleri
  source_checks.py    Yapısal kaynak doğrulamaları
  ea_scenarios.cpp    Ana EA için sentetik senaryolar
  mock_mt5.hpp        Sınırlı, deterministik MT5 test doubles
  translate_ea.py     MQL5 → C++ sınırlı sözdizimi adaptörü
  run.sh              Test komutu
tools/
  market_replay.cpp   Eski çevrimdışı OHLC karşılaştırması
  download_history.py Kamuya açık spot mum indirici
  research_replay.cpp Yeni aday ve maliyet karşılaştırması
  walk_forward.py     Önceki yıl ile seçim / sonraki yıl kontrolü
  compile_metaeditor.ps1 Kurulu native MetaEditor ile gerçek derleme
.github/workflows/
  checks.yml          Taşınabilir test otomasyonu
  native-metaeditor.yml Deneysel Windows native derleme
```

## Sınırlamalar ve sonraki adımlar

- Linux çalışma alanında MT5 yoktur; Windows GitHub Actions üzerinden gerçek MetaEditor derlemesi 0 hata/0 uyarı ile doğrulandı. Native Strategy Tester 2025.05.28–2026.12.30 EURUSD, GBPUSD, XAUUSD, US500 için gerçek broker raporlarını doğruladı ve performans metriklerini ölçtü. Kârlılık, tam aralık, kripto/enerji verisi, 7/24 demo forward ve TradingView H4 Bar Replay ayrı kalan kabul kapılarıdır; Pine Editor gerçek derlemesi ve dört grafik smoke testi başarılıdır.
- Demo ve tester dışında işlem açmaz. Gerçek hesap için sürüm yoktur. Telefon uygulamasının içinde EA çalışmaz.
- Demo taraması 1 saniyelik timer ile çalışır; Strategy Tester'da ana grafik OnTick olaylarına bağlıdır. Birçok sembolün zaman senkronizasyonu, kotasyonlar ve işlem saatleri broker'a bağlıdır. Çok sembollü test ayrı doğrulanmalıdır.
- Günlük başlangıç ve zirve, botun gözlemlediği özkaynağa dayanır; bot kapalıyken görülen gün içi değerleri yeniden oluşturmaz. Para yatırma/çekme veya başka bot/terminal işlemleri hesabı bozabilir. MT5 terminal global değişkenleri son erişimden yaklaşık dört hafta sonra silinebilir; terminal taşıması, silme veya çoklu sunucu arasında risk durumu otomatik aktarılmaz. Tek demo hesap, tek terminal kullan.
- 0.1 sürümünden kalan eski/eksik terminal durum şeması 0.2 ve sonraki sürümler tarafından güvenli biçimde reddedilir. Önceki terminal değişkenlerini silerek kilidi sıfırlama; yeni bir ayrı demo hesabıyla ve test planıyla ilerle.
- Açılış ve stop kapatma işlemlerinde boşluk, kısmi gerçekleşme veya broker reddi olabilir. Gönderilen emir kabul edilse bile pozisyonun açıldığı kesin değildir; konsol ve Journal kontrol edilmelidir. Bekleyen emir varsa yeni giriş engellenir. Trailing stop ağ/terminal çalışırken güncellenir.
- MT5 grafiği üzerindeki metin paneli vardır; mobil bağımsız panel, Telegram bildirimleri, ekonomik haber takvimi filtresi henüz eklenmemiştir. Windows salt gözlem görevi ve yerel demo heartbeat kullanıcının masaüstünde çalışmaya başladı; sürekli gözlem kabulü bekleniyor. VPS kullanılmadı.
- Piyasa verisi, gerçek hesap kimliği, parola, API anahtarı ve aracı kurum bilgileri bu depoya eklenmemelidir.

### Resmî dokümantasyon

- [MQL5 hesap özellikleri ve demo hesap modu](https://www.mql5.com/en/docs/constants/environment_state/accountinformation)
- [OrderCalcProfit](https://www.mql5.com/en/docs/trading/ordercalcprofit)
- [OrderCalcMargin](https://www.mql5.com/en/docs/trading/ordercalcmargin)
- [CTrade PositionModify ve sunucu yanıtı](https://www.mql5.com/en/docs/standardlibrary/tradeclasses/ctrade/ctradepositionmodify)
- [MT5 Strategy Tester](https://www.metatrader5.com/en/terminal/help/algotrading/testing)
- [Terminal global değişkenleri](https://www.mql5.com/en/docs/globals)
