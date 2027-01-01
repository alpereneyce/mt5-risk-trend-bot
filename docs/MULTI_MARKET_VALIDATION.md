# Native validation extension — risk and data evidence (1 Ocak 2027)

RiskTrend v0.8 EA stratejisi ve risk ayarları değişmedi. Bütün deneyler eğitim amaçlı, sanal bakiye ile; gerçek veya canlı demo emirleri gönderilmez. GitHub Actions host runner'ı geçicidir, ücretsiz standart ortam kullanılır; ücretli VPS veya veri hizmeti alınmaz.

## Önceden belirlenmiş deney planı

- Başlangıç/bitiş tüm piyasalar için eşit: 2025.05.28–2026.12.30 (önceki EURUSD veri boşluğu nedeniyle, performansa göre seçilmedi); özgün 2025.01.01–2026.12.30 tam veri denetimi de manuel seçenek olarak korunur.
- EURUSD, GBPUSD, XAUUSD, BTCUSD, US500 ve XTIUSD ayrı ayrı H4/D1 stratejisiyle Model=4, sanal 10.000 USD, optimizasyonsuz. Bunlar tüm dünya piyasalarını kapsamaz; toplam portföy backtesti değildir. Broker isimleri tam eşleşmeli; olmayan sembol başka bir sembolle otomatik değiştirilmez. USOIL, SP500 ve USTEC ayrı manuel seçeneklerdir.
- D1 ısınma ve örnek tick kapıları değişmedi; ilk/tam dönem örneklerinin tüm tarih kapsamını garanti etmediği unutulmamalı. Her sembolün kendi hazırlığı ve rapor kimliği doğrulanır. Tek bir marketin başarısızlığı diğerlerini iptal etmez.
- Yeni rapor ayrıştırıcı yalnız izinli sayısal net kâr/zarar, brüt sonuçlar, PF, Sharpe, drawdown, kazanma oranı gibi ölçümleri çıkarır. Ham HTML, hesap, kullanıcı veya günlükler dışarı aktarılmaz. Eksik alan null kalır. 30 işlem eşiği yalnız tanımlayıcı örnek büyüklüğü işaretidir; stratejiyi onaylamaz. Kalite kontrolünü geçemeyen raporlar performans kanıtı değildir.
- EURUSD'de gerçek demo EA'nın normal grafik üzerinde *yalnız gözlem* koşusu: read-only investor kimliği, terminal algoritmik işlem izni kapalı, InpEnableEntries=false, sadece taze ve artan en az üç heartbeat ve en az 60 saniyelik süre doğrulanır. 110 saniyelik sınırlı smoke testi, 7/24 devamlılık veya demo emir yürütme/forward testi değildir. Ayrılmış runner sonlandırılır.
- TradingView Pine Editor gerçek derlemesi, erişilebilir kullanıcı oturumu varsa, bağımsız kontrol. Statik kaynak kontrolü gerçek Pine derlemesi değildir.

## GitHub'da çalıştırma

Actions → Native broker Strategy Tester (explicit verification) → Run workflow → main. Yalnız önceden yetkilendirilmiş ayrı demo ve investor secrets için use_demo_secrets. market_suite seçeneği altı bağımsız runner; tek piyasa için single_symbol. observe_demo yalnız EURUSD için gözlemi etkinleştirir. test_from=2025.05.28, test_to=2026.12.30. Tam dönem varsayılanı değişmedi.

Her runner `strategy-tester-attempt-SEMBOL` adlı artifact içinde yalnızca güvenli JSON kanıtlarını saklar. Yeşil rapor veri/model doğrulaması anlamına gelir; kâr, drawdown veya 24/7 çalışma garantisi değildir.

Resmî belgeler: [MT5 tester raporu](https://www.metatrader5.com/en/terminal/help/algotrading/testing_report), [terminal başlangıç ayarları](https://www.metatrader5.com/en/terminal/help/start_advanced/start).
