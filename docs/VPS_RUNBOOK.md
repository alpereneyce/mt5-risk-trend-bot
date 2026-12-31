# Windows VPS / 7 gün 24 saat demo işletim planı

**VPS sağlanmadı, ücretli hizmet açılmadı, hiçbir hesaba giriş yapılmadı.** Bu plan mevcut bir Windows VPS veya sürekli açık Windows bilgisayar gerektirir. Telefon yalnızca uzaktan izler. Piyasalar işlem saatlerinde açıktır; sürekli süreç çalışması sürekli işlem anlamına gelmez.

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
