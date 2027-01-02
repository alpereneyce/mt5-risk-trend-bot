# Windows masaüstü — ücretsiz RiskTrend demo kurulum paketi

**Kapsam:** Windows 10/11 x64, yalnızca ayrı demo hesabı + investor (salt okunur) parola. Kurulum hiçbir zaman broker emri göndermez, Algo Trading iznini açmaz, hesap numarası/parola istemez, Windows uyku/güvenlik ayarlarını kalıcı değiştirmez. 2 Ocak 2027’de kullanıcı bilgisayarında kurulum tamamlandı ve ilk sağlıklı salt gözlem örneği ekranda görüldü; 168 saatlik izleme henüz tamamlanmadı.

## Paket

Sohbette sağlanan ZIP içinde `tools/Start-WindowsDemo.cmd`, imzalı resmî MT5 web kurucusunu indiren `tools/windows_demo_setup.ps1`, salt okunur monitor araçları ve `payload/RiskTrend.ex5` ile SHA256 manifesti bulunur. EX5 [gerçek MetaEditor koşusundan](https://github.com/alpereneyce/mt5-risk-trend-bot/actions/runs/53148827398/artifacts/18405861014) alınır (0 hata, 0 uyarı). EA kaynak commit'i `4622dc832b7c89a10633b43eef461363ddf85e54`; son kurulum değişiklikleri EA kaynak veya risk parametrelerini değiştirmez. Derleme logu ve manifest pakette. Git deposu yalnızca kaynakları barındırır; derlenmiş EX5 GitHub Actions artifact'ındadır.

## Kullanım

1. ZIP'i güvenilir sohbet eki olarak indir ve ayrı bir klasöre tamamen çıkar. Windows dosyanın internetten indirildiğini işaretlerse, güvenilir kaynağı doğruladıktan sonra ZIP'in Özellikler ekranındaki Engellemeyi kaldır seçeneğini kullanıp yeniden çıkarabilirsin. Kurulum `RemoteSigned` ilkesini yalnız kendi PowerShell süreci için seçer; sistem/kurum güvenlik ilkelerini geçersiz kılmaz. Güvenlik yazılımını kapatma, genel yürütme ilkesini değiştirme.
2. `tools/Start-WindowsDemo.cmd` dosyasını çift tıkla. 1'inci menü seçeneği, resmî MetaQuotes web kurucusunu indirip Authenticode imzası geçerliyse açar. Windows ve MT5 kurulum/lisans ekranları kullanıcı tarafından onaylanır. MT5 zaten kuruluysa bu adımı atla. [MT5 kurulum belgeleri](https://www.metatrader5.com/en/terminal/help/start_advanced/installation).
3. MT5'i aç. Başka canlı terminaller açık kalmasın; **ayrı demo** hesabına yalnız investor parolasıyla giriş yap. Algo Trading düğmesi **kapalı** olmalı. Parolayı bu betiğe, GitHub'a veya sohbet mesajına yazma.
4. Menüden 2'yi seç. Betik tek açık, imzası doğrulanmış terminali bulur ve `origin.txt` yoluyla veri klasörü adaylarını eşleştirir. MT5'te File → Open Data Folder ile doğru klasörü karşılaştır; yalnızca dizin aynıysa büyük harfle `EVET` yaz (`evet` kabul edilmez). Paket hash'i doğruysa Experts klasörüne EX5 kopyalanır; farklı mevcut sürümün üzerine yazılmaz.
5. MT5 Navigator → Expert Advisors → Refresh. EURUSD H4 grafiğini aç ve RiskTrend'i tek örnek olarak ekle. Common → Allow Algo Trading **kapalı**, Inputs → `InpEnableEntries=false`. **MONITOR ONLY** durumunu bekle.
6. Menüden 3'ü seç. Onaylanan aynı terminal/klasör ve hash kontrolü, 35 saniye arayla iki sağlıklı ve ilerleyen heartbeat olmadan görev kurulmaz. Mevcut RiskTrend zamanlanmış görevi ezilmez. Yeni kayıt klasörü %LOCALAPPDATA%\RiskTrend altında benzersiz isim alır. Görev mevcut oturumda her 5 dakikada bir yalnızca güvenli JSONL durum kaydı yazar. İlk kayıt yaklaşık bir dakika sonra beklenir. Bilgisayar uykuya geçmemeli, MT5 ve Windows oturumu açık kalmalı; monitör kapatılabilir. Dizüstü bilgisayarı prize tak. Otomatik emir ve otomatik terminal yeniden başlatma yoktur.
7. Menü 4 görev durumunu ve kayıt klasörünü gösterir. 168 saat sonunda `demo-week.jsonl` dosyasını (özel, yalnızca güvenli EA öz bildirimi) ilet; [doğrulayıcı](../tools/verify_demo_history.py) örnekleri kontrol eder. Python gözlem kurulumu için gerekmez. Menü 5 yalnızca RiskTrend'in kendi görevi için elle onay alarak görevi kaldırır; kayıtları ve terminali değiştirmez.

## İlk yerel gözlem — 2 Ocak 2027

Kullanıcının paylaştığı ekran görüntüleri kurulumun tamamlandığını gösterdi: doğrulanmış EX5, tek EURUSD/H4 grafiğinde RiskTrend 1.080, demo investor (salt okunur) oturum, Algo Trading kapalı ve panelde `MONITOR ONLY | Entries: OFF`. Menü 3 zamanlanmış görevi oluşturdu; kayıt klasöründe `health.json` ve `demo-week.jsonl` dosyaları görüldü. Kullanıcının paylaştığı ilk `health.json` ekranındaki izinli durum alanları:

| Alan | Görülen değer |
|---|---|
| timestamp_utc | 2027-01-02T20:08:43.6337511Z |
| status | demo_monitor_only |
| process_count | 1 |
| heartbeat_fresh / heartbeat_age_seconds | true / 1.6 |
| journal_stale / journal_age_minutes | false / 17.7 |
| ea_self_report.connected / state_ok | true / true |
| ea_self_report.entries_enabled / guard | false / MONITOR ONLY |
| verified_ea_operation / verified_broker_connection | false / false |

Bu kayıt ekran görüntüsünden aktarılmıştır; özgün dosya veya sonraki örnekler uzaktan okunmadı. Son iki alanın false olması beklenir: yerel gözlem EA öz bildirimi olup bağımsız EA/broker doğrulaması değildir. Hesap kimliği, kullanıcı dizini ve ham ekran görüntüleri gizlilik için depoya eklenmedi. İlk örnek Türkiye saatiyle 2 Ocak 23:08:43; 168 saatin dolabileceği en erken zaman 9 Ocak 2027 23:08:43 (sonraki beş dakikalık örneği de bekle). Gerçek JSONL tarihçesi doğrulayıcıdan geçmeden 7 günlük gözlem başarılı sayılmaz. CMD, Not Defteri, Explorer ve GitHub kapatılabilir; MT5, Windows oturumu, ağ ve zamanlanmış görev açık/çalışır kalmalıdır. Uyku, hazırda bekletme, yeniden başlatma ve oturum kapatma örnek kaybı yaratabilir. Kurulum veya risk parametrelerini yeniden değiştirme gerekmiyor.

## Doğrulama sınırı

Script, mevcut EA'nın öz bildirimiyle `demo_monitor_only` kapısını kullanır, kullanıcının investor oturumunu ve Algo Trading ayarını bağımsız doğrulamaz. Bunlar kullanıcı tarafından ekranda kontrol edilmelidir. Windows CI içinde sözdizimi/hash testi ve terminal kapalıyken fail-closed test yapılır; CI tek başına kullanıcının bilgisayarında uçtan uca kurulum, real-time broker bağlantısı veya 168 saatlik çalışma kanıtı değildir. Herhangi bir hata gösterirse güvenlik kilidini açma, çıktıyı bildir. Ayrıntılar: [7 günlük izleme](VPS_RUNBOOK.md).
