# Buz Hattı

*English:* free browser game, [play it here](https://furkiozknn.github.io/buz-hatti/). The menu has a Türkçe/English button.

Karlı gecede tren savunması: treni besle, vagonları savun, yolcuları Son Durak'a taşı.
Tek kişi ya da aynı klavyede iki kişi (biri makinist, biri nişancı).

A side-view train defence game for the browser: the train never stops and a horde runs after it.
Shovel coal to keep the pressure up, shoot what climbs onto the roof, cut the last wagon loose when
it drags you down, and reach the last station with as many passengers as you can. Solo or two players
on one keyboard. Made with Godot 4.7; playable in English and Turkish.

**Oyna / Play:** https://furkiozknn.github.io/buz-hatti/ · [itch.io](https://furkiozknn.itch.io/buz-hatti)

![Buz Hattı](yayin-gorsel/afis.png)

## Nasıl oynanır

- Tren durmadan gider; hızı basınca bağlıdır. Kabinde (lokomotifin arkası) kürek atınca basınç artar, kömür azalır. Kürek atan ateş edemez.
- Sürü arkadan koşar. Tren yavaşsa zombiler son vagona yapışıp vurur, sonra çatıya tırmanır. Tren hızlanınca yapışanlar düşer.
- Her vagon ve yolcu treni ağırlaştırır. Son vagonu elle ayırırsan tren hafifler ve yolcular öne geçer; vagon kırılırsa yolcuları kaybolur.
- **Tüneller:** alçak tavan çatıdaki zombileri süpürür. Eğil ya da kabinde kürek at; ayakta kalırsan sana da çarpar.
- **Hat seçimi:** istasyondan çıkarken iki hattan birini seçersin (Ova, Dağ, Tipi, Köy). Zor hattın varış ödülü olur.
- Mermi bitince tekme atarsın: çatıdaki zombi trenden düşer.
- Beş istasyon var. İstasyonda hurdayla tamir, mermi, kömür, ilk yardım ve üç tür vagon (yolcu, taretli, zırhlı) alınır; yeni yolcular biner.
- **Market:** sefer bitince kalan hurdanın bir bölümü depoya gider. Menüdeki markette standart ve özel ürünler alınır; çoğu seviye ister ve her birinin alım sınırı vardır. Dört kademe var: Standart, Nadir, Altın ve yalnız başarıyla açılan Efsane.
- Amaç: Son Durak'a en çok yolcuyla varmak. Son ayakta gökyüzü şafağa döner.

## Kontroller

| Eylem | 1. oyuncu | 2. oyuncu |
|---|---|---|
| Yürü | A / D | Sol / Sağ ok |
| Nişan ve ateş | Fare + sol tık (ya da J: otomatik nişanla ateş) | Enter ya da Sağ Ctrl (otomatik nişan) |
| Etkileşim (basılı tut): kürek, tamir, vagon ayırma | E | Sağ Shift ya da Num 0 |
| Doldur | R | Nokta |
| Eğil (basılı tut) | S | Aşağı ok |
| İstasyonda hat değiştir | Q | |
| İstasyonda satın al / yola çık | 1–7 / Boşluk | |
| Duraklat | Esc | |

Oyun kolu: sol çubuk yürü, sağ çubuk nişan (bırakınca otomatik), RT/X ateş, A etkileşim, B/LB eğil, Y doldur. İki kişide tek kol 2. oyuncunundur.

## Yerelde çalıştırma

Godot 4.7 ile:

```
godot --path .
```

Testler: `godot --headless --path . --script res://tests/test_cekirdek.gd`

## Yapı

- `scripts/sim/`: oyun kuralları (görüntüden bağımsız, testlenebilir)
- `scripts/oyun/`: sahne çizimi, arayüz, girdi, ses, renk paleti
- `tests/`: çekirdek testleri ve oyuncu profili benzetimi
- `DURUM.md`: durum

Görseller kodla üretilir; sesler ve müzik hazır kayıttır (kaynaklar aşağıda).

## Bilinen eksikler

Prototip. İçerik az: tek zombi seti, üç vagon türü. Gerçek oyun koluyla denenmedi.
İlk açılışta yaklaşık 40 MB indirilir. Gerçek oyuncuyla, sesle denenmedi. Telefonda ekran tuşları var; yalnız telefon benzetiminde denendi.

## Sürüm

- `v0.1.0`: ilk oynanabilir prototip ve tarayıcı (web) sürümü.
- `v0.1.1`: iki oyuncunun ipuçları artık üst üste binmiyor; "YERDE" yazısı küçük pencerede panele sığıyor.
- `v0.2.0`: tüneller ve eğilme, istasyonda hat seçimi (4 hat), oyun kolu, müzik.
- `v0.3.0`: telefon ve tablette ekran tuşları (yön çubuğu, düğmeler, duraklatma).
- `v0.4.0`: İngilizce arayüz (menüdeki düğme), genel ses seviyesi ve oyun sonunda skor paylaşma.
- `v0.4.1`: itch.io tam ekran düğmesi sağ alttaki ses ve paylaş düğmelerini örtmüyor.
- `v0.4.2`: telefonda düğmeler trenin altında tek sırada; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- `v0.5.0`: oynadıkça açılan üç yeni lokomotif: Rüzgâr (toplam 6 km yol), Kale (150 zombi) ve Şimşek (ilk varış); her birinin iyi ve zayıf yanı var.
- `v0.5.1`: tablette akıcılık: bütün sahne tek çizimde toplanıyor. Başlangıç anlatımı basınç uyarısıyla çakışmaz, menüdeki tren seçili lokomotifi gösterir. Yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.
- `v0.6.0`: tipi uğultusu ve kazan ateşi hazır ses kaydı; geri tuşu "Nasıl oynanır" sayfasından menüye döner. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.
- `v0.7.0`: kısa ara sahneler: karlı hatta giriş, yol üstünde bir dönüm noktası ve yolculuğun iki sonu. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.
- `v0.8.0`: yeni görünüm: ay ışığı alan karlı dağlar, karlı çamlar, ayrıntılı vagon ve lokomotifler, yumuşak buhar ve far ışığı. Telefon ve tablette iki kat akıcı.
- `v0.9.0`: gerçek ses kayıtları: hıza göre değişen buharlı lokomotif, tren düdüğü, istasyon çanı, kömür küreği, tüfek ve taret, kopan vagon ve zombi hırıltısı.
- `v0.10.0`: market açıldı: 18 ürün, seviye kilidi ve alım sınırı var, depodaki hurdayla alınır. Kar mahmuzu, sis farı, dikenli tampon, kurt düdüğü ve üç lokomotif boyası bu oyuna özel. Tarayıcıda ilerleme artık kalıcı.
- `v0.11.0`: marketteki ürünler dört kademeye ayrıldı: Standart, Nadir, Altın ve Efsane. İki yeni Efsane ürün hurdayla alınmaz, başarıyla açılır: Son Durak'a ilk varışta kutup ışığı boyası, 15 yolcuyla varışta yeşil ve mor baca dumanı. Aldıkların ve hurdan durur.
- `v0.11.1`: seferi yarıda bırakıp ana menüye dönünce de hurda, yol ve zombi sayısı yazılır; duraklatma ekranı ne kadar hurda gideceğini söyler. Hiç oynamadan bekleyen sefer artık hurda vermez. Android uygulaması hazırlandı.
- `v0.11.2`: kazan doluyken kürek kömürü boşa yakmaz. İstasyon, sıradaki yolun yaklaşık kaç kömür istediğini yazar; kömür yetmeyecekse kalkıştan önce bir kez uyarır. Oynanmış ilk sefer, marketin en ucuz ürününe yetecek kadar hurda getirir.
- `v0.11.3`: telefonda istasyon iki sütun oldu, satırlar iki kat büyüdü; numara ve Q gibi klavye işaretleri kalktı. Menü düğmeleri büyüdü. Nasıl oynanır sayfası artık ekrana sığar.
- `v0.11.4`: telefonda istasyona varınca panel ilk saniye dokunuş almaz; Kürek ya da Ateş'e basmayı sürdürürken yanlışlıkla yola çıkılmaz.
- `v0.11.5`: açılış ipuçları üç uzun satır yerine tek tek gelir ve işi yapınca kapanır; ilk yan zombi 9 saniye sonra çıkar. Telefonda ipuçları, uyarılar ve market yazıları büyüdü. İstasyon, hat ödülünün varınca verildiğini yazar. Hikâyeyi geçen dokunuş mermi harcamaz; istasyon ve sonuç ekranındaki küçük görüntü kusurları düzeldi.
- `v0.11.6`: telefonda istasyona çatıda zombiyle girince ekran tuşları artık kaybolmaz: önce çatıyı temizlersin, istasyon paneli sonra açılır. Eskiden panel trenin önünü kapatıyor, ateş edemeden ölebiliyordun.

## Lisans

Kod MIT. Bkz. [LICENSE](LICENSE).

Müzik: "Sketchbook 2024-03-30_01", Abstraction (Tallbeard Studios), [FREE Music Loop Bundle](https://tallbeard.itch.io/music-loop-bundle), CC0. Ayrıntı: `muzik/KAYNAK.txt`.

Tipi ve ateş sesi: Polar_34, [Ambient Sound Effects](https://polar-34.itch.io/ambient-sfx), CC0. Ayrıntı: `ses/KAYNAK.txt`.

Öteki sesler (ayrıntı `ses/KAYNAK.txt`): lokomotif, düdük, çan, kürek ve buhar Work With Sounds (Konrad Gutkowski, Torsten Nilsson, Technical Museum of Slovenia), Wikimedia Commons, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); yaralanma Dillon Becker, [Super Dialogue Audio Pack](https://dillonbecker.itch.io/sdap), CC BY 4.0; zombiler PhlegmLee, [Horror Sound Pack](https://phlegmlee.itch.io/horror-sound-pack), CC0; atış rubberduck, [25 CC0 bang](https://opengameart.org/content/25-cc0-bang-firework-sfx), CC0; vuruş ve doldurma Ci, [400 Sounds Pack](https://ci.itch.io/400-sounds-pack), CC0; metal Anthousai, newagesoup, Freesound, CC0. Kayıtlar kesildi ve seviyeleri eşitlendi.
