# RiskTrend — TradingView analiz yardımcısı

1. [TradingView](https://www.tradingview.com/) grafik ekranında Pine Editor'u aç.
2. [RiskTrend_Analysis.pine](RiskTrend_Analysis.pine) içeriğini yapıştır; kaydet, derle ve grafiğe ekle.
3. Örnek araştırma zaman dilimi H4 ve üst zaman dilimi D1; üst zaman dilimi grafikten kesinlikle büyük olmalı.
4. Yeşil/kırmızı üçgenler yalnızca kapanmış grafikteki araştırma adaylarıdır. Emir veya yatırım tavsiyesi değildir.
5. [Örnek izleme listesi](watchlist_example.txt): sembollerin veri sağlayıcısı ve erişimini doğrula.
6. Dış piyasa filtreleri başlangıçta Off; ancak analiz hipotezi ve veri doğrulandıktan sonra demo amaçlı aç.
7. Alarm kullanılabilir, ancak webhook ve otomatik işlem bağlantısı yoktur.

Gösterge kapalı üst zaman dilimi verisine ve doğrulanmış pivotlara dayanır. MT5 ile tam eşdeğer değildir (formasyonlar ve risk yönetimi MT5'te daha kapsamlıdır). **1 Ocak 2027:** Gerçek Pine Editor v6 derlemesi ve dört H4 grafikte (AAPL, EURUSD, BTCUSD, USOIL) görsel kontrol başarılı. Betik özel My scripts listesinde `RiskTrend v0.8 | Research companion` adıyla doğrulandı; kaynak değişmedi. Basic plan intraday Bar Replay’i engelledi, dinamik replay doğrulaması bekliyor. [Ayrıntılı sonuç ve sınırları](../docs/MULTI_MARKET_VALIDATION.md#tradingview-doğrulama-durumu).

[Yöntemler ve araştırma](../docs/PLATFORMS.md)
