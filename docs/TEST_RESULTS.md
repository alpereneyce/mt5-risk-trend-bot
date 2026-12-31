# RiskTrend v0.4 — Yerel test raporu

**Durum:** 31 Aralık 2026, kaynak kod ve taşınabilir testler başarılı.
MetaEditor ve gerçek MT5 Strategy Tester bu Linux ortamında mevcut değildir; MT5 derlemesi, gerçek tick geçmişi, demo broker bağlantısı, kâr/zarar oranları henüz doğrulanmamıştır.

## Tek komutla çalıştırma

```bash
bash tests/run.sh
```

Gerekli araçlar: C++17 derleyicisi, Python 3 ve Bash. Testler ağ bağlantısı veya hesap gerektirmez. GitHub Actions aynı komutu çalıştıracak şekilde tanımlıdır.

## Sonuç

| Grup | Başarılı |
|---|---:|
| Aynı MQL5 risk matematiği fonksiyonlarında assertion | 2.040 |
| Aynı MQL5 teknik analiz fonksiyonlarında assertion | 36 |
| Yapısal kaynak kontrolü | 29 |
| Sentetik ana EA senaryosu | 67 |
| Senaryolardaki assertion | 267 |
| Başarısız son kontrol | 0 |

67 senaryo, 267 assertion'ın gruplarıdır; 67'yi ayrıca toplama. Yapısal kontrol ve C++ uyarlaması MT5 derleyicisi yerine geçmez.

### Sentetik senaryolar

| Grup | Kapsam |
|---|---|
| Hesap ve izinler | Gerçek hesap reddi, yarışma hesabı reddi, tester izni, izleme modu, işlem izninin kapalı olması, hesap değişikliği, bağlantı kesintisi |
| Veriler | Geçersiz ayar/sembol, yetersiz mum ve yeniden deneme, geçersiz önceki kapanış, uzun RSI dönemi, gecikmiş mum, eski kotasyon, sinyal yok, yön izinleri |
| Alış / satış | Alış ve tahmini risk hesabı, satış ve SL/TP yönleri; iki giriş modu ve kombine mod, geri çekilme, tek mumda yinelenen emir engeli, ayarlanabilir RSI |
| Risk | Spread, minimum lot, yetersiz/geçersiz serbest marjin, toplam portföy bütçesi, gerçekleşme sonrası risk aşımı, kâr hesaplaması başarısız, stop emir türü desteklenmiyor |
| Emir/pozisyon | Bekleyen emir, yabancı pozisyon, çoklu sembol ve yinelenen sembol, azami pozisyon, açık ret, doğrulanmayan işlem, timeout, PLACED |
| Kalıcı durum | Günlük kilit ve yeniden başlatma, zirve kilidi, eksik durum, tek instance, durum yazma hatası |
| Koruma | Long trailing, short trailing, korumasız pozisyonun çıkış denemesi |

## V0.4 teknik motor

- 36 saf teknik analiz assertion'ı: iki onaylı pivot, fiyat kapanışı, geri testin tazeliği, trend çizgisi, ikili dip/tepe, çanak-kulp yaklaşımı, RSI uyumsuzluğu, bağlı sinyallerin tek aileye sayılması, geçersiz ayar/veri.
- 15 yeni sentetik EA senaryosu: gerçek giriş yolunda teknik alış ve satış tetikleyicileri, yapısal stop ve risk, D1 veto/eksik/gelecek veri, eksik pivot, büyük stop, haftalık RSI, referans, geçersiz referans, monitor, eksik mum, geçersiz zaman dilimi, skor ve spread.
- Eski 52 senaryo yeniden geçti. Demo kilidi, emir yazma öncesi kalıcı kilit, risk limitleri ve park edilmiş eski EMA modu korundu.
- Ayrı [geçmiş OHLC deneyi](MARKET_REPLAY.md) (ETH H4, BTC H1), gerçek MT5 broker backtesti değildir.

## V0.3 parametre ve sinyal güncellemesi

- EMA 20/50/200, H1, RSI/ATR 14, stop 2 ATR, hedef/stop oranı 2:1 ve tüm işlem/portföy/kayıp risk varsayılanları aynen korundu.
- Yeni varsayılan kombine giriş modunda yeni EMA kesişimi veya trend yönünde hızlı EMA'yı yeniden geçen kapanmış fiyat sinyal üretebilir. Yalnızca bir trendin devam etmesi veya henüz kapanmamış mum yeterli değildir.
- RSI aralıkları ve yön seçimleri doğrulanır. Geçersiz veya sonsuz sayısal parametreler reddedilir. Isınma kontrolü en uzun gösterge dönemine göre yapılır.
- Yeni 12 sentetik senaryo ve 23 ortak fonksiyon assertion'ı; önceki risk ve emir güvenliği senaryoları da yeniden çalıştırıldı. Parametreler piyasa geçmişi üzerinde optimize edilmedi.

## V0.2 testinde bulunan ve düzeltilen hata

İlk senaryoda sahte broker, ilk emre kabul yanıtı döndürdü ama henüz pozisyon göstermedi. Önceki kod aynı taramada ikinci sembole emir gönderebildi. Bu senaryo v0.1'de başarısız oldu.

V0.2, emirden önce terminal durumunda kalıcı bir giriş kilidi yazar. Açık ret veya gerçekten görünür, SL/TP'li ve hesaplanan risk bütçesine uygun pozisyon doğrulanmadan bu kilit temizlenmez. Timeout, PLACED, görünmeyen pozisyon, başarısız risk hesabı veya aşırı gerçekleşme sapması yeni girişleri durdurur. Yeniden başlatmada kilit korunur. Ayrıca geçersiz serbest marjin değerleri artık reddedilir.

Aynı testler düzeltmeden sonra başarılı oldu. Kilit, olağan broker işlemi gecikmesinde de tetiklenebileceğinden konservatiftir (daha az demo işlem). Bu bir otomatik yeniden bağlanma veya emir mutabakatı çözümü değildir.

## Neyi kanıtlamaz?

- Sözdizimi adaptörü MQL5'i tamamen derlemez; MQL5 terminal API'leri sınırlı sahte uygulamalarla çalıştırılır. Örneğin broker slippage, kontrat hesap modları, gerçek fill politikasını birebir simüle etmez.
- Karar testleri için fiyat ve indikatör değerleri deterministik olarak verilmiştir. Backtest değildir; kârlılık, başarı oranı veya piyasa performansı çıkarılamaz.
- Gerçek MT5 derlemesi ve Strategy Tester için [kabul test planı](TEST_PLAN.md) hala çalıştırılmalıdır.
