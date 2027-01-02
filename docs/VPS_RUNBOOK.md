# Windows VPS / 7 gün 24 saat demo işletim planı

**Kalıcı VPS sağlanmadı, ücretli hizmet açılmadı.** Yetkili demo investor bağlantısı geçici CI runner üzerinde doğrulandı; 2 Ocak 2027’de kullanıcının Windows masaüstünde [ilk yerel salt gözlem örneği](WINDOWS_DEMO_SETUP.md#ilk-yerel-gözlem--2-ocak-2027) görüldü. 168 saatlik kabul bekliyor; VPS kurulmadı. Bu plan mevcut bir Windows VPS veya sürekli açık Windows bilgisayar gerektirir. Telefon yalnızca uzaktan izler. Piyasalar işlem saatlerinde açıktır; sürekli süreç çalışması sürekli işlem anlamına gelmez.

1. Operatör Windows VPS'de resmi MT5 kurar ve yalnızca ayrı **demo** hesabıyla giriş yapar. Parola, hesap numarası, lisans veya sunucu adresi depoya yazılmaz.
2. Native compile artifact'ından doğrulanmış EX5 kullan veya [native kurulum](NATIVE_VALIDATION.md) ile derle. Demo terminalinde tek grafik/tek örnek; otomatik giriş kapalı, günlük ve zirve limitleri korunur.
3. Demo girişlerini etkinleştirmeden önce gerçek tick Strategy Tester ve [kabul planı](TEST_PLAN.md) tamamlanır. v0.6 ve v0.7 araştırmalarında seçim kapısı geçilmedi. Başarılı demo ileri test olmadan otomatik giriş açılmamalıdır.
4. Windows Task Scheduler'da, VPS kullanıcısının oturumuna bağlı, 5 dakikada bir tekrar eden bir görev olarak `powershell.exe` çalıştır; argümanlar (gerçek yollarla değiştir):

```powershell
-NoProfile -File "C:\RiskTrend\tools\monitor_mt5.ps1" -Terminal "C:\MT5\terminal64.exe" -DataDirectory "C:\MT5" -OutputPath "C:\RiskTrend\health.json"
```

5. Script yalnız süreç ve son terminal/EA günlük dosyası değişim zamanını kontrol eder, JSON durum dosyası yazar (günlük içeriği ya da kimlik bilgisi yok). Kayıp süreç, eksik veya eski günlükte çıkış kodu 2. Sessiz piyasa veya normal hafta sonu eski günlük üretebilir. Taze günlük EA'nın bağlı/sağlıklı olduğunu kanıtlamaz; MT5 paneli, bağlantı, demo hesabı, kilit durumu ve açık pozisyonlar operatör tarafından ayrıca kontrol edilir.
6. Otomatik yeniden başlatma veya kilit temizleme yok. Kesinti sonrası terminal/Journal, risk durumu ve açık pozisyonları operatör değerlendirir. Planlı Windows güncellemeleri/yeniden başlatmalar ve VPS erişim kaybı için alarm/manuel müdahale planı gerekir. Telefonla güvenli uzak masaüstü üzerinden gözlemle.
7. GitHub Actions geçici runner'dır; VPS olarak kullanılmaz. Uzun süreli demo yürütme doğrulaması için süre, işlem sayısı, gerçek maliyet, kayıp ve hata ölçümleri kaydedilir.

PowerShell gözlem aracı Windows ortamında denenmelidir; Linux taşınabilir testleri gerçek Windows/VPS çalışması değildir.

## v0.8 — EA heartbeat ve zamanlanmış gözlem

EA v0.8'i demo grafiğine **giriş izni kapalı** şekilde ekle. 30 saniyede bir `MQL5/Files/RiskTrend/heartbeat.csv` yazılır; normal EA kaldırma işleminde silinir. Hesap kimliği, bakiye, broker adı veya emir kaydı yoktur. Dosya yalnızca EA'nın öz bildirimidir: dışarıdan doğrulanmış broker bağlantısı, emir gerçekleşmesi veya işlemlerin kârlılığı değildir.

Windows'ta önizleme ve kurulum:

```powershell
./tools/install_monitor_task.ps1 -Terminal "C:\MT5\terminal64.exe" -DataDirectory "C:\MT5" -WhatIf
./tools/install_monitor_task.ps1 -Terminal "C:\MT5\terminal64.exe" -DataDirectory "C:\MT5"
```

Bu görev mevcut Windows kullanıcısının interaktif oturumunda her 5 dakikada bir yalnız gözlem çalıştırır; kullanıcı oturumu kapalıysa çalışma garantisi yoktur. `DataDirectory` MT5 File → Open Data Folder menüsünde görülen gerçek klasör olmalıdır. Görev hiçbir terminali otomatik başlatmaz/durdurmaz ve emir izni açmaz. JSON varsayılan olarak `%LOCALAPPDATA%\RiskTrend\health.json`. `demo_monitor_only` normal izleme; eski/eksik/geçersiz heartbeat, bağlantı kaybı, risk kilidi veya çalışmayan terminal kod 2 ile bildirilir. İşlem etkinlik öz bildirimi, bağımsız doğrulanmış bağlantı veya gerçek iş emri değildir. Kullanıcının VPS erişimi ve demo oturumu olmadan uygulanmış dağıtım sayılamaz.


## 7 günlük salt okunur gözlem kanıtı (1 Ocak 2027)

[Gerçek 110 saniyelik demo gözlem kanıtı](MULTI_MARKET_VALIDATION.md) mevcut. Ücretsiz kalıcı Windows bilgisayarı açık tutarak 7 gün (168 saat) gözlem kaydı alabilirsin. **Demo-only, investor erişimi; terminal algoritmik işlem izni kapalı, EA InpEnableEntries=false.** Gerçek veya demo emirleri bu gözlemde gönderilmez.

1. Terminali aç, ayrı demo hesaba bağlan, EA'yı tek EURUSD/H4 grafiğinde girişler kapalı şekilde çalıştır. MT5 File → Open Data Folder ile gerçek veri dizinini doğrula.
2. RiskTrend dosyalarını kendi Windows bilgisayarına al; PowerShell'de gerçek dosya yollarıyla önce önizle, sonra görevi kur. Yeni ve başka testte kullanılmamış JSONL yolu seç.

```powershell
./tools/install_monitor_task.ps1 -Terminal "C:\MT5\terminal64.exe" -DataDirectory "C:\MT5" -HistoryPath "C:\RiskTrend\demo-week-01.jsonl" -WhatIf
./tools/install_monitor_task.ps1 -Terminal "C:\MT5\terminal64.exe" -DataDirectory "C:\MT5" -HistoryPath "C:\RiskTrend\demo-week-01.jsonl"
```

3. 5 dakikada bir son durum JSON'u ve yeni JSONL satırı yazılır; başarısız durumlar da tutulur. PC'yi ve terminali açık bırak. Görev terminali yeniden başlatmaz, risk kilidini temizlemez, işlem izni açmaz. Telefonla gözlem yapabilirsin.
4. 168 saatten sonra Python 3 (standart kütüphane, ücretsiz) ile kontrol et:

```powershell
python tools/verify_demo_history.py "C:\RiskTrend\demo-week-01.jsonl"
```

Doğrulayıcı en az 168 saatlik kronolojik kayıt, en çok 10 dakikalık örnek aralığı, tek terminal ve tüm örneklerde taze, bağlı, girişler kapalı, risk durumu sağlıklı EA öz bildirimini ister. Kayıp/sağlıksız örnek varsa çıkış 2. Düzgün sonuç dahi her saniyenin kesintisiz çalıştığını veya bağımsız broker/işlem yürütme başarısını kanıtlamaz; yalnız örneklenmiş gözlem zincirini doğrular. Kaydı yerel tut, hesap bilgisi ekleme. Yerel ilk örnek 2 Ocak 2027’de görüldü; tam 7 günlük kayıt henüz elde edilmedi; sentetik doğrulama testleri ve CI durdurulmuş-terminal kayıt deneyi bunun yerini tutmaz.
