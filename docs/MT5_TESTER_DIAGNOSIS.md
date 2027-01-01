# RiskTrend v0.8 — GitHub Actions Strategy Tester tanısı ve düzeltmesi

**Tarih:** 1 Ocak 2027 (Türkiye saati). Bu bir CI/diagnostik düzeltmesidir. EA'nın stratejisi, pozisyon büyüklüğü ve risk limitleri değiştirilmedi; gerçek hesap kullanılmadı. **Gerçek broker backtest raporu henüz yoktur.**

## 1. Kök neden ve kanıt zinciri

[Orijinal koşu 53038757626](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53038757626), iki ayrı deneme:

| Ölçüm | İlk deneme | Tekrar |
|---|---:|---:|
| MetaEditor | 0 hata / 0 uyarı | 0 hata / 0 uyarı |
| EX5 oluştu | Evet | Evet |
| Terminalin kendi çıkış kodu | -1000012353 | -1000012353 |
| 32-bit hex gösterimi | 0xC46505BF | 0xC46505BF |
| Tester çalışma süresi | 4,18 sn | 3,67 sn |
| Rapor | Yok | Yok |
| Kimlik bilgisi sağlandı | Hayır | Hayır |

Orijinal [status.json artifact](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53038757626/artifacts/18360257724) ve [tekrar artifact](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53038757626/artifacts/18389597416) indirildi, incelendi. Dört güvenli hata kategorisi eşleşmedi; bu, bağlantı veya veri mevcut demek değildir. Eski PowerShell 107. satırı rapor olmamasını saptayıp çıkış 1 üretiyordu. Bu 1 doğrudan MT5 hata kodu değildir.

Kontrollü [Windows deneyinde 53115332495](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53115332495), aynı temiz kurulumda üç ayrı başlangıç ve düzeltilmiş tester konfigürasyonu çalıştırıldı. [Güvenli JSON kanıtları](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53115332495/artifacts/18391349902) ve [derleme çıktıları](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53115332495/artifacts/18391323918) saklandı.

| İzole kontrol | Gözlem | Sonuç |
|---|---|---|
| İmzalı terminal, etkileşimli Windows oturumu 2 | İmza Valid, standart MQL5 kütüphanesi mevcut | Kurulum tamam |
| Sadece /portable | Pencere açıldı; 12,24 sn sonunda tanılama tarafından durduruldu | Terminal açılabiliyor |
| Minimal Unicode /config | Pencere açıldı; 12,04 sn sonunda tanılama tarafından durduruldu | Config ile terminal açılabiliyor |
| Salt okunur MQL5 hazırlık betiği | 0 hata/0 uyarı derlendi; pencere açıldı, 5,88 sn, terminal çıkış 0 | MQL5 kodu gerçek terminalde yürütüldü |
| Demo hesap/bağlantı | account_present=0, connected=0, demo_account=0, live_trading_allowed=0 | **Kullanılabilir demo oturumu yok — kanıtlanmış engel** |
| EURUSD | eurusd_chart=1, symbol_selected=0; history/tick örnekleri -1 (denenmedi) | Grafik adı var, broker verisi doğrulanamadı |
| Düzeltilmiş tester ini | EX5 ve set mevcut, Unicode, doğru çalışma klasörü, H4/Model=4, yerel ajan | Yapılandırma düzeltildi ancak tek başına yeterli değil |
| Gerçek tester denemesi | Pencere açıldı; 4,76 sn sonra aynı -1000012353; rapor yok, ajan logu yok | Başarısız; geçerli rapor yok |

**Kanıtlanan engel:** broker hesabı ve bağlantısı mevcut değil. EA derleme hatası, terminal penceresinin hiç açılamaması veya genel olarak /config başlatma hatası hipotezleri deney tarafından çürütüldü. EURUSD geçmişi/tick aralığının broker tarafından sağlanıp sağlanmadığı test edilmedi; -1 özellikle sorgunun çalıştırılmadığını gösterir. Windows Application olaylarında terminal çöküşü ipucu yoktu. Üreticiye özgü 0xC46505BF kodunun kesin dahili açıklaması bilinmiyor; kimlik doğrulama eksikliğiyle aynı ortamda gözlendi ama kodun tam anlamı veya başka bağımsız engeller ispatlanmadı.

## 2. Düzeltme

