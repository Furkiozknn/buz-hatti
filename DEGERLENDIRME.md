# Buz Hattı — değerlendirme (19.12.2026)

Puanlar yargıdır. Süre, kazanma, FPS ve bellek ölçümdür. Profiller insan değil ayarlı botlardır (`scripts/bot.gd`, `tests/profil.gd`, tohum 5).

## Rakiplere göre (REKABET.md)

| Ölçüt | Durum |
|---|---|
| Mekanik | İleride: kürek↔ateş, yük-hız, vagon feda etme; rakiplerde otomatik silah ağırlıklı |
| Grafik | Denk: sade 2B, ışıklı gece; Choo Choo Survivor'dan sade |
| Arayüz | Denk: basınç saati, sürü uyarısı, bağlamsal tuş ipucu |
| İlerleme | Geride: meta ilerleme yok, yalnız rekor |
| Zorluk | Ölçüldü: tek kişide 8 profilden 5'i, iki kişide 6'sı kazanıyor |
| Tutma | Geride: tek hat, tek koşu türü |
| İçerik | Geride: 3 zombi, 3 vagon, 5 istasyon |
| Ücretsizlik | İleride: kilit, mağaza ve reklam yok |
| Yerel çok oyunculu | İleride: aynı klavyede 2 kişi (rakiplerde yok) |
| Performans | 60 FPS (1280×720, 41 zombi), 40 MB |

## Profiller (tek kişi → iki kişi)

| Profil | Tek kişi | İki kişi | Gözlem |
|---|---|---|---|
| Sıradan | yenilgi 11:41, 5,0 km | zafer 11:07, 25 yolcu | tek kişide çatı zombileri yoruyor |
| Acemi | yenilgi 5:11 | yenilgi 5:17 | basıncı düşük tutuyor, vagonlar kırılıyor |
| Hırslı | zafer 14:20, 18 yolcu | zafer 11:08 | — |
| Hikâye | yenilgi 10:17 | yenilgi 7:22 | yolcu vagonu alıp ağırlaşıyor |
| Keşifçi | zafer 17:31, 2 yolcu (9 vagon koptu) | zafer 12:06 | ağır vagonlar, sık feda |
| Çok harcayan | zafer 15:22, 18 yolcu | zafer 11:43 | — |
| Ücretsiz | zafer 14:44, 12 yolcu | zafer 10:14 | yalnız mermi/kömür alarak da kazanılıyor |
| Yayıncı | zafer 16:03, 16 yolcu | zafer 11:43 | — |

## Düzeltilen sorunlar (ölçümle bulunan)

1. Botlar mermiyi geride kalacak zombilere harcayıp çatıda çaresiz kalıyordu. Çözüm: öldürmeden mermi, mermisiz tekme, istasyonda +60 mermi.
2. Kömür ilk istasyondan önce bitiyordu ve arkada 50 zombi birikiyordu. Çözüm: basınç kaybı 0,02 → 0,015, arkada en çok 28 zombi.
3. İstasyonda oyuncu düşünce oyun takılıyordu. Çözüm: istasyonda da yenilgi kontrolü.
4. Koşu 20 dakikayı aşıyordu. Çözüm: rota 9 km → 6,8 km.
5. İki kişide oyun fazla kolaydı (57 sn sakin aralık). Çözüm: doğma hızı ×1,3.
6. Çam katmanı FPS'i 48'e düşürüyordu. Çözüm: `draw_primitive`.

## Genel puan (yargı): 6/10
- Güçlü yan: özgün karar döngüsü (kürek ↔ ateş, vagon feda) ve aynı klavyede 2 kişi.
- Zayıf yan: içerik az, insan testi yapılmadı.
