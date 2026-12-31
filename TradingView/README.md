# RiskTrend — TradingView analiz yardımcısı

1. [TradingView](https://www.tradingview.com/) grafik ekranında Pine Editor'u aç.
2. [RiskTrend_Analysis.pine](RiskTrend_Analysis.pine) içeriğini yapıştır; kaydet, derle ve grafiğe ekle.
3. Örnek araştırma zaman dilimi H4 ve üst zaman dilimi D1; üst zaman dilimi grafikten kesinlikle büyük olmalı.
4. Yeşil/kırmızı üçgenler yalnızca kapanmış grafikteki araştırma adaylarıdır. Emir veya yatırım tavsiyesi değildir.
5. [Örnek izleme listesi](watchlist_example.txt): sembollerin veri sağlayıcısı ve erişimini doğrula.
6. Dış piyasa filtreleri başlangıçta Off; ancak analiz hipotezi ve veri doğrulandıktan sonra demo amaçlı aç.
7. Alarm kullanılabilir, ancak webhook ve otomatik işlem bağlantısı yoktur.

Gösterge kapalı üst zaman dilimi verisine ve doğrulanmış pivotlara dayanır. MT5 ile tam eşdeğer değildir (formasyonlar ve risk yönetimi MT5'te daha kapsamlıdır). Pine Editor derlemesi ve grafik üzerinde görsel doğrulama bu ortamda yapılmamıştır.

[Yöntemler ve araştırma](../docs/PLATFORMS.md)
