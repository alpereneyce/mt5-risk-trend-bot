# RiskTrend 0.4 — Demo kabul testi

Bu belge, prototipi doğrulamak için kontrol listesidir. Gerçek hesapta veya gerçek para ile test yapılmaz. Aşağıdaki MT5 maddeleri bu sürümde henüz yürütülmemiştir.

## 1. Derleme

- [ ] `MQL5/Experts/RiskTrend` klasörü MT5 veri dizinine kopyalandı.
- [ ] MetaEditor F7 ile derlendi; 0 hata, uyarılar incelendi.
- [ ] MetaEditor sürümü, broker demo sunucu adı (kişisel hesap numarası olmadan), tarih ve sembol listesi kaydedildi.
- [ ] EA Navigator'da listeleniyor.

## 2. Güvenlik

| Deney | Beklenen sonuç |
|---|---|
| Varsayılan ayar | MONITOR ONLY; yeni pozisyon yok |
| Hesap modu kontrolü | Kaynakta gerçek/yarışma reddi doğrulanır; gerçek hesapta emir testi yapılmaz |
| Aynı demo terminalinde ikinci örnek | OnInit başarısız; tek bot örneği |
| Algo Trading kapalı | Yeni emir veya stop güncellemesi yok |
| Yanlış sembol | Başlatma başarısız, Journal'da açıklama |
| Başka pozisyon / bekleyen emir var | Yeni işlem engellenir |
| Minimum lot bütçeden büyük | Emir yok, "Min lot too risky" |
| Marjin yetersiz | Emir yok; risk/margin engeli |
| Spread / ATR sınırı aşıldı | Emir yok, "High spread" |
| Sembolün kotasyonu eski | Emir yok |
| Geçersiz RSI sınırları / iki yön de kapalı | Başlatma reddedilir |
| Eski EMA: sadece crossover modu | Mevcut trendde yalnızca fiyat geri çekilmesi sinyal üretmez |
| Eski EMA: sadece pullback modu | Yeni hızlı/yavaş EMA kesişimi tek başına sinyal üretmez |
| Eski EMA: kombine mod | İki uygun tetikleyiciden biri; aynı mumda ikinci emir yok |
| Teknik H4/D1 trend yönü uyuşmuyor | Yeni emir yok |
| Gelecek zamanlı veya bayat üst zaman dilimi | Veri engeli |
| Teknik pivot yok veya stop 4 ATR üstünde | Yeni emir yok |
| Referans sembol ve haftalık RSI filtreleri ters | Yeni emir yok |
| Teknik skor 2, tek bağımsız aile sinyali | Yeni emir yok |
| Önceki kapanış veya uzun dönem verisi eksik | Emir yok; veri hazır olduğunda (gecikme sınırı içinde) yeniden deneme |
| Günlük eşik aşıldı | DAILY LOCK; ertesi broker gününde yeniden değerlendirme |
| Zirve eşik aşıldı | PEAK LOCK; sonraki broker gününde de devam |
| MT5 yeniden başlatıldı | Günlük/zirve ve belirsiz emir kilidi korunur; ilk yeni mum beklenir |
| Emir kabul edildi fakat pozisyon doğrulanamıyor | ENTRY LOCK; sonraki sembollere ve restart sonrası yeni emir yok |
| Gerçekleşme sonrası hesaplanan risk bütçeyi aşıyor | ENTRY LOCK; mevcut korumalı pozisyon izlenir |
| Zaman aşımı / PLACED yanıtı | ENTRY LOCK; Journal ve History incelemesi |
| Stop/target beklenmedik biçimde yok | Yeni girişler kilitli ve demo pozisyonu kapatma denemesi |
| Trailing aktif | Stop sadece riski azaltan yöne gider; ticket doğru, hedef korunur |

Kilitlerin testi için ayrı demo veya Strategy Tester senaryosu kullan; bu test için kayıp yaratmak amacıyla gerçek işlem yapılmaz. Demo terminalindeki kalıcı durumun silinmesi risk geçmişini sıfırlar; normal kullanımda bu değişkenleri silme. Yeni, ayrı bir demo deneyi yeni hesapla yapılabilir.

