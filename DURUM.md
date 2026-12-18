# Buz Hattı (gece-vagonu) — durum (19.12.2026)

Godot 4.7.2, 2B yan görünüş, Compatibility. Karlı gecede tren savunması. Görsel ve ses kodla üretilir.

- **Tamamlanma (tahmin):** %75. Oynanabilir prototip; elle (insan) oynanmadı, botlarla ve otomatik turla doğrulandı.
- **Sürüm önerisi:** 0.1.0. README notu (README ana oturumda): "Treni besle, vagonları savun; tek kişi ya da aynı klavyede iki kişi."
- **Son yedek:** `_yedek\gece-vagonu_20261219-021139_afis-duzeltme.zip`. Kalan: insan testi.
- **Yayın görselleri:** `yayin-gorsel\` (ekran-1..4, afis, kapak, ikon; `-- --oto=yayin` ile üretilir).

## Çalıştırma

```powershell
godot --path "D:\Claude Code\oyunlar\gece-vagonu"
```

- Testler: `godot --headless --path . --script res://tests/test_cekirdek.gd` (21/21)
- Profiller: `--script res://tests/profil.gd` (tek kişi), `-- --iki` (iki kişi)
- Otomatik tur: `-- --oto=ekran | perf | yayin`

## Oyun

- Tren durmadan gider. Hızı basınca bağlı; kabinde kürek atınca basınç artar ve kömür harcanır. Kürek atan oyuncu ateş edemez.
- Sürü arkadan koşar. Tren yavaşsa zombiler son vagona yapışıp vurur, sonra çatıya tırmanır. Tren hızlanınca yapışanlar düşer.
- Her vagon ve yolcu treni ağırlaştırır. Son vagon elle ayrılırsa tren hafifler ve yolcular öne geçer; vagon kırılırsa yolcuları kaybolur.
- Mermi bitince tekme atılır: çatıdaki zombi trenden düşer.
- 5 istasyon. İstasyonda tamir, mermi, kömür, ilk yardım ve 3 tür vagon satılır, yeni yolcular biner.
- Son ayakta gökyüzü şafağa döner.
- Aynı klavyede iki kişi (biri makinist, biri nişancı). En iyi sonuç ve ayarlar kaydedilir.

## Ölçümler

- 1280×720: 5 vagon ve 41 zombiyle 60 FPS, %95 kare 16,7 ms, 40 MB. Çam katmanı `draw_primitive`'e geçince 48 FPS'ten 60 FPS'e çıktı.
- 960×540 okunur.
- Profiller (tohum 5, botlar):
  - Tek kişi: 8 profilden 5'i kazandı (14–17 dk). Acemi 5 dk'da, hikaye ve sıradan 10–12 dk'da kaybetti.
  - İki kişi: 8 profilden 6'sı kazandı (10–12 dk).
  - En uzun sakin aralık: tek kişide 32 sn, iki kişide 38 sn.

## Denenmeyen / bilinen eksik

- İnsan eliyle oynanmadı (fare nişanı, gerçek tuşlar ve iki kişilik klavye çakışması denenmedi). Ses kulakla dinlenmedi.
- Web dışa aktarımı yapılmadı (export_presets ana oturumda).
- Oyun kolu desteği yok. İçerik az: tek zombi seti, tek hat, 3 vagon türü.
- Zayıf cihazda ölçülmedi.