- Gerçek MetaEditor derlemesi, taşınabilir testler ve gerçek broker Strategy Tester sonuçları artık ayrı iş akışlarıdır.
- `TesterReadiness.mq5` hiçbir emir göndermez. Doğrudan MT5 API'lerinden demo modunu, bağlantıyı, normal grafik işlemlerinin kapalı olduğunu, EURUSD seçimini ve D1/H4 cache durumunu ölçer. Onaylanmış bağlı demo varsa 202+ D1 ısınma mumu, H4 başlangıç/bitiş aralığı ve birer dakikalık gerçek tick örnekleri araştırılır. Örnekler tüm dönem kapsamını kanıtlamaz.
- Eksik/bağlantısız/gerçek hesap, canlı işlem izni, başarısız sembol seçimi, yetersiz örnek veri, süresi geçmiş/başka terminalden gelen hazırlık kanıtı: tester başlatılmaz, açık bir `blocked_*` nedeni ve çıkış 1.
- Tester yalnızca benzersiz EX5 klasörü ve set/rapor adıyla, Unicode config + portable kurulum ve yerel ajanlar ile başlar. Standart grafiklerde `Enabled=0`, `AllowLiveTrading=0`, DLL kapalı; giriş izni tek başına tester setinde açılır. Gerçek hesap yok.
- Rapor dosyasının varlığı yetmez. Terminal doğal çıkış 0, doğru EA/sembol/dönem, giriş izni, pozitif bar/tick, işlem sayısı alanı, en az %99 history quality (bu depo için konservatif kabul eşiği), gerçek tick model kanıtı, üretilmiş tick'e geri dönüş işareti olmaması ve tam okunabilir taze log gerekir. Veri kalitesi eşiği kârlılık garantisi veya her tick'in gerçek olduğunun ispatı değildir. İngilizce HTML rapor formatı beklenir; tanınmayan format engellenir.
- Artifact yalnızca güvenli JSON ölçümlerini, ayrı derleme artifact'ı ise EX5/log'u içerir; hesap numarası, sunucu, parolalar, ham terminal günlükleri ve yerel rapor paylaşılmaz. Rapor hash'i ve doğrulama alanları rapor oluşursa kaydedilir. Ham rapor sadece yerelde saklanır.

## 3. Telefonda GitHub üzerinden ücretsiz demo denemesi

GitHub deposu herkese açık; standart Windows host runner kullanılır. MetaTrader 5 ve MetaEditor ücretsiz kullanılabilen ancak kapalı kaynak araçlardır; otomasyon PowerShell ve Python standart kitaplığıyla yapılır, ücretli VPS veya veri hizmeti satın alınmadı.

Demo erişimin yoksa işi manuel başlatmak rapor sağlamaz; doğru davranış kırmızı `blocked_no_demo_account` sonucudur. Bir brokerın tüm gerekli tarihsel/tick verilerini ücretsiz sunacağının garantisi yoktur.

Yetkili, ayrı bir **demo** hesabın ve salt okunur investor parolan varsa, GitHub → Settings → Secrets and variables → Actions → New repository secret üzerinden aşağıdaki üç değeri **kendin** ekle; parolayı sohbet, issue, commit veya log'a yazma:

- `MT5_DEMO_LOGIN`
- `MT5_DEMO_SERVER` (brokerın tam server adı)
- `MT5_DEMO_INVESTOR_PASSWORD` (yalnızca demo investor/read-only parola, normal işlem parolası değil)

Actions → **Native broker Strategy Tester (explicit verification)** → Run workflow → main → `use_demo_secrets=true`. Bu sağlama yolu yalnızca doğrudan manuel main koşusunda etkin, push/PR'de kapalı. Geçici INI finally ile silinir; kimlik bilgileri artifact'a konmaz. Yetkili demo bilgilerinin sağlanması ve gerçek broker erişimi 1 Ocak 2027’de doğrulandı (bkz. bölüm 5). Bazı brokerlar investor erişimiyle geçmiş/tick indirmeyi desteklemeyebilir; böyle bir durumda test yeşil olmayacaktır.

Alternatif ücretsiz yöntem: ayrı bir portable Windows MT5 kurulumunda operatörün önceden giriş yaptığı demo (başka MT5 süreci kapalı, grafik işlemleri kapalı). Ayrıntılar [native doğrulama](NATIVE_VALIDATION.md).

## 4. GitHub Actions doğrulama kaydı

