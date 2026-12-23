extends RefCounted
## Buz Hattı renkleri tek yerde. Yön: "karlı gecede pas kırmızısı tren" — soğuk mavi-gri kar ve dağlar,
## sıcak fener ışığı tek vurgu; zombiler soluk zeytin. Sıcak ana ışık (fenerler) + soğuk dolgu (ay).

const GOK_UST := Color("#0e1626")
const GOK_ALT := Color("#2a3654")
const SAFAK_UST := Color("#3b3358")
const SAFAK_ALT := Color("#e59a6b")
const AY := Color("#e8eef6")
const KAR := Color("#dde6ee")
const KAR_GOLGE := Color("#9fb0c4")
const DAG := Color("#263349")
const DAG_KAR := Color("#8fa0b8")
const CAM := Color("#16232c")
const CAM_ACIK := Color("#1f3340")
const RAY := Color("#4a5260")
const TRAVERS := Color("#3a3030")

const TREN := Color("#a63d2a")       # pas kırmızısı
## Lokomotif boyaları (S.LOKO sırasıyla): [gövde, kuşak]
const LOKO := {"kizil": [Color("#a63d2a"), Color("#a63d2a")], "ruzgar": [Color("#2f7f8c"), Color("#9fd8d6")],
	"kale": [Color("#5b6470"), Color("#c9a24a")], "simsek": [Color("#c8932b"), Color("#f0cf6a")]}
## Marketten alınan boyalar: [gövde, kuşak]
const BOYA := {"boya_gece": [Color("#2b3f78"), Color("#8fa8e8")], "boya_cam": [Color("#2f6b45"), Color("#b8d48a")], "boya_kar": [Color("#c9d3de"), Color("#c0563f")],
	"boya_kutup": [Color("#5a3aa6"), Color("#6dffcf")]}
const KUTUP := [Color("#5dffc4"), Color("#b06bff")]   # efsane duman
const TREN_KOYU := Color("#5a2219")
const TREN_SIYAH := Color("#22191a")
const METAL := Color("#5c6670")
const METAL_ACIK := Color("#8a96a3")
const PENCERE := Color("#ffcf7a")

const FENER := Color("#ffb347")      # tek sıcak vurgu
const BUHAR := Color("#c9d4e0")

const ZOMBI := Color("#7d8b5a")
const ZOMBI_KOYU := Color("#3c4430")
const ZOMBI_GIYSI := Color("#4a4652")
const ZOMBI_GOZ := Color("#e6f07a")

const OYUNCU := [Color("#f0a830"), Color("#6fc3e8")]
const OYUNCU_KOYU := [Color("#8a5a14"), Color("#2c6684")]

const PANEL := Color(0.07, 0.1, 0.16, 0.9)
const YAZI := Color("#eef2f6")
const SOLUK := Color("#a9b6c8")
const IYI := Color("#8fd18a")
const KOTU := Color("#ff6b5a")
