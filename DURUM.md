# Buz Hattı (gece-vagonu) — durum (25.12.2026, sürüm 0.11.6)

Godot 4.7.2, 2B yan görünüş, Compatibility. Karlı gecede tren savunması. Görseller kodla üretilir; sesler gerçek kayıt (`ses/KAYNAK.txt`); müzik CC0 (`muzik/KAYNAK.txt`).

- **Tamamlanma (tahmin):** %75. Oynanabilir prototip; elle (insan) oynanmadı, botlarla ve otomatik turla doğrulandı.
- **Sürüm:** 0.11.5 (25.12.2026): GitHub ve itch.io'da. Google Play paketi hazır, yüklenmedi.
- **Son yedek:** `_yedek\gece-vagonu_20261219-041201_v0-1-1-arayuz.zip`. Kalan: insan testi.
- **Yayın görselleri:** `yayin-gorsel\` (ekran-1..4, afis, kapak, ikon; `-- --oto=yayin` ile üretilir).

## Çalıştırma

```powershell
godot --path .
```

- Testler: `godot --headless --path . --script res://tests/test_cekirdek.gd` (87/87)
- Profiller: `--script res://tests/profil.gd` (tek kişi), `-- --iki` (iki kişi)
- Otomatik tur: `-- --oto=ekran | perf | yayin`

## Oyun

- Tren durmadan gider. Hızı basınca bağlı; kabinde kürek atınca basınç artar ve kömür harcanır. Kürek atan oyuncu ateş edemez.
- Sürü arkadan koşar. Tren yavaşsa zombiler son vagona yapışıp vurur, sonra çatıya tırmanır. Tren hızlanınca yapışanlar düşer.
- Her vagon ve yolcu treni ağırlaştırır. Son vagon elle ayrılırsa tren hafifler ve yolcular öne geçer; vagon kırılırsa yolcuları kaybolur.
- Mermi bitince tekme atılır: çatıdaki zombi trenden düşer.
- **Tünel (0.2.0):** `tuneller`, `_tunel_adim`. Çatıdaki zombi 5 hasar alır (iri kalır), ayakta duran oyuncu 18; eğilen ya da kürek atan zarar görmez. İlk yolda hep 1 tünel var.
- **Hatlar (0.2.0):** `S.HAT`: ova, dağ, tipi, köy. İstasyonda ikisi sunulur, Q ile seçilir.
- **Ara sahneler (0.7.0):** `ara_sahne.gd` (bant, yazı, geçme; bütün Godot oyunlarında aynı dosya), `sahneler.gd` (sahneler; `sahne.kamera` kadrajı kendi kurar). Giriş ilk oyunda; Ayaz istasyonu ve son ayak tek kişide birer kez; varış her zaferde, yenilgi ilk seferde. Görülenler `user://sahne.cfg`; `Oto` çalışırken açılmaz.
- 5 istasyon. İstasyonda tamir, mermi, kömür, ilk yardım ve 3 tür vagon satılır, yeni yolcular biner.
- Son ayakta gökyüzü şafağa döner.
- Aynı klavyede iki kişi (biri makinist, biri nişancı). En iyi sonuç ve ayarlar kaydedilir.

## Ölçümler

- 1280×720: 5 vagon ve 41 zombiyle 60 FPS, %95 kare 16,7 ms, 40 MB. Çam katmanı `draw_primitive`'e geçince 48 FPS'ten 60 FPS'e çıktı.
- 960×540 okunur.
- Profiller 0.2.0 (tek kişi botlar): tohum 5 ve 8'de görülen 15 oyunun 7'si zafer (14–17 dk). Acemi 5 dk'da, sıradan 9–14 dk'da kaybediyor; 0.1.1 ile yakın.

## Denenmeyen / bilinen eksik

- İnsan eliyle oynanmadı (fare nişanı, gerçek tuşlar ve iki kişilik klavye çakışması denenmedi). Ses kulakla dinlenmedi.
- Gerçek oyun koluyla denenmedi. İçerik az: tek zombi seti, 3 vagon türü.
- Zayıf cihazda ölçülmedi.

## Dokunmatik (v0.3.0, 22.12.2026)
- `dokunmatik.gd` dokunuşu klavye tuşuna çevirir; düğmeler `ana.gd`/`main.gd` içindeki `_dokun_duzen` ile seçilir. Üretilen tuşlar `ekran_tusu` meta işareti taşır (cihaz no değiştirilirse InputMap eşleşmez).
- 844x390 ve dik ekran benzetiminde denendi; gerçek telefonda denenmedi.

## Dil, ses, paylaşma (v0.4.0, 22.12.2026)
- dokunmatik.gd ile aynı klasördeki `ortak.gd`, `dil.gd`, `ceviri.gd`. Kodda Türkçe metin anahtardır; yeni metin ekleyince `ceviri` tablosuna İngilizcesi de eklenir (`#` sayı, `{}` herhangi metin, sıra aynı kalmalı).
- Çevrilmemiş metinler: `godot --path . -- --dil=en` kapanırken `EKSIK` satırı yazar.

