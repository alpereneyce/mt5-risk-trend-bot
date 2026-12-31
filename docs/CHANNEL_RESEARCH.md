# Kanal araştırması — Baran Özcan / RiskTrend 0.4

**Araştırma: 31 Aralık 2026.** Bu belge, kamuya açık içeriklerden belirlenen genel teknik analiz kavramlarını, RiskTrend'in özgün ve sınanabilir kurallarından ayırır. Kanal sahibiyle iş birliği, onayı veya strateji performansına ilişkin doğrulama yoktur. Videolardaki eski fiyat hedefleri ve başarı iddiaları bot parametresi yapılmamıştır.

## 1. İncelenen materyal

| Kaynak | İncelenen bölüm | Kanıt türü |
|---|---|---|
| [Altcoin rallisi / işlem stratejileri](https://www.youtube.com/watch?v=NhqzQFw7T6s) (2021) | 02:27–05:45 MA kesişimi; 05:52–06:55 çanak-kulp; 07:03–09:22 50/200 MA; 09:29–12:55 RSI ve teyit; 13:18–14:23 çıkışlar | YouTube'da açılan Türkçe otomatik transkript; [ikincil zamanlı özet](https://yandex.com.tr/yaozet/finance/altcoin-rallisi-icin-al-sat-stratejileri-video-id1-zTKxCxWM) ile karşılaştırıldı |
| [Bitcoin, Ethereum ve dominans](https://www.youtube.com/watch?v=J0tDCCld1Vs) (2024) | 04:33–06:45 eski tepenin desteğe dönüşmesi; 15:21–18:09 BTC payı / haftalık kapanış; 19:46–23:14 trend kırılımı, W, retest, direnç | YouTube otomatik Türkçe transkript |
| [Bitcoin, altcoin ve altın değerlendirmesi](https://www.youtube.com/watch?v=ca5S_tAEgDw) (2026) | 04:48–06:00 haftalık trend ve tekrar test edilen destek; 10:19–13:10 faiz / riskli varlıklar; 15:05–20:51 göreli piyasa gücü ve piyasa büyüklüğü; 21:34–22:48 arz riski | YouTube otomatik Türkçe transkript |
| [Kanalın topluluk paylaşımları](https://www.youtube.com/channel/UCXgV_JoorsefSU_De-ZWu2Q) | 28 Aralık 2025 haftalık Bitcoin RSI örneği; H4 ve D1 kesişimiyle çanak-kulp paylaşımı; token arzı tartışması | İndekslenmiş kanal postları |
| [Kanalın bağlantı verdiği teknik analiz kursu](https://www.udemy.com/course/baranozcan/) | Mum şekilleri, formasyonlar, RSI, trend çizimi, destek-direnç, risk, DXY, BTC dominansı ve toplam piyasa değeri | Kamuya açık müfredat; ücretli dersler izlenmedi |

Otomatik altyazılar bazı terimleri hatalı yazıyor. Anlamı açık bölümlerden yararlanıldı; anlaşılmayan ayrıntılar açıklama olarak tahmin edilmedi. Videoların tamamı görsel olarak izlenmedi ve kanalın bütün arşivi taranmadı. Kursun müfredatı, bir konunun öğretildiğini gösterir; tek başına tam giriş-çıkış formülünün kanıtı değildir.

## 2. Yöntemler ve algoritmaya dönüşüm

| Gözlenen yöntem | Mantık | RiskTrend 0.4 karşılığı |
|---|---|---|
| 50/200 MA kesişimi | Kısa/uzun ortalama sıralaması değişir | H4 SMA50/200 yeni kesişimi, ters yönde simetrik sinyal; D1 SMA50/200 ve fiyat yönü zorunlu. Kaynağın 50/200 dönemleri korundu; SMA tercihi ve alt zaman dilimi matematiği bize ait. |
| MA50 geri çekilmesi | Trendde ortalama çevresine dönüş ve kapanış teyidi | İki kapalı mumdan yeni fiyat geri kazanımı veya ATR toleranslı taze retest; yalnızca temasa göre emir yok. |
| RSI uyumsuzluğu | Fiyat ve momentumun tepe/dip yönü ayrışır | Son iki önceden onaylanmış fiyat pivotunda eşzamanlı RSI karşılaştırması; en az 3 RSI puanı; son pivot en çok 16 mum yaşında. Tek başına işlem tetiklemez. İstenirse zorunlu teyit. |
| Yükselen/düşen trend çizgisi | İki veya daha çok salınımdan yön çıkarılır | İki onaylanmış tepe üzerinden azalan direnç ya da dip üzerinden artan destek projeksiyonu; son iki kapalı mum kapanış farkıyla taze kırılım. |
| Destek/direnç ve retest | Kırılan seviye yeni rol alabilir | Son onaylı pivot seviyesi ±0,25 ATR; önceki mum seviyeye değmemişken son mumun test edip doğru tarafta kapanması ya da yeni kapanış kırılımı. |
| W / ikili dip, ikili tepe | Benzer salınım noktaları ve aradaki boyun çizgisi | İki pivot farkı ≤0,25 ATR; boyun ile pivot arasında ≥1 ATR; ancak kırılım veya retest sonrası giriş adayı. |
| Çanak-kulp | İki benzer kenar, derin orta bölüm ve sığ kulp | İki onaylı tepe, arada en az altı mum; orta derinlik ≥1 ATR; kulp dibi çanağın üst yarısında ve kenardan aşağıda; boyun teyidi. Yuvarlaklığı ölçmez; **deneysel ve varsayılan kapalı**. Ters şekil kendi simetrik uyarlamamızdır. |
| Haftalık RSI örneği | Bitcoin'in geçmiş dip bölgeleri karşılaştırılır | İsteğe bağlı haftalık RSI alt alış eşiği 37, üst satış eşiği 63 (63 bizim simetrik tercihimiz). Varsayılan kapalı. Bir tarihsel örneği genel dip/tepe bulucu sanmıyoruz. |
| BTC / dominans / göreli güç | Altcoinler ayrı ele alınmadan genel piyasa gözlenir | İsteğe bağlı broker referans sembolünde aynı D1 MA rejimiyle filtre. BTC referansı altcoin grubu için kullanılabilir; otomatik dominans hesabı değildir. Varsayılan kapalı. |
| Stop-loss ve kademeli kâr | Çıkış planı, direnç ve trend bozulması | Yapısal pivot arkasında SL + ATR tamponu; en az 2 ATR, en çok 4 ATR (aşılırsa emir yok), lot riske göre düşürülür; TP 2R ve mevcut ATR trailing. Kademeli satış, hacimli mumla MA altı kapanışta piyasa çıkışı ve dominans tabanlı satış bu sürümde uygulanmadı. |
| Faiz, DXY, TOTAL/TOTAL2/TOTAL3, arz ve proje analizi | Teknik fiyat grafiğine ek temel / makro bağlam | Araştırma kaydı ve manuel izleme. MT5 OHLC verileri bu öğeleri tek başına sağlamadığından güvenilir veri bağlantısı olmadan otomatik işletilmiyor; referans filtresi bir vekildir, bu metrikleri hesaplamaz. |

Müfredatta geçen OBO/TOBO, üçgen, doji/çekiç vb. için bu araştırmada tam ve güvenilir video kuralları doğrulanmadı; bunlar ayrı modül olarak eklenmedi. Kanaldan izlenen yükseliş örnekleri kısa satış önerisi olarak yorumlanmadı; simetrik kısa taraf, yalnızca RiskTrend demo deneyi tasarımıdır.

## 3. Karar motoru

![Yeni teknik analiz karar akışı](images/technical.png)

1. Yalnızca tamamlanmış H4 mumlar. En yeni iki mumdan taze tetikleyici; pivotların sağ ve sol komşuları tamamlanmış olmalı ve son sinyal mumu pivotu doğrulamak için kullanılmaz.
2. D1 kapalı mumda SMA50>SMA200 ve kapanış>SMA200 ise alış yönü; tersi satış yönü. Yatay/kararsız rejimde emir yok. Yetersiz, gelecek zamanlı veya uyuşmayan veri engel.
3. En az bir **yeni** tetikleyici: MA kesişimi, MA retest, yatay seviye, trend çizgisi, ikili formasyon, isteğe bağlı çanak-kulp.
4. RSI varsayılan alış 52–70; satış 30–48. Confluence puanı MA ailesi, yapısal kırılım ailesi ve RSI uyumsuzluğu olmak üzere en çok üçtür; aynı çizginin kırılmasıyla ikili dip/çanak sinyalinin çakışması iki bağımsız kanıt sayılmaz. Varsayılan 1; D1 ve RSI aralığı bu puandan bağımsız zorunludur.
5. İsteğe bağlı referans rejimi ve haftalık RSI eşikleri; veri eksikse işlem atlanır.
6. Stop hesabı ile emir risk motoru. Aynı sembolde pozisyon varsa veya hesap izni, spread, marjin, günlük/zirve limiti, portföy bütçesi, lot, SL/TP kontrolleri başarısızsa yeni işlem yok.

Panel/Journal bit maskesi: 1=kesişim, 2=MA geri kazanımı, 4=yatay kırılım/retest, 8=trend çizgisi, 16=ikili formasyon, 32=çanak-kulp. Kombinasyonlarda değerler toplanır (ör. 20 = 4 + 16). Bitler kalıp tespiti; tek başına kesin emir veya güven olasılığı değildir.

## 4. Testler ve sınırlar

[Taşınabilir testler](TEST_RESULTS.md) ve [geçmiş piyasa verisi deneyi](MARKET_REPLAY.md) sonuçları ayrı tutulmuştur. Sinyal kuralları, kaynak içeriklerdeki genel analiz yöntemlerinden esinlenmiştir; sonuçları kanal sahibine atfedilemez. İşlem davranışı netting/hedging broker koşulları ve MetaEditor'da doğrulanana kadar sürüm prototiptir. Gerçek hesap yasaktır.


## v0.5 genişletmesi

[Analiz araçları, kaynaklar ve yeni kurallar](PLATFORMS.md) — TradingView yardımcı göstergesi, isteğe bağlı mum/formasyon teyidi ve üç dış piyasa filtresi. Yeni kurallar kanalın özel kodu veya birebir algoritması değil, bağımsız araştırma hipotezleridir.