- [Kontrollü deneyin MetaEditor koşusu](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53115332432): başarılı.
- [Kontrollü deneyin taşınabilir koşusu](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53115332453): başarılı, gerçek broker testi değildir.
- [Kontrollü deneyin tester koşusu](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53115332495): başarısız, rapor yok.
- İlgili düzeltme commit'leri: `810ee3b611839d9006553fa1a02c34e215537c53` ve `193456c426d6c9bff5835704252e537eb39b8a79`.
- [Düzeltme sonrası Windows derleme ve PowerShell testleri](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53116083735): başarılı. [Taşınabilir testler](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53116083841): başarılı (79 sentetik EA senaryosu, 308 assertion; gerçek broker testi değil).
- [Düzeltme sonrası broker koşusu](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53116083745): derleme ve tanı başarılı, tester kontrolü **başarısız / engelli**. [İndirilen gerçek status ve startup JSON](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53116083745/artifacts/18392665778) şunları doğrular: iki startup da 12,08 sn pencereyi korudu; hazırlık betiği 19,99 sn, çıkış 0. `connected=0, account_present=0, demo_account=0, eurusd_chart=1, symbol_selected=1, d1_cache_synchronized=0, h4_cache_synchronized=0, d1_cached_bars=281, h4_cached_bars=1676, history_samples_attempted=0`. Cache mevcut ama senkronize değil; istenen tarihlerde broker geçmişinin/tick'lerin mevcut olduğu kanıtlanmadı. `status=blocked_no_demo_account, launch=null, report_exists=false, report_verified=false`. Beklenen fail-closed davranışı gerçek CI'da kanıtlandı.
- Gerçek broker raporu ve gerçek demo ileri test sonucu **BEKLİYOR**. Pine Editor doğrulaması bu düzeltmenin kapsamında değildir.

