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
const YOL_BASINC := 0.5         # "bu kömür yetmez" hesabı: sürüden kaçmaya yeten orta basınç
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
const ILK_YAN := 9.0          # seferin ilk yan zombisi: önce kürek ve ateş öğrenilsin
const IPUCU_YOL := 2500.0     # toplam yolu bundan az olana açılış ipuçları gösterilir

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

# market: seferlerden depoya gelen hurdayla alınır. "tek" olanlar bir sonraki seferde harcanır, ötekiler kalıcıdır.
const MARKET := [
	{"id": "sandik", "ad": "Mermi sandığı", "acik": "Yola 40 mermi fazla ile çıkarsın.", "fiyat": 6, "sev": 1, "sinir": 2, "tek": true},
	{"id": "kazan", "ad": "Sıcak kazan", "acik": "Yola tam basınçla çıkarsın.", "fiyat": 6, "sev": 1, "sinir": 1, "tek": true},
	{"id": "erken", "ad": "Erken bilet", "acik": "İlk vagona 3 yolcu fazla biner.", "fiyat": 10, "sev": 2, "sinir": 1, "tek": true},
	{"id": "sargi", "ad": "Sargı çantası", "acik": "Yere düşen bir kez 40 canla kendiliğinden kalkar.", "fiyat": 14, "sev": 2, "sinir": 2, "tek": true},
	{"id": "kiralik", "ad": "Kiralık taret", "acik": "Bir seferlik: trenin arkasına taretli vagon takılır.", "fiyat": 30, "sev": 3, "sinir": 1, "tek": true},
	{"id": "kemer", "ad": "Mermi kemeri", "acik": "Kalıcı: her kademe sefer başında 30 mermi ekler.", "fiyat": [35, 60, 95], "sev": [2, 4, 6], "sinir": 3},
	{"id": "sarjor", "ad": "Uzun şarjör", "acik": "Kalıcı: her kademe şarjöre 2 mermi ekler.", "fiyat": [45, 85], "sev": [3, 5], "sinir": 2},
	{"id": "yelek", "ad": "Kalın yelek", "acik": "Kalıcı: her kademe canını 20 artırır.", "fiyat": [50, 90], "sev": [3, 6], "sinir": 2},
	{"id": "boya_gece", "ad": "Gece mavisi boya", "acik": "Görünüş: lokomotif gece mavisi olur.", "fiyat": 40, "sev": 2, "sinir": 1, "ozel": true, "kd": "n", "grup": "boya"},
	{"id": "sac", "ad": "Sac kaplama", "acik": "Kalıcı: her kademe lokomotifin canını 40 artırır.", "fiyat": [50, 95], "sev": [2, 5], "sinir": 2, "ozel": true, "kd": "n"},
	{"id": "kurek", "ad": "Geniş kürek", "acik": "Kalıcı: her kürek dörtte bir daha çok basınç verir.", "fiyat": 55, "sev": 2, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "mahmuz", "ad": "Kar mahmuzu", "acik": "Kalıcı: öndeki çelik bıçak, yandan atlayan zombilerin yarısını savurur.", "fiyat": 75, "sev": 3, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "boya_cam", "ad": "Çam yeşili boya", "acik": "Görünüş: lokomotif çam yeşili olur.", "fiyat": 40, "sev": 4, "sinir": 1, "ozel": true, "kd": "n", "grup": "boya"},
	{"id": "far", "ad": "Sis farı", "acik": "Kalıcı: tipi hattında menzilin kısalmaz.", "fiyat": 60, "sev": 4, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "yag", "ad": "Yağlı taret", "acik": "Kalıcı: taretler üçte bir daha sık ateş eder.", "fiyat": 90, "sev": 5, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "boya_kar", "ad": "Kar beyazı boya", "acik": "Görünüş: lokomotif kar beyazı olur.", "fiyat": 60, "sev": 6, "sinir": 1, "ozel": true, "kd": "a", "grup": "boya"},
	{"id": "diken", "ad": "Dikenli tampon", "acik": "Kalıcı: son vagona yapışan zombiler yara alır.", "fiyat": 120, "sev": 6, "sinir": 1, "ozel": true, "kd": "a"},
	{"id": "duduk", "ad": "Kurt düdüğü", "acik": "Kalıcı: düdük sürüyü ürkütür, her sürü dörtte bir eksik gelir.", "fiyat": 150, "sev": 7, "sinir": 1, "ozel": true, "kd": "a"},
	{"id": "boya_kutup", "ad": "Kutup ışığı boyası", "acik": "Görünüş: lokomotif mor olur, kuşağı kutup ışığı gibi yanar.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "grup": "boya", "kd": "e", "kosul": "Bir kez Son Durak'a var"},
	{"id": "duman_kutup", "ad": "Kutup dumanı", "acik": "Görünüş: bacadan yeşil ve mor duman çıkar.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "grup": "duman", "kd": "e", "kosul": "Son Durak'a 15 yolcuyla var"},
]
const EFSANE := {"boya_kutup": ["zafer", 1], "duman_kutup": ["en_iyi_yolcu", 15]}   # efsane ürün -> [kayıt, gereken]
const MARKET_ESIK := [40, 120, 260, 460, 740, 1100, 1600]   # 2-8. seviye için gereken puan
const PUAN_YOL := 100.0        # her 100 metre 1 puan
const PUAN_ZOMBI := 5          # her 5 zombi 1 puan
const PUAN_ZAFER := 40
const ILK_HURDA := 10
const DEPO_ORAN := 0.1         # kalan hurdanın depoya giden payı
const DEPO_ISTASYON := 4
const ILK_SEFER := 6           # oynanmış ilk sefer depoyu en az buna tamamlar: marketin en ucuz ürünü
const SARGI_CAN := 40.0
const DIKEN_HASAR := 0.5       # saniyede
