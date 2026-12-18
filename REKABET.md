# Buz Hattı (çalışma adı: Gece Vagonu) — rekabet incelemesi (19.12.2026)

## Referans
- Esin: BESINCI-GRUP.md'deki iki Threads gönderisi (zombi kıyameti treni; tren, istasyon, dalga). Bu oturumda açılmadı, yalnız oradaki tanım kullanıldı. "Cozy yemek pişirme" yönü alınmadı.
- Ad kontrolü: "Buz Hattı" adıyla oyun bulunamadı (web araması, 19.12.2026).

## Rakipler (sayfası okunanlar)
| Oyun | Yer | Fiyat | Puan / yorum | Yerel çok oyunculu |
|---|---|---|---|---|
| Choo Choo Survivor | Steam + itch demo | 3,29 USD | %85 olumlu, 563 yorum | yok |
| On The Train | Steam, erken erişim | 8,55 USD | %71 olumlu, 119 yorum | çevrim içi var, aynı klavye yok |
| Zombi Efem | Steam | 1,39 USD | 2 yorum | yok |
| All Aboard! The Train Defense Express | itch demo | demo ücretsiz | 5,0 / 5, 7 oy | yok |
| Loop Loooop! (jam prototipi) | itch | ücretsiz | 2 yorum | yok |
| The Great Train Defence | itch | istediğin kadar öde | yok | yok |
| Zombie Train | itch | ücretsiz | yok | yok |

Choo Choo Survivor 2 sayfası açılmadı. Fiyatlar indirimsiz değerdir.

## Yorum analizi (ince veri)
- **Övülen:** yükseltme çeşitliliği, ucuzluk, tür karışımı ve trenin kendisi.
  - Alıntı: "I love all the available upgrades and stuff on this." (Choo Choo Survivor, itch)
- **Şikâyet:** yükseltmeler birikince zorluk kalkıyor; zorluk eğrisi dengesiz; tarayıcı sürümünde hata ve tepkisiz kontrol.
- **İstenen:** daha uzun demo, kolay hedefleme ayarı, daha çeşitli seçim.

## Tür döngüsü
Çoğu rakip: otomatik silah, yükseltme seçimi, meta ilerleme. Gerçek istasyon durağı yalnız On The Train'de var.

Yük-hız takası yalnız Loop Loooop!'ta net görüldü (ağır vagonlar güç ister). Aynı klavyede makinist + nişancı ikilisi hiçbir rakipte yok.

## Bizim farkımız (özgün kurallar)
1. **Basınç = hız:** kabinde kürek atan oyuncu ateş edemez. Tek kişide sürekli "kürek mi, savunma mı" kararı.
2. **Yük = yavaşlık:** her vagon ve yolcu treni ağırlaştırır. Daha çok yolcu daha çok puan getirir, ama sürü daha kolay yetişir.
3. **Vagon feda etme:** son vagonu elle ayırınca tren hafifler ve yolcular öne geçer. Vagon kırılırsa yolcular kaybolur.
4. **Hız = kalkan:** tren hızlanınca son vagona yapışan zombiler düşer.
5. Aynı klavyede 2 kişi: biri makinist, biri nişancı. Ücretsiz, kurulumsuz, Türkçe.

## Fark tablosu
| Tür | Madde |
|---|---|
| Ekle | yük-hız kuralı, vagon feda etme, 2 kişi aynı klavye, istasyon dükkânı, şafağa giden gökyüzü |
| Çıkarma (bilerek yok) | meta ilerleme ağacı, otomatik silah yağmuru, mağaza/ödeme |
| Düzelt (rakip şikâyetleri) | zorluk eğrisi profillerle ölçüldü; arayüz tek ekranda, bağlamsal tuş ipucu |
| Üstün olabileceğimiz | yerel 2 kişi + tek kişide gerçek karar (kürek ↔ ateş) |

## Görsel yön
**"Karlı gecede pas kırmızısı tren":** soğuk mavi-gri kar ve dağlar, sıcak fener ışığı tek vurgu, soluk zeytin zombiler. Sıcak ana ışık (fenerler, kabin ateşi, pencereler) + soğuk dolgu (ay). Son ayakta gökyüzü şafağa döner.

| Ad | Hex | Kullanım |
|---|---|---|
| GOK_UST / GOK_ALT | #0e1626 / #2a3654 | gece gökyüzü |
| KAR | #dde6ee | zemin, dağ karı |
| DAG | #263349 | dağlar |
| TREN | #a63d2a | pas kırmızısı tren |
| **FENER** | **#ffb347** | tek sıcak vurgu: ışık, başlık, mermi izi |
| ZOMBI | #7d8b5a | zombiler |
| OYUNCU 1 / 2 | #f0a830 / #6fc3e8 | oyuncular |

Hepsi `scripts/oyun/palet.gd` içinde. Diğer oyunlarla çakışmaz: neon gece, gün batımı mor, pastel turkuaz, kumsal, bej kâğıt, gri ızgara ve krem stadyum zaten kullanılıyor; karlı yan görünüş yok.