[MT5 komut satırı yapılandırması](https://www.metatrader5.com/en/terminal/help/start_advanced/start) · [MT5 Strategy Tester](https://www.metatrader5.com/en/terminal/help/algotrading/testing) · [GitHub Actions faturalandırma](https://docs.github.com/en/billing/concepts/product-billing/github-actions).

## 5. Yetkili demo bağlantısının ilk gerçek doğrulaması (1 Ocak 2027)

Operatör üç Actions secret'ını kendisi ekledi. [Manuel main koşusu 53129530156](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53129530156), [güvenli JSON kanıtı](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53129530156/artifacts/18397502331). İmzalı terminal, EA ve script derlemesi başarılı. MT5 API'sinden `account_present=1, demo_account=1, connected=1, live_trading_allowed=0, symbol_selected=1` ölçüldü: bağlantı artık kanıtlanmış durumda. İki gerçek tick örneğinde sırasıyla 44 ve 152 tick alındı; bu bütün test aralığının kapsamını kanıtlamaz. D1 ısınma örneği 167/202, H4 başlangıç/bitiş örnekleri 0/0; iki cache synchronization değeri 0. Sonuç `blocked_history_samples`, rapor yok, tester başlatılmadı.

MQL5 [CopyRates belgesi](https://www.mql5.com/en/docs/series/copyrates) script çağrısının ilk seferde yalnız hazır veri miktarını döndürebildiğini ve yüklemenin sonraki çağrılarda devam ettiğini açıklar. Bu nedenle hazırlık betiğinde D1/H4 cache ısınması, aynı tarih aralıkları için en çok 30 tur/180 saniyelik sınırlı yeniden deneme (tek API çağrısı bu süreyi aşabilir; dış süreç için 330 saniye üst sınır), son cache kimliği ve yeniden bağlantı/güvenlik kontrolü eklendi. 202 D1, iki H4 ve iki tick örneğiyle ilgili kabul koşulları gevşetilmedi. Test raporu olmadan sonuç başarılı sayılmaz.

### İlk gerçek MT5 raporu (yeniden deneme)

[Manuel main koşusu 53129976471](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53129976471), [status artifact](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53129976471/artifacts/18397258368): iki cache senkronizasyonu 1, D1 261/202, H4 örnekleri 36/37, tick örnekleri 44/152. Bütün hazırlık kapıları geçti. Native Strategy Tester 44,26 saniyede doğal çıkış 0 ile **gerçek HTML raporu** oluşturdu. Raporun kaynak hash'i, EURUSD/H4, 2025.01.01–2026.12.30, 3.096 bar, 72.758.621 tick, %99 history quality ve 55 sanal işlem doğrulama JSON'unda kayıtlıdır. Rapor eşleşme kontrolleri geçti; ancak HTML model alanı yoktu ve eski 256 KiB günlük tarama boyutu aşıldı. `report_created_unverified`: tam model doğrulaması hâlâ eksik, Actions sonucu başarısızdır.

Yeni günlük okuyucusu her taze dosyada 64 MiB sınırına kadar tüm yeni satırları akış halinde inceler. Ham günlükleri paylaşmaz. Benzersiz test etiketi, gerçek tick model bildirimi, başlangıç/bitiş ve üretilmiş tick'e geri dönüş işaretleri kontrol edilir. Okunamayan veya kesilmiş günlükler yine kabul edilmez. MT5'in genel tick sayısı özetini geri dönüş bildirimi saymaz; yalnız açık geri dönüş bildirimi kabulü engeller. [MetaQuotes gerçek tick modu](https://www.mql5.com/en/docs/runtime/testing) bu geri dönüşün neden gerçekleşebileceğini açıklar. Gerçek rapor varlığı tek başına başarı değildir.

### Tam günlük taraması: model doğrulandı, veri geri dönüşü saptandı

[Manuel main koşusu 53130531191](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53130531191), [güvenli status artifact](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53130531191/artifacts/18398147258), kaynak commit `1ba2cb096d861cf2cb42049a24a378e73caf3184`:
- Demo oturumu bağlı, normal grafik işlem izni kapalı, bütün hazırlık kapıları başarılı; D1/H4 cache senkronize.
- Terminal tester 44,29 sn, doğal çıkış 0; gerçek HTML raporu oluştu. Rapor eşleşmesi: EURUSD, H4, 2025.01.01–2026.12.30, %99 history quality, 3.096 bar, 72.758.621 tick, 55 simüle işlem. Kâr/zarar ve risk performansı ayrıca incelenmedi.
- Yeni okuyucu 40.917 taze satır / 10.383.074 bayt taradı: 1 terminal, 1 tester, 1 ajan günlüğü; eksik günlük 0. Benzersiz EA etiketi, test başlangıcı, gerçek tick modeli ve bitiş `true`.
- `model_confirmed=true`, ancak `generated_tick_fallback_seen=true`, 4 geri dönüş bildirimi (farklı günlüklerde aynı olay tekrar edilmiş olabilir; 4 ayrı dakika veya 4 ayrı dönem demek değildir). MetaTrader gerçek tick modunda bazı dakikalarda üretilmiş tick kullanmıştır. Bu sebeple katı veri kabul kapısı **başarısız**: `report_exists=true, report_verified=false, status=report_created_unverified`.
- Bağlantı ve geçmiş yükleme engeli çözüldü. Gerçek rapor üretimi ve gerçek tick modelinin kullanımı kanıtlandı; tüm dönem için kabul edilen tamamen gerçek tick kapsamı henüz kanıtlanmadı. Sonraki aşama geri dönüşün tarih/aralık kapsamını hesap bilgileri olmadan ölçmek, uygun ayrı bir veri dönemi veya veri kaynağıyla karşılaştırmak; mevcut 2025–2026 koşusunu başarı diye yeniden etiketlememek.
- [Son portable kontroller](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53130462509) ve [son MetaEditor/PowerShell kontrolleri](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53130462435) başarılı. EA'nın işlem/risk kuralları değiştirilmedi, gerçek hesap/gerçek para kullanılmadı.


## 6. Kök neden: 27 Mayıs 2025 EURUSD tick geçmişindeki boşluk

[Manuel main koşusu 53131612305](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53131612305), [güvenli status.json](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53131612305/artifacts/18397064927), kaynak commit `386c14a48a06f9a54968128528394778a852140a`:

| Ölçüm | Gözlem |
|---|---:|
| Tam test aralığı | 2025.01.01–2026.12.30 |
| Günlüklerin tamamı tarandı | 40.917 satır / 10.383.074 bayt |
| Ham bildirim sayısı / sınıflandırılamayan | 4 / 0 |
| Benzersiz aralık bildirimi | 599 / 740.065 dakika barında gerçek tick yok |
| Benzersiz gün bildirimi | 2025.05.27: 599 / 1.394 dakika barında gerçek tick yok |
| Terminal çıkış kodu | 0 |
| HTML raporu | Oluştu; 3.096 bar, 72.758.621 tick, 55 sanal işlem |
| History quality | %99 |
| Katı veri doğrulaması | **Başarısız** — `report_created_real_tick_fallback_detected` |

Dört satır, iki benzersiz bildirime tekilleştirildi: tüm dönem özeti ile aynı 599 dakikanın tek günlük özeti. Bunlar toplanmaz. Brokerın sağladığı EURUSD geçmişinde bu dakikalarda gerçek tick yoktur; nedeni (brokerın saklama/aktarım altyapısı vb.) terminal kayıtlarından daha ileri düzeyde kanıtlanamaz. Bu, MetaEditor veya EA derleme hatası değildir. 599/740.065 yaklaşık %0,081 dakika barıdır; tüm ticklerin gerçek olma oranı değildir.

Tanı aracı sadece izinli tarih ve sayısal alanları çıkarır; günlük, hesap ve sunucu adlarını paylaşmaz. Yeni tarih girdileri özgün dönem içinde, en az 90 gün ve kesin formatla sınırlıdır. Tam dönem varsayılanı ve sıfır fallback kabul şartı değişmedi. Tarih aralığı daraltılan test `diagnostic_subset` olarak açıkça belirtilir. Tam dönemin raporu hiçbir zaman başarılı diye yeniden etiketlenmez.

[MetaEditor / PowerShell](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53131384028) ve [portable risk kontrolleri](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53131384045) başarılı.


### Eksik gün dışarıda: ilk katı gerçek tick doğrulaması başarılı

Tarih aralığı performans sonucuna bakılmadan, kanıtlanan eksik gün sonrasındaki en uzun kesintisiz aralık olarak seçildi: 2025.05.28–2026.12.30. [Manuel main koşusu 53131911880 — başarılı](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53131911880), [güvenli status artifact](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53131911880/artifacts/18398302175). Aynı kaynak commit `386c14a48a06f9a54968128528394778a852140a`, aynı EA stratejisi, risk varsayılanları, model=4, EURUSD/H4 ve 10.000 sanal USD.

| Ölçüm | Sonuç |
|---|---:|
| HTML raporu var / eşleşti / doğrulandı | Evet / Evet / Evet |
| Terminal çıkış kodu / süre | 0 / 28,85 sn |
| History quality | %100 |
| H4 bar | 2.472 |
| Tick | 63.654.341 |
| Simüle işlem | 48 |
| Tam taranan günlük | 38.933 satır / 9.868.416 bayt |
| Eksik günlük / geri dönüş bildirimi | 0 / 0 |
| Gerçek tick modeli / tester başlangıç-bitiş | Doğrulandı |
| Katı kabul / GitHub Actions | **Başarılı** |

Rapor SHA-256: `2fb683f7f9b96bf41873b76aab07d6fe4aae0aa072005db1e34b5467dccfb257`. Tüm hazırlık denetimleri true; canlı işlem izni 0; D1 örneği 261 bar, H4 örnekleri 36/37, tick örnekleri 44/152 (hazırlık örnekleri orijinal pencereye aittir). D1 cache senkronizasyon işareti o anda 0 olsa da tarihli D1 örneği ve diğer zorunlu kontroller geçti. Testin kendi gerçek tick kanıtı eksiksiz. Sonuç `verified_report_manual_performance_review_required`, `report_verified=true`, `scope=diagnostic_subset`.

**Telefonda doğrulanmış pencereyi tekrar çalıştırmak:** Actions → Native broker Strategy Tester (explicit verification) → Run workflow → main → `use_demo_secrets=true` → `test_from=2025.05.28` → `test_to=2026.12.30` → Run workflow. Tam dönem veri denetimi için 2025.01.01 başlangıcı varsayılan olarak korunur; eksik veri broker tarafından tamamlanmadıkça bu deneme yine kırmızı olabilir. Yeni e-postalar eski başarısız çalışmaların bildirimleri de olabilir. Workflow yalnız manuel tetiklenir; otomatik push testleri bağımsızdır. Hata bildirimleri devre dışı bırakılmadı.

Bu tarihsel başarılı sonuç yalnız bu EURUSD/H4 tarih aralığının teknik/rapor doğrulamasıdır. O aşamada tam dönem kabulü, performans incelemesi, demo forward, diğer piyasalar ve Pine Editor doğrulaması ayrı kalmıştı; sonraki sonuçlar aşağıdaki devam çalışmasında kayıtlıdır. Gerçek hesap/para ve canlı demo emirleri kullanılmadı, risk limitleri değişmedi, ücretli hizmet satın alınmadı.

**Devam çalışması:** [Çoklu piyasa gerçek raporları, performans ve demo gözlem](MULTI_MARKET_VALIDATION.md). Yeni otomasyon seçilen broker sembolü ve tarih aralığıyla hazırlık kanıtını eşleştirir; tam dönem açığı hâlâ korunur.
