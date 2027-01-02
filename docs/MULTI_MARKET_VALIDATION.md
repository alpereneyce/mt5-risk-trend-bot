# Gerçek MT5 doğrulaması — çoklu piyasa, performans ve demo gözlem (1 Ocak 2027)

RiskTrend v0.8 EA stratejisi ve risk ayarları değişmedi. Bütün deneyler eğitim amaçlı, sanal bakiye ile; gerçek veya canlı demo emirleri gönderilmez. GitHub Actions host runner'ı geçicidir, ücretsiz standart ortam kullanılır; ücretli VPS veya veri hizmeti alınmaz.

## Önceden belirlenmiş deney planı

- Başlangıç/bitiş tüm piyasalar için eşit: 2025.05.28–2026.12.30 (önceki EURUSD veri boşluğu nedeniyle, performansa göre seçilmedi); özgün 2025.01.01–2026.12.30 tam veri denetimi de manuel seçenek olarak korunur.
- EURUSD, GBPUSD, XAUUSD, BTCUSD, US500 ve XTIUSD ayrı ayrı H4/D1 stratejisiyle Model=4, sanal 10.000 USD, optimizasyonsuz. Bunlar tüm dünya piyasalarını kapsamaz; toplam portföy backtesti değildir. Broker isimleri tam eşleşmeli; olmayan sembol başka bir sembolle otomatik değiştirilmez. USOIL, SP500 ve USTEC ayrı manuel seçeneklerdir.
- D1 ısınma (en az 202 günlük bar) ve ilk/son hafta gerçek tick örneği zorunlu; örneklerin tüm tarih kapsamını garanti etmediği unutulmamalı. Her sembolün kendi hazırlığı ve rapor kimliği doğrulanır. Tek bir marketin başarısızlığı diğerlerini iptal etmez.
- Yeni rapor ayrıştırıcı yalnız izinli sayısal net kâr/zarar, brüt sonuçlar, PF, Sharpe, drawdown, kazanma oranı gibi ölçümleri çıkarır. Ham HTML, hesap, kullanıcı veya günlükler dışarı aktarılmaz. Eksik alan null kalır. 30 işlem eşiği yalnız tanımlayıcı örnek büyüklüğü işaretidir; stratejiyi onaylamaz. Kalite kontrolünü geçemeyen raporlar performans kanıtı değildir.
- EURUSD'de gerçek demo EA'nın normal grafik üzerinde *yalnız gözlem* koşusu: read-only investor kimliği, terminal algoritmik işlem izni kapalı, InpEnableEntries=false, sadece taze ve artan en az üç heartbeat ve en az 60 saniyelik süre doğrulanır. 110 saniyelik sınırlı smoke testi, 7/24 devamlılık veya demo emir yürütme/forward testi değildir. Ayrılmış runner sonlandırılır.
- TradingView Pine Editor gerçek derlemesi, erişilebilir kullanıcı oturumu varsa, bağımsız kontrol. Statik kaynak kontrolü gerçek Pine derlemesi değildir.

## GitHub'da çalıştırma

Actions → Native broker Strategy Tester (explicit verification) → Run workflow → main. Yalnız önceden yetkilendirilmiş ayrı demo ve investor secrets için use_demo_secrets. `market_suite=verified` ile EURUSD, GBPUSD, XAUUSD ve US500 ayrı runner'larda. Bu dört piyasanın uygunluğu rapor doğrulamasına göre seçildi; iki zarar gösteren piyasa da pakette tutuldu. Tek piyasa için `market_suite=single`, `single_symbol` ile tam broker sembolü. `market_suite=data_audit` BTCUSD, XTIUSD ve WTI gibi açık veri/erişim sorunlarını da içerir (başarısız olabilir). `observe_demo=true` yalnız EURUSD için gözlemi etkinleştirir. Doğrulanmış pencere için `test_from=2025.05.28`, `test_to=2026.12.30`; tam dönem varsayılanı değişmedi ve 27 Mayıs boşluğu sebebiyle başarısız olabilir.

