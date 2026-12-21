# Buz Hattı

Karlı gecede tren savunması: treni besle, vagonları savun, yolcuları Son Durak'a taşı.
Tek kişi ya da aynı klavyede iki kişi (biri makinist, biri nişancı).

A side-view train defence game for the browser: the train never stops and a horde runs after it.
Shovel coal to keep the pressure up, shoot what climbs onto the roof, cut the last wagon loose when
it drags you down, and reach the last station with as many passengers as you can. Solo or two players
on one keyboard. Made with Godot 4.7; the game text is in Turkish.

**Oyna / Play:** https://furkiozknn.github.io/buz-hatti/ · [itch.io](https://furkiozknn.itch.io/buz-hatti)

![Buz Hattı](yayin-gorsel/afis.png)

## Nasıl oynanır

- Tren durmadan gider; hızı basınca bağlıdır. Kabinde (lokomotifin arkası) kürek atınca basınç artar, kömür azalır. Kürek atan ateş edemez.
- Sürü arkadan koşar. Tren yavaşsa zombiler son vagona yapışıp vurur, sonra çatıya tırmanır. Tren hızlanınca yapışanlar düşer.
- Her vagon ve yolcu treni ağırlaştırır. Son vagonu elle ayırırsan tren hafifler ve yolcular öne geçer; vagon kırılırsa yolcuları kaybolur.
- Mermi bitince tekme atarsın: çatıdaki zombi trenden düşer.
- Beş istasyon var. İstasyonda hurdayla tamir, mermi, kömür, ilk yardım ve üç tür vagon (yolcu, taretli, zırhlı) alınır; yeni yolcular biner.
- Amaç: Son Durak'a en çok yolcuyla varmak. Son ayakta gökyüzü şafağa döner.

## Kontroller

| Eylem | 1. oyuncu | 2. oyuncu |
|---|---|---|
| Yürü | A / D | Sol / Sağ ok |
| Nişan ve ateş | Fare + sol tık (ya da J: otomatik nişanla ateş) | Enter ya da Sağ Ctrl (otomatik nişan) |
| Etkileşim (basılı tut): kürek, tamir, vagon ayırma | E | Sağ Shift ya da Num 0 |
| Doldur | R | Nokta |
| İstasyonda satın al / yola çık | 1–7 / Boşluk | |
| Duraklat | Esc | |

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
- `DURUM.md`: durum, `DEGERLENDIRME.md`: oyuncu profilleriyle değerlendirme, `REKABET.md`: rakip incelemesi

Görseller ve sesler kodla üretilir; hazır görsel ya da ses dosyası yoktur.

## Bilinen eksikler

Prototip. İçerik az: tek zombi seti, tek hat, üç vagon türü. Oyun kolu desteği yok.
İlk açılışta yaklaşık 40 MB indirilir. Gerçek oyuncuyla, sesle ve telefonda denenmedi.

## Sürüm

- `v0.1.0`: ilk oynanabilir prototip ve tarayıcı (web) sürümü.
- `v0.1.1`: iki oyuncunun ipuçları artık üst üste binmiyor; "YERDE" yazısı küçük pencerede panele sığıyor.

## Lisans

MIT. Bkz. [LICENSE](LICENSE).
