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

## 3. Telefonda GitHub üzerinden ücretsiz demo denemesi (henüz doğrulanmadı)

GitHub deposu herkese açık; standart Windows host runner kullanılır. MetaTrader 5 ve MetaEditor ücretsiz kullanılabilen ancak kapalı kaynak araçlardır; otomasyon PowerShell ve Python standart kitaplığıyla yapılır, ücretli VPS veya veri hizmeti satın alınmadı.

Demo erişimin yoksa işi manuel başlatmak rapor sağlamaz; doğru davranış kırmızı `blocked_no_demo_account` sonucudur. Bir brokerın tüm gerekli tarihsel/tick verilerini ücretsiz sunacağının garantisi yoktur.

Yetkili, ayrı bir **demo** hesabın ve salt okunur investor parolan varsa, GitHub → Settings → Secrets and variables → Actions → New repository secret üzerinden aşağıdaki üç değeri **kendin** ekle; parolayı sohbet, issue, commit veya log'a yazma:

- `MT5_DEMO_LOGIN`
- `MT5_DEMO_SERVER` (brokerın tam server adı)
- `MT5_DEMO_INVESTOR_PASSWORD` (yalnızca demo investor/read-only parola, normal işlem parolası değil)

Actions → **Native broker Strategy Tester (explicit verification)** → Run workflow → main → `use_demo_secrets=true`. Bu sağlama yolu yalnızca doğrudan manuel main koşusunda etkin, push/PR'de kapalı. Geçici INI finally ile silinir; kimlik bilgileri artifact'a konmaz. Yetkili demo bilgilerinin sağlanması ve gerçek broker erişimi şu an yapılmadı. Bazı brokerlar investor erişimiyle geçmiş/tick indirmeyi desteklemeyebilir; böyle bir durumda test yeşil olmayacaktır.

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