Her runner `strategy-tester-attempt-SEMBOL` adlı artifact içinde yalnızca güvenli JSON kanıtlarını saklar. `performance-summary` işi Actions özetinde yalnız doğrulanmış gerçek raporların sayısal performansını gösterir; engelli raporların metriklerini yayınlamaz. Yeşil rapor veri/model doğrulaması anlamına gelir; kâr, drawdown veya 24/7 çalışma garantisi değildir.

Resmî belgeler: [MT5 tester raporu](https://www.metatrader5.com/en/terminal/help/algotrading/testing_report), [terminal başlangıç ayarları](https://www.metatrader5.com/en/terminal/help/start_advanced/start).


## İlk gerçek piyasa denetimleri ve kök nedenler

- [#8 — 53133301810](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53133301810), kaynak `8d19e01ec3c09c93fc1fdf3b7c6282a9ea131fee`: EURUSD, GBPUSD, US500 raporları doğrulandı. Altın başlangıç tick örneği sıfır olduğundan engellendi. BTCUSD ve XTIUSD grafiğinin doğrudan açılması başarısız, hazırlık script'i yürütülmedi (terminal çıkışı 0xC46505C5, yaklaşık 304/306 saniye). Bu aşamada kesin sembol kapsamı henüz bilinmiyordu.
- [#9 — 53134198373](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134198373), kaynak `50271d68a996c80e985ba0b16c518f7ffbaa40a5`: salt okunur script EURUSD grafiğine bağlanarak seçilen sembolün varlığını, standart broker sembolü olduğundan emin olarak kontrol eder. Tam test tarihleri .set dosyasından verilir; ilk/son yedi gün içindeki gerçek tick örneği zamanı kaydedilir. 370 gün ısınma penceresinde en az 202 D1 barı gereklidir. Hazırlık kanıtı terminal kimliği, sembol ve tarih aralığına bağlandı. Tam günlük taraması ve sıfır fallback kabul şartı korunmuştur.
- [BTCUSD kanıtı](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134198373/artifacts/18398139770) ve [XTIUSD kanıtı](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134198373/artifacts/18398349195): yeni script gerçekten çalıştı, bağlı demo hesabı ve işlem izninin kapalı olduğunu doğruladı. `blocked_symbol_unavailable` (chart başarıyla açıldı ancak hedef sembol seçilemedi). Sabit 14 aday içinde EURUSD, GBPUSD, XAUUSD, US500, USTEC, WTI mevcut; BTCUSD, BTCUSDm, BTCUSDT, ETHUSD, XTIUSD, USOIL, SP500, XBRUSD yok. Bu tüm broker kataloglarını veya tüm kripto eşanlamlılarını dışlamaz; test edilen adaylarda bulunmadı.
- [#10 — WTI](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134465646/artifacts/18400125327): WTI mevcut, 250 D1 ısınma barı, ilk/son hafta H4 örnekleri 10/7. Fakat önceden belirlenen öğle dakikaları her iki haftada sıfır gerçek tick içerdi. `blocked_real_tick_samples`, gerçek rapor yok. Sonraki düzeltme mevcut M1 barlarından beş sabit örnek daha deniyor, hiçbir tick oluşturmuyor; tüm sıfırsa kabul engeli korunuyor.

## Doğrulanmış performans — 28 Mayıs 2025–30 Aralık 2026

Bu tablo #9 gerçek MT5 raporlarının güvenli JSON artifact'larından hazırlanmıştır. Her test ayrı 10.000 sanal USD başlangıç bakiyesi, H4/D1, Model=4, aynı sabit strateji ve risk parametreleri. Optimizasyon veya kârlılığa göre aralık seçimi yapılmadı.

| Sembol | History quality | Tick | İşlem | Sanal net USD | Getiri | En yüksek göreli equity drawdown | Profit factor | Kazanan işlem oranı |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| [EURUSD](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134198373/artifacts/18399931201) | %100 | 63.654.341 | 48 | +284,40 | +%2,8440 | %1,95 | 1,45 | %56,25 |
| [GBPUSD](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134198373/artifacts/18398698988) | %100 | 76.762.277 | 29 | −134,50 | −%1,3450 | %3,74 | 0,70 | %51,72 |
| [XAUUSD](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134198373/artifacts/18398494727) | %100 | 167.773.592 | 12 | +246,97 | +%2,4697 | %1,49 | 2,55 | %66,67 |
| [US500](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134198373/artifacts/18399861115) | %100 | 38.007.401 | 41 | −101,41 | −%1,0141 | %3,12 | 0,84 | %56,10 |

Tüm dört raporda gerçek tick modeli ve günlüklerin tam okunması doğrulandı, sıfır fallback bildirimi. Altın başlangıç/son tick örneği 64/176; eski örnek aralığına bağlı engel giderildi. Net kâr/zarar ve göreli özkaynak drawdown MT5 raporundan okunmuştur. Bu dört ayrı hesap simülasyonunun getirileri toplanamaz; portföy testi değildir. İki test zarar gösterdi; GBPUSD ve XAUUSD 30 işlemden az, küçük örnek. EURUSD kârı veya XAUUSD PF'si gelecek performansı kanıtlamaz. Max drawdown gözlemi risk kilitlerinin her durumda belirli bir üst sınırı garanti ettiği anlamına gelmez. Gerçek forward emirleri, bağımsız dış örnek ve çoklu sembol portföy testleri olmadan kârlılık onayı verilmez.

## Gerçek demo gözlem kanıtı

[#8](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53133301810/artifacts/18398858982) ve [#9](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134198373/artifacts/18399931201) normal EURUSD demo grafiğinde gerçek RiskTrend EA'yı çalıştırdı. #9 `demo-observation.json`: 110,48 sn, dört taze heartbeat, ilk-son arası 90 sn, süreç gözlem boyunca ayakta, sağlıksız heartbeat yok, girişler ve normal grafik işlem izni kapalı. `verified_bounded_demo_monitor=true`. **Gerçek canlı emir veya 7/24 çalışma testi değildir.** Runner bittiğinde terminal kapanır. Ücretsiz sürekli çalışma için mevcut Windows bilgisayarı açık tutmak veya operatörün zaten sahip olduğu uygun Windows host gerekli. Yeni JSONL tarihçe seçeneği ve 168 saatlik örneklenmiş gözlem doğrulayıcısı ([kurulum](VPS_RUNBOOK.md)) hazır; 2 Ocak 2027’de [Windows masaüstü kurulumu ve ilk sağlıklı yerel örnek](WINDOWS_DEMO_SETUP.md#ilk-yerel-gözlem--2-ocak-2027) ekran görüntüsüyle belgelendi; tam 7 günlük JSONL kayıt kabulü bekliyor. Telefon tek başına MQL5 EA çalıştırmaz.

## TradingView doğrulama durumu

**1 Ocak 2027 — gerçek derleme ve dört grafik smoke testi başarılı.** İlk oturumsuz denemede Add to chart giriş isteyip derleme üretmedi. Kullanıcı giriş yaptıktan sonra GitHub'daki 114 satırlık Pine v6 dosyası (kaynak commit `95113e48e1c42905d221f7fb3ab7990e3447c1a9`) önceki kaynak aynen kullanılarak editöre yapıştırıldı; Add to chart başarılı, grafiğe gösterge eklendi. Kullanıcıya özel `RiskTrend v0.8 | Research companion` betiği kaydedildi; yeni oturumda My scripts altında bulunup yeniden eklendi. Kod değişmedi, halka açık yayımlanmadı, hiçbir alarm/emir/broker bağlantısı oluşturulmadı, ücretli plan satın alınmadı.

| TradingView sembolü | Ayar | Gözlenen sonuç |
|---|---|---|
| BATS:AAPL | H4 / D1 | SMA, destek/direnç, L üçgenleri ve 5 satırlı panel çizildi |
| FX_IDC:EURUSD | H4 / D1 | SMA, destek/direnç, S üçgenleri ve panel çizildi; kayıtlı betik yeniden eklendi |
| BITSTAMP:BTCUSD | H4 / D1 | SMA, destek/direnç, S üçgenleri ve panel çizildi |
| TVC:USOIL | H4 / D1 | SMA, destek/direnç, S üçgenleri ve panel çizildi |

Gözlemde dört grafikte derlemeyi engelleyen hata veya görünür runtime hatası yoktu; ayrı derleyici uyarı sayısı kaydı alınmadığından sıfır uyarı iddiası yoktur. DXY, BTC.D ve TOTAL3 değerleri panelde gösterildi, üç filtrenin varsayılanı Off kaldı. Son durumda EURUSD/H4 grafiği geri yüklendi ve özel düzeni kaydedildi; arayüz All changes saved gösterdi. Bu, görsel smoke testtir; MT5 emir yürütmesi, broker tick geçmişi veya kârlılık kanıtı değildir.

**Bar Replay engeli:** TVC:USOIL/H4 grafiğinde geçmiş bar seçildiğinde TradingView, Basic plan için intraday bar replay'in yalnız yükseltilmiş planlarda bulunduğunu bildirdi. Ödeme yapılmadı; replay kapatıldı. Dinamik kapanmış HTF/pivot/aday davranışı testi bu nedenle tamamlanmadı. Kaynak kontrolünde HTF çağrısı `close[1]`, SMA[1], `time_close[1]` ve `lookahead_on` birlikteliğiyle önceki HTF mumu; sinyal koşulları `barstate.isconfirmed` ve pivotlar önceki bardan alınır. Statik inceleme ve görsel test, adım adım replay ile repaint olmadığını kanıtlamaz. [Pine kurulum](../TradingView/README.md).

## Sınırlamalar ve kalan iş

- Tam dönem EURUSD'de 27 Mayıs 2025 gerçek tick verisi 599 dakika eksik: [orijinal kanıt](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53131612305/artifacts/18397064927). Broker geçmişi tamamlanmadan tam dönem kabulü verilmez.
- Kripto için erişilebilir demo broker + doğru sembol ve geçmiş tick verisi gerekir; mevcut demo investor hesabına gerçek işlem izni verilmez.
- WTI gerçek tick kapsamı ancak seans örnekleri ve gerçek raporla kanıtlanabilir.
- Sürekli gözlem kullanıcının masaüstünde başladı; 168 saatlik JSONL doğrulaması ve ayrı forward emir testi bekliyor. Kalıcı VPS yok; Pine derleme/görsel kontrol geçti, H4 Bar Replay ücretsiz plan sınırlamasından dolayı tamamlanmadı.


## Seans örneklemesi son WTI sonucu

[#12 — 53134985164](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134985164), kaynak `13ccc804c4d15e4f1e5c2893ab0e28086c232ed2`. [WTI status](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134985164/artifacts/18399582778): şema 6, iki cache senkronize, 250 D1 bar, H4 10/7, ilk hafta M1 sorgusu -1, son hafta 1.089 M1 barı. Önceden belirlenmiş gerçek dakika örneklerinde iki tarafta da sıfır tick. `blocked_real_tick_samples`, rapor oluşturulmadı; tüm geçmişte hiç tick olmadığını iddia etmiyoruz. Veri örnek kapısı aşılmadığı için gerçek WTI backtesti halen engelli. Performance-summary başarılı çalışıp WTI'yi Not verified olarak bıraktı; broker tester başarısız, koşunun tamamı başarılı sayılmaz.

## Rutin doğrulanmış takım tekrarı

[#11 — 53134948690](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134948690), kaynak `13ccc804c4d15e4f1e5c2893ab0e28086c232ed2`, `market_suite=verified`, aynı tarih ve parametreler: dört broker-tester işi **ve** performance-summary başarılı. Her dört yeni status.json içinde `report_exists=true`, `report_verified=true`, `model_confirmed=true`, %100 history quality; yukarıdaki net kâr/zarar, getiri, equity drawdown, tick ve işlem sayıları birebir tekrarlandı. Yeni güvenli kanıtlar: [EURUSD](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134948690/artifacts/18400350124), [GBPUSD](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134948690/artifacts/18398744174), [XAUUSD](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134948690/artifacts/18399219012), [US500](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134948690/artifacts/18399073428). EURUSD salt okunur gerçek demo gözlemi 110,55 saniye ve dört taze heartbeat ile tekrar doğrulandı.

Aynı kaynak için otomatik [portable test](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134900141) ve [gerçek MetaEditor/Windows smoke test](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53134900134) de başarılıdır. `data_audit` bilinen veri engellerini gizlemez; başarısızlık bildirimi bu durumda beklenen sonuçtur. Bu tekrar aynı dönemin yeniden üretilebilirliğini gösterir, bağımsız dış-örnek testi değildir.