## 3. İlk backtest

1. Ctrl+R → Expert: RiskTrend.
2. Sembol: broker'ın uygun bir demo sembolü. InpSymbols boş; H4; D1 üst zaman dilimi; InpEnableEntries true (sadece tester).
3. Yeterli geçmişi kapsayan tarih aralığı seç; başlangıçta en az 203 H4 ve 202 D1 kapalı mumluk ısınma payı ve mümkün olan gerçek tick verisi.
4. Model: **Every tick based on real ticks** (varsa). Görsel modda pozisyonların SL/TP ve trailing değişikliklerini kontrol et.
5. History/equity ve Journal'ı incele; neden emir açılmadığını panelden kontrol et.
6. Farklı piyasa/kontrat özellikleri olan sembollerde tek tek tekrarla.
7. Teknik ve eski EMA stratejisini, teknik puan 1/2 ve çanak-kulp açık/kapalı seçeneklerini aynı zaman dilimi ve başlangıç sermayesi, risk ayarları, sembol ve maliyetlerle karşılaştır; ardından seçilen parametreleri optimizasyonda kullanılmamış ayrı bir zaman aralığında doğrula; daha sonra doğru broker sembollerini CSV ile çoklu test et. Tester ana sembolünün tick'lerinin diğer sembolleri ne sıklıkla tarattığını kontrol et.

## 4. Sonuç kaydı

| Metrik | Sonuç |
|---|---|
| MT5 ve MetaEditor sürümü | Ölçülmedi |
| Test tarih aralığı / sembol | Ölçülmedi |
| Toplam işlem sayısı | Ölçülmedi |
| Profit factor | Ölçülmedi |
| Net sonuç / komisyon / swap | Ölçülmedi |
| Maksimum özkaynak düşüşü | Ölçülmedi |
| Emir reddi sayısı | Ölçülmedi |
| Günlük ve zirve kilidi | Ölçülmedi |
| Restart sonrası durum | Ölçülmedi |

Geçmiş performans gelecekteki performansı garanti etmez. Backtest ve demo sonuçları gerçek piyasa ile aynı değildir. Hata, beklenmeyen emir veya risk farkı görülürse yeni emir iznini kapat, günlükleri sakla ve sürümü düzelt.

## 5. Demo ileri test

MT5 derleme ve testler geçerse, özel ve kişisel olmayan bir demo hesapla önce yalnızca izleme, sonrasında kontrollü sanal emir testi yapılır. Birkaç farklı volatilite koşulu, piyasa kapanışı/açılışı, kotasyon kesintisi, yeniden başlatma ve retcode senaryoları görülmelidir. VPS bağlantısı koptuğunda MT5'in çalıştığı, mobil uygulamada pozisyonların görünürlüğü ayrı doğrulanmalıdır.


## v0.5 ek kontrolleri

- Varsayılan kapalı yeni filtrelerle v0.4 davranışı korunur.
- OBO/TOBO ve üçgen: pivot teyidinden önce veya eski kırılımla giriş yapılmaz.
- Doji, yönlü mum, üç yöntem ve geçersiz OHLC durumlarını test edin.
- Dış piyasa filtresini aynı/ters yön, eksik/seans dışı veri ve geçersiz sembolle test edin.
- Pine Editor'da ayrı derleme ve bar replay, HTF kapanış zamanlaması ve alarm testi yapın. TradingView sinyalleri MT5 işlemleri ile otomatik eşlenmez.


## v0.6 araştırma kapısı

- Çevrimdışı 12 aday ve 3 ayrı ileri dönem için [sonuçları](RESEARCH_V06.md) inceleyin. NONE, başarısız seçimdir; otomatik ayar üretme.
- [Native doğrulama](NATIVE_VALIDATION.md) sırasıyla yapılmadan broker veya Pine doğrulanmış sayılmamalı.
