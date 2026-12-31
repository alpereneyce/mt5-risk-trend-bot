# RiskTrend v0.2 — Yerel test raporu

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
| Aynı MQL5 risk matematiği fonksiyonlarında assertion | 2.017 |
| Yapısal kaynak kontrolü | 19 |
| Sentetik ana EA senaryosu | 40 |
| Senaryolardaki assertion | 170 |
| Başarısız son kontrol | 0 |

40 senaryo, 170 assertion'ın gruplarıdır; 40'ı ayrıca toplama. Yapısal kontrol ve C++ uyarlaması MT5 derleyicisi yerine geçmez.

### Sentetik senaryolar

| Grup | Kapsam |
|---|---|
| Hesap ve izinler | Gerçek hesap reddi, yarışma hesabı reddi, tester izni, izleme modu, işlem izninin kapalı olması, hesap değişikliği, bağlantı kesintisi |
| Veriler | Geçersiz ayar/sembol, yetersiz mum ve yeniden deneme, gecikmiş mum, eski kotasyon, sinyal yok, kısa pozisyon kapalı |
| Alış / satış | Alış ve tahmini risk hesabı, satış ve SL/TP yönleri |
| Risk | Spread, minimum lot, yetersiz/geçersiz serbest marjin, toplam portföy bütçesi, gerçekleşme sonrası risk aşımı, kâr hesaplaması başarısız, stop emir türü desteklenmiyor |
| Emir/pozisyon | Bekleyen emir, yabancı pozisyon, çoklu sembol ve yinelenen sembol, azami pozisyon, açık ret, doğrulanmayan işlem, timeout, PLACED |
| Kalıcı durum | Günlük kilit ve yeniden başlatma, zirve kilidi, eksik durum, tek instance, durum yazma hatası |
| Koruma | Long trailing, short trailing, korumasız pozisyonun çıkış denemesi |

## Test sırasında bulunan ve düzeltilen hata

İlk senaryoda sahte broker, ilk emre kabul yanıtı döndürdü ama henüz pozisyon göstermedi. Önceki kod aynı taramada ikinci sembole emir gönderebildi. Bu senaryo v0.1'de başarısız oldu.

V0.2, emirden önce terminal durumunda kalıcı bir giriş kilidi yazar. Açık ret veya gerçekten görünür, SL/TP'li ve hesaplanan risk bütçesine uygun pozisyon doğrulanmadan bu kilit temizlenmez. Timeout, PLACED, görünmeyen pozisyon, başarısız risk hesabı veya aşırı gerçekleşme sapması yeni girişleri durdurur. Yeniden başlatmada kilit korunur. Ayrıca geçersiz serbest marjin değerleri artık reddedilir.

Aynı testler düzeltmeden sonra başarılı oldu. Kilit, olağan broker işlemi gecikmesinde de tetiklenebileceğinden konservatiftir (daha az demo işlem). Bu bir otomatik yeniden bağlanma veya emir mutabakatı çözümü değildir.

## Neyi kanıtlamaz?

- Sözdizimi adaptörü MQL5'i tamamen derlemez; MQL5 terminal API'leri sınırlı sahte uygulamalarla çalıştırılır. Örneğin broker slippage, kontrat hesap modları, gerçek fill politikasını birebir simüle etmez.
- Karar testleri için fiyat ve indikatör değerleri deterministik olarak verilmiştir. Backtest değildir; kârlılık, başarı oranı veya piyasa performansı çıkarılamaz.
- Gerçek MT5 derlemesi ve Strategy Tester için [kabul test planı](TEST_PLAN.md) hala çalıştırılmalıdır.
