# Native doğrulama — MetaEditor, Strategy Tester, TradingView

Bu dosya, Linux C++/mock testlerinden farklı olan gerçek platform doğrulamalarının kontrol listesidir. **Taşınabilir test başarısı gerçek MT5 veya Pine derleme başarısı anlamına gelmez.** 31 Aralık 2026'da çalışma alanı Linux, Wine ve MetaEditor kurulu değil. TradingView Supercharts oturumunda Pine Editor erişilebilir değildi; giriş gerekmektedir. O tarihte Pine kaynak kodu için gerçek derleme sonucu alınmadı; 1 Ocak 2027’de oturum açıldıktan sonra gerçek derleme ve dört H4 grafik smoke testi başarıyla doğrulandı. Intraday Bar Replay Basic plan nedeniyle engelli. **Windows CI üzerinde gerçek MetaEditor derlemesi ise başarıyla tamamlandı (0 hata / 0 uyarı).**

## A. Windows MetaEditor

[Resmî kurulum](https://www.metatrader5.com/en/download), [derleme bilgisi](https://www.metatrader5.com/en/metaeditor/help/development/compile) ve [komut satırı derleyici](https://www.metatrader5.com/en/metaeditor/help/beginning/integration_ide).

1. Kurulu MT5'te File → Open Data Folder; `MQL5/Experts/RiskTrend/` içine kaynak ve üç MQH dosyasını birlikte koy. MetaEditor'da F7.
2. 0 hata ve 0 uyarı bekle; gerçek güncel EX5 ve derleme logu olmadan geçerli kabul etme.
3. Alternatif olarak PowerShell ile **kurulu, güvenilir** MetaEditor'a karşı test et:

```powershell
./tools/compile_metaeditor.ps1 -Editor "C:\Program Files\MetaTrader 5\metaeditor64.exe" -Mql5Directory "C:\...\MQL5"
```

`Mql5Directory` gerçek veri klasörüdür; `Include\Trade\Trade.mqh` mevcut olmalı. Araç yalnızca geçici kaynak kopyasını derler, fresh EX5 + 0 error/0 warning logu ister; hesap açmaz, EA çalıştırmaz. Başarılı sonuçta log ve EX5, `metaeditor-build` CI artifact'ına konur (EX5 kaynak deposuna eklenmez). GitHub'da deneysel Windows iş akışı (`Native MetaEditor compile (experimental)`) resmî imzalı yükleyiciyle tek kullanımlık runner'da derlemeyi denemek için eklenmiştir; kurulumu ve derlemeyi başarısız olduğunda başarılı gibi göstermez. Çalıştırma sonucu Actions'tan kontrol edilir.

## B. Strategy Tester ve demo forward

[MetaTrader 5 Strategy Tester](https://www.metatrader5.com/en/terminal/help/algotrading/testing).
Gerçek broker hesabı değil, **yalnızca Strategy Tester veya demo**. Önce `InpEnableEntries=false` ile gözlem, sonra sadece tester/demo için açıkça izin ver. Kurulu terminalde:
- Tek sembolle (broker sembolü) giriş zaman dilimi H4, D1 üst bağlamı ve yeterli 202+ kapalı günlük mum.
- Every tick based on real ticks; spread, komisyon, swap ve kontrat büyüklüğünü doğrula.
- Forex, altın, kripto ve endeksleri ayrı ayrı; çoklu sembol senkronizasyonunu ayrıca test et. Broker'da olmayan makro sembolleri açma.
- Sinyal, hesaplanan lot, ilk stop ve hedef, reject, trailing, günlük/zirve kilidi, yeniden başlama, gap, haber dönemi, marjin ve portföy sınırlarını test et.
- MT5 raporunu, Journal/Experts loglarını, build, sembol, veri tarihi ve varsayımlarla sakla. Geçmişe uyarlamayı ayrı, ileri bölümü ayrı tut. Demo forward sonucu görülmeden başarı sayma.

### Tek kullanımlık Windows terminalinde otomatik tester (1 Ocak 2027 düzeltmesi)

[Kanıtlar, kök neden, Actions koşuları ve demo erişimi](MT5_TESTER_DIAGNOSIS.md). Eski `run_tester=true` derleme seçeneğinin yerini ayrı manuel **Native broker Strategy Tester (explicit verification)** iş akışı alır. Demo erişimi sağlanmadan rapor beklenmez. Önceden bağlanılmış, ayrılmış portable Windows MT5 kurulumunda (normal grafik işlemleri kapalı, başka terminal süreci yok):

```powershell
./tools/compile_metaeditor.ps1 -Editor "C:\MT5-test\metaeditor64.exe" -Mql5Directory "C:\MT5-test\MQL5"
./tools/compile_metaeditor.ps1 -Editor "C:\MT5-test\metaeditor64.exe" -Mql5Directory "C:\MT5-test\MQL5" -Program TesterReadiness -OutputDirectory native-readiness-build
./tools/probe_mt5_startup.ps1 -Terminal "C:\MT5-test\terminal64.exe" -Probe native-readiness-build/TesterReadiness.ex5
./tools/run_mt5_tester.ps1 -Terminal "C:\MT5-test\terminal64.exe" -Expert native-compile-output/RiskTrend.ex5 -Symbol EURUSD
```

Araç H4, Model=4, 2025.01.01–2026.12.30, 10.000 sanal USD, tek sembol, optimizasyon kapalı, yalnız yerel ajan ve tester içi giriş izni kullanır. Demo bağlantısı ve örnek veri kapılarını geçmeden başlamaz. Geçerli rapor olmadan iş akışı başarısız kalır. Raporun İngilizce HTML formatı, kesin tarih ve model kanıtı ile kalite alanları kontrol edilir. Rapor doğrulansa dahi maliyetler, sonuçlar, risk limitleri ve Journal ayrıca elle incelenmelidir. Hesap bilgileri içerebilecek yerel rapor/günlükleri paylaşma.

**Güncel sonuç (1 Ocak 2027):** [Başarılı Actions koşusu](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53131911880), EURUSD/H4, 2025.05.28–2026.12.30; gerçek HTML raporu, %100 history quality, 63.654.341 tick, 48 simüle işlem, sıfır fallback bildirimi. Yerel tekrar için yukarıdaki hazırlık betiği ve son tester komutuna aynı `-TestFrom "2025.05.28" -TestTo "2026.12.30"` ekle; yeni sürüm hazırlık sembolü ve tarih aralığının eşleşmesini zorunlu tutar. GitHub'da manuel test girdilerine aynı tarihleri ver. Tam varsayılan pencere (2025.01.01–2026.12.30) 2025.05.27 günü broker geçmişinde 599 dakika gerçek tick yokluğu nedeniyle hâlâ katı kabulden geçmez. [Kanıt ve kullanım](MT5_TESTER_DIAGNOSIS.md). Doğrulanmış rapor performans veya canlı işlem onayı değildir.

**Tarihsel kayıt (eski iş akışı):**

**31 Aralık 2026, v0.7 [gerçek Windows koşusu](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53035810866):** kurulum ve gerçek derleme başarılı, 0 hata/0 uyarı (2796 ms), [EX5/log artifact](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53035810866/artifacts/18358951503). Tester başlatıldı, `blocked_no_verified_report` döndü; [durum artifact](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53035810866/artifacts/18357494412). Hiçbir broker kimlik bilgisi sağlanmadı; geçerli rapor oluşmadı. Bu durumun kesin sebebi (broker verisi, bağlantı veya terminal başlangıcı) doğrulanamadı. İş akışı tester adımında başarısız; derleme adımı başarılıdır. Tekrarlı otomatik tester denemeleri bundan sonra manuel girişle çalıştırılır. TradingView oturumsuz grafik ekranı tekrar kontrol edildi; Pine Editor erişilemedi, gerçek Pine derlemesi hâlâ bekliyor.

### v0.8 Windows sonucu (1 Ocak 2027, Türkiye saati)

[Native CI koşusu](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53038757626), kaynak commit `bd11b540ec7c61272db157abca34e1c8dbf8edaf`:

- **MetaEditor 0 hata / 0 uyarı**, 2863 ms. [EX5 ve derleme logu](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53038757626/artifacts/18359872551).
- PowerShell araçları sözdizimi, dokuz sentetik heartbeat ekranı durumu ve kapalı terminalde fail-closed gözlem testi başarılı; zamanlanmış görevin `-WhatIf` önizlemesi başarılı. Bu, uzak VPS üzerinde gerçek dağıtım değildir.
- EURUSD/H4, Model=4 tester tekrar başlatıldı. [Durum artifact](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53038757626/artifacts/18360257724): terminal kendi kendine çıkmış, `exit_code=-1000012353`, `report_exists=false`, `credentials_supplied=false`; dört ayrıştırılmış hata kategorisi eşleşmedi. Kesin dahili çıkış nedeni doğrulanamadı. Sonraki kontrollü deneyde demo hesabı/bağlantı eksikliği doğrudan kanıtlandı; [güncel tanı](MT5_TESTER_DIAGNOSIS.md). **Gerçek broker backtesti tamamlanmadı.** Derleme ve monitör adımları başarılı olsa da tester adımı başarısızdır. İsteğe bağlı tester manuel çalıştırılır; operatör ayrılmış portable terminali daha önce oturum açılmış demo broker ve geçmiş veriyle sağlamalıdır.
- [Taşınabilir test koşusu](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53038757714) başarılı, 79 sentetik EA senaryosu/308 assertion.

## C. Pine Editor

[Güncel gerçek çoklu piyasa sonuçları, demo gözlem ve Pine derleme/grafik kaydı](MULTI_MARKET_VALIDATION.md#tradingview-doğrulama-durumu). **1 Ocak 2027: gerçek Pine v6 derlemesi ve görsel smoke test geçti; Bar Replay ücretli plan engeline takıldı.**

[Resmî Pine Editor kurulum](https://www.tradingview.com/support/solutions/43000711497-how-to-create-a-new-script/) ve [HTF verisi](https://www.tradingview.com/pine-script-docs/concepts/other-timeframes-and-data/).

1. TradingView hesabıyla giriş yap, Pine Editor → yeni Indicator. Bu depodaki `TradingView/RiskTrend_Analysis.pine` dosyasını yapıştır; Add to chart.
2. H4 grafik ve D1 üst zaman dilimi seç. Derleme hata/uyarı kaydını sakla.
3. Kapanmamış barda alarm oluşmadığını, bar replay'de doğrulanmış pivotların geleceğe çizilmediğini ve verisiz referansın adayları veto ettiğini kontrol et. DXY/BTC.D/TOTAL3 verisi erişilebilir olmalı; varsayılan Off.
4. Gösterge bağımsızdır; webhook, otomatik emir veya EA ile birebir eşleştirme yoktur. MT5 portföy/risk yürütme testinin yerini almaz.

### Windows CI deneme kaydı

- [İlk deneme](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53015160834): imzalı yükleyici çalıştı; standart `Include/Trade/Trade.mqh` oluşmadı, derleme adımı çalışmadı. Başarılı derleme değildir.
- [İkinci deneme](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53015413733): standart kütüphane hazır, MetaEditor 0 hata / 4 uyarıyla EX5 üretti; sıfır uyarı kapısı geçilmedi.
- Uyarılar düzeltildi: derleyici metadata sürümü `1.060` (proje v0.6), saf risk fonksiyonundaki gölgeleyen iki yerel parametre adı, açık sıfır başlatılmış mum penceresi. Hesaplama ve risk ayarları değişmedi. [Son doğrulama](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53015733492): 0 hata, 0 uyarı, 1749 ms. [EX5 + log artifact](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53015733492/artifacts/18350183214). Derlenen kaynak commit'i `67e133388ee50c30605555e2841d9dd3a6ad8963`; sonraki değişiklik yalnız belgelerdir.
