extends RefCounted
## Oyun dengesi tek yerde. Birim: metre, saniye. Tren çerçevesi: lokomotif önü x=0, vagonlar eksi x yönünde.

const DT := 1.0 / 60.0
const CATI := 3.3              # vagon çatısı yüksekliği
const LOKO_BOY := 8.0
const VAGON_BOY := 7.0
const ARALIK := 0.6
const KABIN := Vector2(-8.0, -4.5)   # kürek alanı (lokomotif arkası)
const YOLCU_HIZ := 1.0         # oyuncu yürüme çarpanı
const OYUNCU_HIZ := 4.2
const OYUNCU_CAN := 100.0
const CAN_YENILE := 4.0       # saniyede, 3 sn vurulmayınca
const MAX_VAGON := 6
const LOKO_CAN := 220.0

# istasyonlar (toplam yol, m). Sonuncusu hedef.
const ISTASYONLAR := [1100.0, 2350.0, 3700.0, 5200.0, 6800.0]
const ISTASYON_ADLARI := ["Ayaz", "Çamlık", "Kurt Geçidi", "Buzul", "Son Durak"]

# tren
const BASINC_KAYIP := 0.015    # saniyede
const KUREK_SURE := 0.7
const KUREK_BASINC := 0.11
const KOMUR_MAX := 40
const ARKA_SINIR := 28        # arkada koşan en çok zombi
const HIZ_TABAN := 3.0
const HIZ_BASINC := 15.0
const IVME_ART := 1.2
const IVME_AZ := 2.2

# silah
const SARJOR := 10
const ATES_ARA := 0.28
const DOLUM_SURE := 1.4
const MENZIL := 30.0
const HASAR := 1.0
const TARET_ARA := 0.9
const TARET_MENZIL := 14.0

# zombi türleri
const ZOMBI := {
	"yuruyen": {"can": 2.0, "hiz": 6.5, "vagon_dps": 2.5, "vurus": 6.0, "hurda": 1, "cati_hiz": 1.6},
	"kosucu": {"can": 1.0, "hiz": 10.0, "vagon_dps": 2.0, "vurus": 5.0, "hurda": 1, "cati_hiz": 2.4},
	"iri": {"can": 8.0, "hiz": 5.6, "vagon_dps": 8.0, "vurus": 14.0, "hurda": 5, "cati_hiz": 1.2},
}

# vagonlar: can, koltuk, ek kütle
const VAGON := {
	"yolcu": {"can": 140.0, "koltuk": 6, "kutle": 0.16, "ad": "Yolcu vagonu"},
	"taret": {"can": 120.0, "koltuk": 2, "kutle": 0.2, "ad": "Taretli vagon"},
	"zirh": {"can": 240.0, "koltuk": 2, "kutle": 0.26, "ad": "Zırhlı vagon"},
}
const YOLCU_KUTLE := 0.012

# dükkân (hurda)
const DUKKAN := {
	"tamir": {"fiyat": 12, "ad": "Tamir: tüm tren tam can"},
	"mermi": {"fiyat": 4, "ad": "Mermi +60"},
	"komur": {"fiyat": 5, "ad": "Kömür +12"},
	"ilk_yardim": {"fiyat": 6, "ad": "İlk yardım: herkes +60 can"},
	"vagon_yolcu": {"fiyat": 18, "ad": "Yolcu vagonu (6 koltuk)"},
	"vagon_taret": {"fiyat": 22, "ad": "Taretli vagon (kendi ateş eder)"},
	"vagon_zirh": {"fiyat": 20, "ad": "Zırhlı vagon (çok sağlam)"},
}

# tüneller: alçak tavan çatıda ayakta duranı vurur, çatıdaki zombileri süpürür
const TUNEL_TAVAN := 1.15      # çatıdan yükseklik
const TUNEL_HASAR := 18.0
const TUNEL_UYARI := 5.0       # saniye önceden haber
const EGIK_HIZ := 0.45

# lokomotifler: koşular arasında açılır. Her birinin bir artısı, bir eksisi var; ilerleme oyunu kolaylaştırmaz.
# sart: [kayıt alanı, hedef]
const LOKO_SIRA := ["kizil", "ruzgar", "kale", "simsek"]
const LOKO := {
	"kizil": {"ad": "Kızıl", "bilgi": "dengeli, güvenilir", "can": 220.0, "kutle": 1.0, "ikinci": "yolcu", "mermi": 150, "sart": []},
	"ruzgar": {"ad": "Rüzgâr", "bilgi": "hafif ve hızlı, ama gövdesi ince", "can": 130.0, "kutle": 0.9, "ikinci": "yolcu", "mermi": 150, "sart": ["top_yol", 6000.0]},
	"kale": {"ad": "Kale", "bilgi": "çelik gövde ve zırhlı vagon, ama ağır", "can": 380.0, "kutle": 1.06, "ikinci": "zirh", "mermi": 150, "sart": ["top_oldurulen", 150.0]},
	"simsek": {"ad": "Şimşek", "bilgi": "taretli vagonla başlar, mermisi az", "can": 200.0, "kutle": 1.0, "ikinci": "taret", "mermi": 70, "sart": ["zafer", 1.0]},
}

# istasyonda seçilen hatlar: tünel sayısı, sürü ve yan zombi çarpanı, basınç kaybı, menzil, varış ödülü
const HAT := {
	"ova": {"ad": "Ova hattı", "tunel": 1, "suru": 1.0, "yan": 1.0, "kayip": 1.0, "menzil": 1.0, "hurda": 0, "komur": 0, "yolcu": 0,
		"bilgi": "1 tünel, sakin yol"},
	"dag": {"ad": "Dağ hattı", "tunel": 4, "suru": 1.12, "yan": 1.0, "kayip": 1.0, "menzil": 1.0, "hurda": 14, "komur": 0, "yolcu": 0,
		"bilgi": "4 tünel, kalabalık sürü, +14 hurda"},
	"tipi": {"ad": "Tipi hattı", "tunel": 0, "suru": 0.8, "yan": 0.7, "kayip": 1.3, "menzil": 0.7, "hurda": 0, "komur": 14, "yolcu": 0,
		"bilgi": "basınç kaçar, menzil kısa, +14 kömür"},
	"koy": {"ad": "Köy hattı", "tunel": 2, "suru": 1.0, "yan": 1.7, "kayip": 1.0, "menzil": 1.0, "hurda": 0, "komur": 0, "yolcu": 4,
		"bilgi": "2 tünel, yandan zombi, +4 yolcu"},
}