## v0.4.2 (22.12.2026)
- Telefonda düğmeler trenin altında tek sırada; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- Dokunmatikte ayrı metin: çeviri tablosunda `DOKUNMA`. Paylaşma düğmesi tıklanarak denendi.

## v0.5.0 (22.12.2026)
- Oynadıkça açılan üç yeni lokomotif: Rüzgâr (toplam 6 km yol), Kale (150 zombi) ve Şimşek (ilk varış); her birinin iyi ve zayıf yanı var.
- Lokomotifler: `S.LOKO`/`LOKO_SIRA`, renk `P.LOKO`, kayıt `top_yol`, `top_oldurulen`, `loko`. Denge (16'şar bot maçı): Kızıl 8, Rüzgâr 11 (sonra ağırlığı 0,88'den 0,9'a çekildi, yeniden ölçülmedi), Kale 8, Şimşek 7 galibiyet. Ölçüm: `tests/profil.gd --loko=`.

## v0.5.1 (22.12.2026)
- Tablette akıcılık: bütün sahne tek çizimde toplanıyor. Başlangıç anlatımı basınç uyarısıyla çakışmaz, menüdeki tren seçili lokomotifi gösterir. Yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.

## v0.6.0 (23.12.2026)
- Tipi uğultusu ve kazan ateşi hazır ses kaydı; geri tuşu "Nasıl oynanır" sayfasından menüye döner. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.

## v0.7.0 (23.12.2026)
- Kısa ara sahneler: karlı hatta giriş, yol üstünde bir dönüm noktası ve yolculuğun iki sonu. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.

## Görünüm mimarisi (v0.8.0)
- Gök, yıldız, ay, dağ, çam, kar zemini, ray ve yağan kar iki kalıcı ağdır (`scripts/oyun/manzara.gd`); kayma, yağış ve renk `manzara.gdshader` içinde hesaplanır. Eskiden her karede GDScript'te kuruluyordu (tablette 15 ms).
- Trenin gövdesi tek ağ (`tren_ag.gd`), yalnız vagon dizilişi, dolu pencere ya da hasar değişince yenilenir; tekerlekler `tren.gdshader` içinde döner. Ateş, far, taret namlusu ve can çubukları `sahne._tren` içinde her karede çizilir.
- Gösterge dört bölüm (`sol`, `rota`, `alt`, `yazi`); her biri yalnız kendi içeriği değişince çizilir (`arayuz._hud_yenile`). Yeni bir değer gösterilecekse imzaya da eklenmeli.
- Tablet (Galaxy Tab A7), oyun içi: 25'ten 54 kare/sn'ye, tam çözünürlükte.

## v0.8.0 (23.12.2026)
- Yeni görünüm: ay ışığı alan karlı dağlar, karlı çamlar, ayrıntılı vagon ve lokomotifler, yumuşak buhar ve far ışığı. Telefon ve tablette iki kat akıcı.

## v0.9.0 (23.12.2026): gerçek sesler

- `ses/` 25 yeni OGG (~330 KB), kaynak `ses/KAYNAK.txt`. Tren üç döngü (`TREN_VURUS`: saniyede 1,74 / 3,49 / 5,18 buhar vuruşu); `dongu()` hıza göre ikisi arasında geçer. Yavaş döngü aynı kaydın vuruşlarından dizildi. Kodla kalanlar: zafer, yenilgi, menü tıkı.
- `cal()` dizi verilen sesten her seferinde birini seçer. Sesli kayıtla düzeylere bakıldı; kulakla dinlenmedi.

## v0.10.0 (23.12.2026): market

- Menüde ve sonuç ekranında **Market** (`scripts/oyun/market.gd`, ortak bileşen; ürünler `S.MARKET`, seviye eşikleri `S.MARKET_ESIK`). Kayıt: `kayit["market"]` = para, al, sec, gor; eski kayıtlar aynen açılır.
- **Para:** depodaki hurda. Sefer bitince kalan hurdanın onda biri + istasyon başına 4 + ulaştırılan yolcu başına 1 (`depo_kazanci`). İstasyon dükkânı ve lokomotif açılımı değişmedi.
- **Seviye:** toplam yol / 100 m + öldürülen / 5 + varış x 40. Eski oyuncunun ilerlemesi seviyeye sayılır.
- Tek seferlikler sefer başında çantadan çıkar, kalıcılar her seferde işler. İki kişide ikisine de işler (aynı takım). Otomatik turlar (`Oto`) kayda dokunmaz.
- **Web kaydı:** `use_custom_user_dir` açıkken tarayıcı kaydı saklamıyordu; `config/use_custom_user_dir.web=false` ile düzeldi.
- Bot, 5 tohum: sıradan profil ürünsüz 2/5, bütün ürünlerle 5/5 varış; varan sefer 67-107 hurda getirir. Ekranlar: `-- --oto=market [--dil=en]`.

## v0.11.0 (23.12.2026): market kademeleri
- Ürün alanları `kd` ("n", "a", "e"; yoksa Standart) ve `kosul`. Efsane koşulları `S.EFSANE` (kayıt adı, gereken değer), denetim `ana._basari(id)`. Yeni açılan efsane sefer sonunda "Markette yeni" satırına da yazılır.
- Boya `dunya.boya`, duman `dunya.duman`: yalnız görünüş. Eski ürün kimlikleri, fiyatlar ve kilitler değişmedi; eski varışlar sayılır.
- Bot varışlarında (tohum 5 ve 7) 12-18 yolcu kalıyor; 15 yolcu hedefi buna göre seçildi.

## v0.11.1 (23.12.2026): kazanç düzeltmesi ve Android
- Karakter testinin iki bulgusu düzeltildi: duraklatmadan "Ana menü" kazancı siliyordu (`_kazanci_yaz` artık iki yolda da çağrılır); hiç tuşa basmadan 1 hurda geliyordu (`depo_kazanci` ilk istasyondan önce başlangıçtaki 10 hurdayı saymaz).
- Android: `ortak.gd` geri tuşu (`ana_menude` doğruysa çıkar, yoksa Esc), arkaya atılınca duraklatma (`ara_ver`), paylaşma menüsü, "Görüntü" ayarı ve gizlilik metni. Uygulamada iki kişi (klavye ister) ve Çıkış düğmesi yok.
- Paket: `D:\Claude Code\android\godot-yap.py buz-hatti` (`--dene` hızlı deneme APK'sı). Paket adı `io.github.furkiozknn.buzhatti`, izin yok. Telefona inen yaklaşık 28 MB; oyun 2,7 MB, gerisi Godot motoru. Kullanılmayan dosya bulunmadı.
- Galaxy Tab A7'de tam çözünürlükte 60 kare/sn; dokunmatik tuşlar, geri tuşu ve ara sahne denendi.
- Telefon düzeltmeleri (altı oyunda ortak): geri ve ses tuşları klavye sayılmaz (`klavye()`; yoksa ekran düğmeleri kalkıyordu), kaynaklar penceresini açan dokunuş onu kapatmaz.

## v0.11.2 (23.12.2026): karakter testinin bulguları
- Dolu kazan: `Dunya.kazan_dolu()` bir kürek daha sığmıyorsa kürek bekler, kömür düşmez. Kürek düğmesini basılı tutan 25 saniyede bütün kömürü bitiriyordu; şimdi tam basınçta yaklaşık 9 saniyede 1 kömür yanar.
- Kömür hesabı: `gereken_komur()` sıradaki yolu orta basınçla (`YOL_BASINC`) ve treni ağırlığıyla hesaplar; iki vagonla Ayaz-Çamlık 21, tipide 27.
- Az kömürle kalkış, kömür alacak hurda varken istasyon başına bir kez sorulur (`_komur_soruldu`); ikinci basış çıkar.
- İlk sefer: `ana.gd` `_depoya()` oynanmış ilk seferi `S.ILK_SEFER` (6) hurdaya tamamlar, bir kez (`market.depo["ilk"]`). Oynanmış: istasyona varmış ya da kürek atıp zombi öldürmüş.
- Ortak `market.gd`: alınmış üründe sıradaki kademe seviyeye takılıysa kart sönmez, düğme "Alındı" yazar.
- İngilizcede istasyondaki hat satırlarının sonu kesiliyordu (satıra 406 piksel sığar); üç açıklama kısaltıldı.

## v0.11.3 (24.12.2026): telefon düzeni
- `arayuz.parmak`: dokunarak oynanınca doğru olur (`ortak.dokunma`; istasyonda ekran tuşları kalktığı için `dokun.aktif` yetmez). Basılı düğme varken değişmez, `parmak_sec()` açık menüyü yeni boyla yeniden kurar.
- İstasyon parmakla: iki sütun, 68 birim (34 dp) satır, altında "Hat seç"; numara ve "Q [x]" yok, seçili hat çerçeveli. Panel sağ üstteki kutunun yerine de geldiği için mermi panelde yazar, kutu gizlenir. Klavye düzeni aynı.
- Menü: `_menu_boyu()` sığan en büyük düğmeyi seçer (46-78 birim); dar ekranda panel sağ alttaki dil ve ses düğmelerinin üstünde biter (`_menu_alti()`).
- Nasıl oynanır 860 birim genişlikte (`_alt_olcu()`); 560'ta 750 birim yükseklikle ekrandan taşıyordu.
- Test: `_t_parmak` (78/0).

## v0.11.4 (24.12.2026): istasyonda yanlış kalkış
- Hata (tablet turunda görüldü, 0.11.3'te arttı): telefonda "Yola çık" düğmesi Kürek ve Ateş tuşlarının yerine geliyor; istasyona varırken basmayı sürdüren oyuncu alışveriş yapmadan yola çıkıyordu.
- Düzeltme: `_dukkan_kapak` parmakla oynarken panelin ilk saniyesinde dokunuşu yutar, panel o sırada belirir. Klavye ve fareyle beklenmez.
- Test: `_t_parmak` "istasyon kapagi"; gerçek dokunuşla ilk 0,8 sn'de 5 dokunuş denendi, tren istasyonda kaldı.

## v0.11.5 (25.12.2026): açılış ipuçları ve telefon yazıları
- Açılıştaki 47 kelimelik üç satır 14 saniye birlikte duruyordu. Artık tek satır: `arayuz.ipucu_ver([[metin, bitiren olay], ...])`. Oyuncu işi yapınca (`_olay` → `ipucu_oldu`) ya da 9 saniye dolunca sıradaki gelir; önceden yapılan işin ipucu hiç çıkmaz. Toplam yolu 2,5 km'yi geçen oyuncu (`S.IPUCU_YOL`) ipucu görmez; iki kişide tuşlar her seferde yazar.
- İlk yan zombi seferin 9. saniyesinde doğar (`S.ILK_YAN`); eskiden kalkışla birlikte geliyor, ipuçları okunurken çatıya çıkıyordu.
- Parmakla: makinistin başındaki ipucu 16'dan 23, tünel uyarısı 20'den 28, sürü satırı 19'dan 25 birime çıktı (telefonda 1 birim yaklaşık yarım dp).
- Market: `market.buyuk` geniş telefonda (`arayuz.genis_telefon()`, 18:9 ve üstü) panoyu genişletir, açıklama 22, kademe adı 18 birim olur. Ortak dosyaya eklendi, varsayılanı kapalı; öbür Godot oyunlarında henüz yok.
- İstasyonda hat başlığı "ödülü varınca verilir" der (iki düzende de).
- Menü açıkken olay yazısı ve ipuçları çizilmez; sonuç panelinin arkasından sızıyorlardı.
- Tünel ve "basınç düşük" uyarıları ipucu kutusuna göre piksel ile konumlanır; uzun trende ölçek küçülünce kutuya biniyorlardı.
- İngilizcede tek kişilik satırlar düzeldi ("1 zombie", "1 passenger").
- İstasyon panelinin arkasından makinistin ipucu sızmıyor (parmakla hiç çizilmez, klavyede kürek ipucu çıkmaz). Kaybedilen seferde varılmayan durak gri kalır, kalan mesafe yazar.
- Hikâyeyi geçen dokunuş ya da tık sefere bir el ateş olarak geçiyor, ateş ipucu da "yapıldı" sayılıp hiç çıkmıyordu; basış bırakılana dek ateş sayılmaz (`ana._tik_bekle`).
- Test: `_t_ipucu`, `_t_ilk_yan`.
- Tablette (Galaxy Tab A7) denendi: 0.11.4'ün üstüne kuruldu, kayıt korundu; kürek, yürüme, ateş, duraklatma, arka plandan dönüş, market, ilk istasyonda alışveriş ve yola çıkış çalıştı, hata kaydı yok. İstasyon, durak ve hikâye dokunuşu düzeltmeleri bundan sonra yapıldı; web sürümünde bilgisayarda, 960x540 fareyle ve 844x390 dokunarak denendi, iki kişilik ipuçları da orada görüldü. Gerçek telefonda denenmedi.

## İstasyonda çatıda zombi varken dokunmatik (v0.11.6)
- Hata: parmakla istasyona çatıda zombiyle girilince ekran tuşları kalkıyor, panel de trenin önünü kapatıyordu; oyuncu vuramadan ölüyordu.
- Düzeltme: `arayuz.parmak_savas()`. Çatı temizlenene kadar tuşlar durur, panel sonra açılır. Klavye, fare ve kol aynı.
- Test: `_t_parmak` "catida zombi", "cati temiz". Tarayıcıda telefon boyunda (844x390) gerçek dokunuşla denendi: 0.11.5 aynı sahnede oyuncuyu öldürüyor, 0.11.6'da çatı temizlenip yola çıkılıyor. Tablette ve gerçek telefonda denenmedi.

## v0.11.6 (25.12.2026)
- Telefonda istasyona çatıda zombiyle girince ekran tuşları artık kaybolmaz: önce çatıyı temizlersin, istasyon paneli sonra açılır. Eskiden panel trenin önünü kapatıyor, ateş edemeden ölebiliyordun.
