extends RefCounted
## Belirlenimci simülasyon: aynı tohum + aynı komutlar = aynı sonuç. Çizim ve girdi yok.
## Komut (oyuncu başına Dictionary): hareket (-1..1), nisan (Vector2 yön), ates, etkilesim, dolum (bool), egil (bool), satin (String), hat (int).

const S = preload("res://scripts/sim/sabit.gd")

var rng := RandomNumberGenerator.new()
var zaman := 0.0
var durum := "yol"           # yol | istasyon | zafer | yenilgi
var yol := 0.0               # gidilen toplam mesafe
var hiz := 6.0
var basinc := 0.5
var komur := 36
var mermi := 150
var hurda := S.ILK_HURDA
var loko := "kizil"           # S.LOKO
var loko_can := S.LOKO_CAN
var loko_can_max := S.LOKO_CAN
var ayak := 0                # sıradaki istasyon indeksi
var vagonlar: Array = []     # {tur, can, can_max, yolcu}
var oyuncular: Array = []    # {x, can, nisan, sarjor, ates_t, dolum_t, is_t, durum, kurek}
var zombiler: Array = []     # {id, tur, x, y, durum, can, t, v, hedef}
var olaylar: Array = []
var istatistik := {"oldurulen": 0, "geride_kalan": 0, "kopan_vagon": 0, "kaybedilen_yolcu": 0, "kurek": 0, "ates": 0, "tunel": 0}
var bekleyen_yolcu := 0
var teslim := 0
var hat := "ova"             # şu anki hat (S.HAT)
var hat_secenek: Array = []  # istasyonda sunulan iki hat
var hat_secili := 0
var tuneller: Array = []     # {bas, son, haber, supuren, bitti}: yol üstünde metre
var esya := {}               # marketten getirilenler: kimlik -> kademe ya da adet
var boya := ""               # lokomotif boyası (yalnız görünüş)
var duman := ""              # baca dumanı (yalnız görünüş)
var can_max := S.OYUNCU_CAN
var sarjor_max := S.SARJOR
var sargi_n := 0
var _sonraki_id := 1
var _arka_t := 0.0
var _yan_t := S.ILK_YAN
var _dalga_t := 30.0
var _taret_t: Array = []

func _init(tohum: int = 1, oyuncu_sayisi: int = 1, lokomotif: String = "kizil", getirilen := {}) -> void:
	esya = getirilen
	rng.seed = tohum
	loko = lokomotif if S.LOKO.has(lokomotif) else "kizil"
	loko_can_max = float(S.LOKO[loko]["can"]) + 40.0 * guc("sac")
	can_max = S.OYUNCU_CAN + 20.0 * guc("yelek")
	sarjor_max = S.SARJOR + 2 * guc("sarjor")
	sargi_n = guc("sargi")
	loko_can = loko_can_max
	mermi = int(S.LOKO[loko]["mermi"]) + 40 * guc("sandik") + 30 * guc("kemer")
	if guc("kazan") > 0:
		basinc = 1.0
	vagonlar = [_yeni_vagon("yolcu", 6 if guc("erken") > 0 else 3), _yeni_vagon(S.LOKO[loko]["ikinci"], 0)]
	if guc("kiralik") > 0:
		vagonlar.append(_yeni_vagon("taret", 0))
	for i in oyuncu_sayisi:
		oyuncular.append({"x": -6.0 - i * 9.0, "can": can_max, "nisan": Vector2(-1, -0.15), "sarjor": sarjor_max,
			"ates_t": 0.0, "dolum_t": 0.0, "is_t": 0.0, "durum": "ayakta", "kurek": false, "yon": -1.0, "egik": false, "tunel_t": 0.0})
	_tunel_kur()

## Marketten alınan ürünün kademesi (0: yok).
func guc(ad: String) -> int:
	return int(esya.get(ad, 0))

## Sefer bitince depoya giden hurda: kalanın onda biri, istasyon başına 4, ulaştırılan yolcu başına 1.
## İlk istasyondan önce yalnız kazanılan hurda sayılır: bekleyerek (taret kendi vursa da) kazanç gelmez.
func depo_kazanci() -> int:
	return int((hurda if ayak > 0 else maxi(hurda - S.ILK_HURDA, 0)) * S.DEPO_ORAN) + S.DEPO_ISTASYON * (ayak + (1 if durum == "zafer" else 0)) + teslim

## Sefer gerçekten oynandı mı: istasyona varıldı ya da kürek atılıp zombi öldürüldü.
func oynandi() -> bool:
	return ayak > 0 or durum in ["istasyon", "zafer"] or (int(istatistik["kurek"]) > 0 and int(istatistik["oldurulen"]) > 0)

func kurek_basinci() -> float:
	return S.KUREK_BASINC * (1.25 if guc("kurek") > 0 else 1.0)

## Kazana bir kürek daha sığmıyor.
func kazan_dolu() -> bool:
	return basinc + kurek_basinci() > 1.0

## İstasyonda: seçili hattan sıradaki durağa orta basınçla varmak için gereken yaklaşık kömür.
func gereken_komur() -> int:
	var mesafe: float = S.ISTASYONLAR[mini(ayak + 1, S.ISTASYONLAR.size() - 1)] - S.ISTASYONLAR[ayak]
	var kayip: float = S.BASINC_KAYIP * (float(S.HAT[hat_secenek[hat_secili]]["kayip"]) if not hat_secenek.is_empty() else 1.0)
	var h: float = (S.HIZ_TABAN + S.HIZ_BASINC * S.YOL_BASINC) / pow(kutle(), 0.75)
	return ceili(mesafe / h * kayip / kurek_basinci())

func _yeni_vagon(tur: String, yolcu: int) -> Dictionary:
	var c: float = S.VAGON[tur]["can"]
	return {"tur": tur, "can": c, "can_max": c, "yolcu": yolcu}

# --- geometri ---
static func vagon_bas(i: int) -> float:
	return -S.LOKO_BOY - S.ARALIK - i * (S.VAGON_BOY + S.ARALIK)

func arka() -> float:
	if vagonlar.is_empty():
		return -S.LOKO_BOY
	return vagon_bas(vagonlar.size() - 1) - S.VAGON_BOY

## x'in üstünde olduğu vagon: -1 lokomotif, -2 boşluk/dışarı.
func vagon_at(x: float) -> int:
	if x <= 0.0 and x >= -S.LOKO_BOY:
		return -1
	for i in vagonlar.size():
		var b := vagon_bas(i)
		if x <= b and x >= b - S.VAGON_BOY:
			return i
	return -2

## Son vagonu ayırma noktası (sondan bir önceki ile son vagon arası).
func ayirma_x() -> float:
	if vagonlar.is_empty():
		return 1e9
	return vagon_bas(vagonlar.size() - 1) + S.ARALIK * 0.5

func kutle() -> float:
	var k: float = float(S.LOKO[loko]["kutle"]) + komur * 0.002
	for v in vagonlar:
		k += float(S.VAGON[v["tur"]]["kutle"]) + int(v["yolcu"]) * S.YOLCU_KUTLE
	return k

func koltuk() -> int:
	var n := 0
	for v in vagonlar:
		n += int(S.VAGON[v["tur"]]["koltuk"])
	return n

func yolcu_sayisi() -> int:
	var n := 0
	for v in vagonlar:
		n += int(v["yolcu"])
	return n

func hedef_hiz() -> float:
	var iri := 0
	for z in zombiler:
		if z["durum"] == "carp" and z["tur"] == "iri":
			iri += 1
	var h: float = (S.HIZ_TABAN + S.HIZ_BASINC * basinc) / pow(kutle(), 0.75)
	return h * maxf(0.4, 1.0 - 0.08 * iri)

func istasyona_kalan() -> float:
	if ayak >= S.ISTASYONLAR.size():
		return 0.0
	return float(S.ISTASYONLAR[ayak]) - yol

func zorluk() -> float:
	var onceki: float = 0.0 if ayak == 0 else float(S.ISTASYONLAR[ayak - 1])
	var sonraki: float = float(S.ISTASYONLAR[mini(ayak, S.ISTASYONLAR.size() - 1)])
	return float(ayak) + clampf((yol - onceki) / maxf(1.0, sonraki - onceki), 0.0, 1.0)

func _olay(d: Dictionary) -> void:
	olaylar.append(d)

# --- hat ve tünel ---
func hat_deger(ad: String) -> float:
	return float(S.HAT[hat][ad])

func menzil_carpan() -> float:
	return maxf(hat_deger("menzil"), 1.0) if guc("far") > 0 else hat_deger("menzil")

## Sıradaki bacağa hattın tünellerini dizer (istasyonlara 160 m'den yakın olmaz).
func _tunel_kur() -> void:
	tuneller.clear()
	var a: float = (0.0 if ayak == 0 else float(S.ISTASYONLAR[ayak - 1])) + 200.0
	var b: float = float(S.ISTASYONLAR[ayak]) - 160.0
	var n := int(S.HAT[hat]["tunel"])
	for i in n:
		var pay := (b - a) / n
		var bas := a + pay * (i + rng.randf_range(0.3, 0.6))
		tuneller.append({"bas": bas, "son": bas + rng.randf_range(34.0, 58.0), "haber": false, "supuren": 0, "bitti": false})

## Tren çerçevesinde x noktası tünelin içinde mi?
func tunelde(x: float) -> bool:
	for t in tuneller:
		if yol + x >= float(t["bas"]) and yol + x <= float(t["son"]):
			return true
	return false

## x noktasına gelen sıradaki tünel ağzına kalan mesafe (içindeyse 0, yoksa çok büyük).
func tunele_kalan(x: float) -> float:
	var en := 1e9
	for t in tuneller:
		if yol + x <= float(t["son"]):
			en = minf(en, maxf(0.0, float(t["bas"]) - yol - x))
	return en

func _tunel_adim(dt: float) -> void:
	for t in tuneller:
		if t["bitti"]:
			continue
		if not t["haber"] and float(t["bas"]) - yol < maxf(30.0, hiz * S.TUNEL_UYARI):
			t["haber"] = true
			_olay({"tur": "tunel"})
		if yol + arka() > float(t["son"]):
			t["bitti"] = true
			_olay({"tur": "tunel_cikis", "n": t["supuren"]})
			continue
		for z in zombiler:
			if z.get("olu", false) or z["durum"] != "cati" or z.get("tunel_t", -1.0) == t["bas"]:
				continue
			var w := yol + float(z["x"])
			if w >= float(t["bas"]) and w <= float(t["son"]):
				z["tunel_t"] = t["bas"]
				_hasar_ver(z, 5.0)
				if z.get("olu", false):
					t["supuren"] = int(t["supuren"]) + 1
					istatistik["tunel"] += 1
	for i in oyuncular.size():
		var o: Dictionary = oyuncular[i]
		o["tunel_t"] = maxf(0.0, float(o["tunel_t"]) - dt)
		if o["durum"] != "ayakta" or o["egik"] or o["kurek"] or float(o["tunel_t"]) > 0.0 or not tunelde(float(o["x"])):
			continue
		o["tunel_t"] = 1.6
		o["can"] = maxf(0.0, float(o["can"]) - S.TUNEL_HASAR)
		o["sakin_t"] = 0.0
		_olay({"tur": "tunel_carpti", "o": i})
		if float(o["can"]) <= 0.0:
			_yere_dus(o, i)

## Canı biten oyuncu: sargı varsa kalkar, yoksa yerde kalır.
func _yere_dus(o: Dictionary, i: int) -> void:
	o["dolum_t"] = 0.0
	if sargi_n > 0:
		sargi_n -= 1
		o["can"] = S.SARGI_CAN
		_olay({"tur": "sargi", "o": i})
		return
	o["can"] = 0.0
	o["durum"] = "yerde"
	_olay({"tur": "dustu_oyuncu", "o": i})

# --- ana adım ---
func adim(dt: float, komutlar: Array) -> void:
	olaylar.clear()
	if durum == "zafer" or durum == "yenilgi":
		return
	zaman += dt
	for i in oyuncular.size():
		var k: Dictionary = komutlar[i] if i < komutlar.size() else {}
		_oyuncu(i, k, dt)
	if durum == "istasyon":
		for k in komutlar:
			var s: String = (k as Dictionary).get("satin", "")
			if s != "":
				satin_al(s)
			if (k as Dictionary).has("hat") and not hat_secenek.is_empty():
				hat_secili = int(k["hat"]) % hat_secenek.size()
			if (k as Dictionary).get("kalkis", false):
				yola_cik()
		_cati_zombileri(dt)
		_taretler(dt)
		_temizle()
		_bitis_kontrol()
		return
	_tren(dt)
	_dogur(dt)
	_zombi_adim(dt)
	_tunel_adim(dt)
	_taretler(dt)
	_temizle()
	_bitis_kontrol()

func _tren(dt: float) -> void:
	basinc = maxf(0.0, basinc - S.BASINC_KAYIP * hat_deger("kayip") * dt)
	var h := hedef_hiz()
	hiz = move_toward(hiz, h, (S.IVME_ART if h > hiz else S.IVME_AZ) * dt)
	var kalan := istasyona_kalan()
	# istasyona yaklaşırken yavaşla
	if kalan < 60.0:
		hiz = minf(hiz, maxf(2.0, kalan * 0.25))
	yol += hiz * dt
	if istasyona_kalan() <= 0.0:
		_istasyona_var()

func _istasyona_var() -> void:
	hiz = 0.0
	var son := ayak >= S.ISTASYONLAR.size() - 1
	# istasyon kapıları: yerdeki zombiler kalır geride
	var kalan: Array = []
	for z in zombiler:
		if z["durum"] == "cati" or z["durum"] == "tirman":
			if z["durum"] == "tirman":
				z["durum"] = "cati"
				z["y"] = S.CATI
			kalan.append(z)
	zombiler = kalan
	hurda += int(S.HAT[hat]["hurda"])
	komur = mini(S.KOMUR_MAX, komur + int(S.HAT[hat]["komur"]))
	if son:
		teslim = yolcu_sayisi()
		durum = "zafer"
		_olay({"tur": "zafer"})
		return
	durum = "istasyon"
	bekleyen_yolcu = 3 + rng.randi_range(0, 3) + ayak + int(S.HAT[hat]["yolcu"])
	var adlar := S.HAT.keys()
	var ilk := rng.randi_range(0, adlar.size() - 1)
	hat_secenek = [adlar[ilk], adlar[(ilk + rng.randi_range(1, adlar.size() - 1)) % adlar.size()]]
	hat_secili = 0
	tuneller.clear()
	_yolcu_bindir()
	for o in oyuncular:
		if o["durum"] == "yerde":
			o["durum"] = "ayakta"
			o["can"] = 40.0
	_olay({"tur": "istasyon", "ad": S.ISTASYON_ADLARI[ayak]})

func _yolcu_bindir() -> void:
	var binen := 0
	for v in vagonlar:
		var bos: int = int(S.VAGON[v["tur"]]["koltuk"]) - int(v["yolcu"])
		var n := mini(bos, bekleyen_yolcu)
		v["yolcu"] = int(v["yolcu"]) + n
		bekleyen_yolcu -= n
		binen += n
	if binen > 0:
		_olay({"tur": "yolcu", "n": binen})

func cati_temiz() -> bool:
	for z in zombiler:
		if z["durum"] == "cati":
			return false
	return true

func yola_cik() -> bool:
	if durum != "istasyon" or not cati_temiz():
		return false
	ayak += 1
	durum = "yol"
	basinc = maxf(basinc, 0.4)
	hiz = 2.0
	bekleyen_yolcu = 0
	_dalga_t = 25.0
	if not hat_secenek.is_empty():
		hat = hat_secenek[hat_secili]
	_tunel_kur()
	_olay({"tur": "kalkis"})
	return true

func satin_al(ne: String) -> bool:
	if durum != "istasyon" or not S.DUKKAN.has(ne):
		return false
	var f: int = S.DUKKAN[ne]["fiyat"]
	if hurda < f:
		return false
	match ne:
		"tamir":
			loko_can = loko_can_max
			for v in vagonlar:
				v["can"] = v["can_max"]
		"mermi":
			mermi += 60
		"komur":
			if komur >= S.KOMUR_MAX:
				return false
			komur = mini(S.KOMUR_MAX, komur + 12)
		"ilk_yardim":
			for o in oyuncular:
				o["durum"] = "ayakta"
				o["can"] = minf(can_max, float(o["can"]) + 60.0)
		_:
			if vagonlar.size() >= S.MAX_VAGON:
				return false
			vagonlar.append(_yeni_vagon(ne.substr(6), 0))
			_yolcu_bindir()
	hurda -= f
	_olay({"tur": "satin", "ne": ne})
	return true

# --- oyuncular ---
func _oyuncu(i: int, k: Dictionary, dt: float) -> void:
	var o: Dictionary = oyuncular[i]
	o["ates_t"] = maxf(0.0, float(o["ates_t"]) - dt)
	o["kurek"] = false
	if o["durum"] == "yerde":
		o["egik"] = false
		return
	o["sakin_t"] = float(o.get("sakin_t", 0.0)) + dt
	if float(o["sakin_t"]) > 3.0:
		o["can"] = minf(can_max, float(o["can"]) + S.CAN_YENILE * dt)
	var hareket: float = clampf(float(k.get("hareket", 0.0)), -1.0, 1.0)
	o["egik"] = bool(k.get("egil", false))
	var x: float = o["x"] + hareket * S.OYUNCU_HIZ * (S.EGIK_HIZ if o["egik"] else 1.0) * dt
	o["x"] = clampf(x, arka() + 0.4, -0.6)
	if absf(hareket) > 0.1:
		o["yon"] = signf(hareket)
	var n: Vector2 = k.get("nisan", o["nisan"])
	if n.length() > 0.01:
		o["nisan"] = n.normalized()
	# dolum
	if float(o["dolum_t"]) > 0.0:
		o["dolum_t"] = float(o["dolum_t"]) - dt
		if float(o["dolum_t"]) <= 0.0:
			var al := mini(sarjor_max - int(o["sarjor"]), mermi)
			o["sarjor"] = int(o["sarjor"]) + al
			mermi -= al
	elif k.get("dolum", false) and int(o["sarjor"]) < sarjor_max and mermi > 0:
		o["dolum_t"] = S.DOLUM_SURE
		_olay({"tur": "dolum", "o": i})
	# etkileşim: kürek, ayırma, canlandırma, tamir
	var et: bool = k.get("etkilesim", false)
	var is_turu := etkilesim_turu(i) if et else ""
	if is_turu == "":
		o["is_t"] = 0.0
	else:
		o["is_t"] = float(o["is_t"]) + dt
		match is_turu:
			"kurek":
				o["kurek"] = true
				if kazan_dolu():
					o["is_t"] = 0.0        # sığmayan kürek kömürü boşa yakardı: yer açılınca atılır
				elif float(o["is_t"]) >= S.KUREK_SURE:
					o["is_t"] = 0.0
					if komur > 0 and durum == "yol":
						komur -= 1
						basinc += kurek_basinci()
						istatistik["kurek"] += 1
						_olay({"tur": "kurek", "o": i})
			"ayir":
				if float(o["is_t"]) >= 1.0:
					o["is_t"] = 0.0
					vagon_ayir(false)
			"canlandir":
				if float(o["is_t"]) >= 2.0:
					o["is_t"] = 0.0
					for p in oyuncular:
						if p["durum"] == "yerde" and absf(float(p["x"]) - float(o["x"])) < 1.5:
							p["durum"] = "ayakta"
							p["can"] = 35.0
							_olay({"tur": "canlandi"})
			"tamir":
				if float(o["is_t"]) >= 0.5:
					o["is_t"] = 0.0
					var vi := vagon_at(float(o["x"]))
					if hurda > 0:
						hurda -= 1
						if vi == -1:
							loko_can = minf(loko_can_max, loko_can + 15.0)
						elif vi >= 0:
							vagonlar[vi]["can"] = minf(float(vagonlar[vi]["can_max"]), float(vagonlar[vi]["can"]) + 15.0)
						_olay({"tur": "tamir", "o": i})
	# ateş (kürek sallarken ateş edilemez: makinist savaşamaz)
	if k.get("ates", false) and not o["kurek"] and not o["egik"] and float(o["dolum_t"]) <= 0.0 and float(o["ates_t"]) <= 0.0:
		if int(o["sarjor"]) <= 0 and mermi <= 0:
			o["ates_t"] = 0.6
			_tekme(i)
		elif int(o["sarjor"]) <= 0:
			o["ates_t"] = 0.3
			_olay({"tur": "bos", "o": i})
			o["dolum_t"] = S.DOLUM_SURE
			_olay({"tur": "dolum", "o": i})
		else:
			o["sarjor"] = int(o["sarjor"]) - 1
			o["ates_t"] = S.ATES_ARA
			istatistik["ates"] += 1
			_ates(Vector2(float(o["x"]), S.CATI + 1.3), o["nisan"], S.MENZIL * menzil_carpan(), S.HASAR, i)

## Oyuncunun durduğu yere göre etkileşim türü.
func etkilesim_turu(i: int) -> String:
	var o: Dictionary = oyuncular[i]
	var x: float = o["x"]
	for p in oyuncular:
		if p != o and p["durum"] == "yerde" and absf(float(p["x"]) - x) < 1.5:
			return "canlandir"
	if x >= S.KABIN.x and x <= S.KABIN.y:
		return "kurek"
	if vagonlar.size() >= 2 and absf(x - ayirma_x()) < 1.2:
		return "ayir"
	var vi := vagon_at(x)
	if vi == -1 and loko_can < loko_can_max and hurda > 0:
		return "tamir"
	if vi >= 0 and float(vagonlar[vi]["can"]) < float(vagonlar[vi]["can_max"]) and hurda > 0:
		return "tamir"
	return ""

## Mermi bitince tekme: yakındaki çatı zombisini trenden aşağı iter (iri yalnız sarsılır).
func _tekme(i: int) -> void:
	var o: Dictionary = oyuncular[i]
	var en := -1
	var ed := 1.6
	for j in zombiler.size():
		var z: Dictionary = zombiler[j]
		if z["durum"] != "cati" and z["durum"] != "tirman":
			continue
		var dd := absf(float(z["x"]) - float(o["x"]))
		if dd < ed:
			ed = dd
			en = j
	_olay({"tur": "tekme", "o": i, "isabet": en >= 0})
	if en < 0:
		return
	var z: Dictionary = zombiler[en]
	if z["tur"] == "iri":
		_hasar_ver(z, 1.0)
		return
	z["durum"] = "kos"
	z["y"] = 0.0
	z["x"] = float(z["x"]) - 1.0
	z["t"] = 0.0
	_olay({"tur": "dustu", "x": z["x"]})

func _ates(bas: Vector2, yon: Vector2, menzil: float, hasar: float, kim: int) -> void:
	var en_iyi := -1
	var en_t := menzil
	for j in zombiler.size():
		var z: Dictionary = zombiler[j]
		var c := Vector2(float(z["x"]), float(z["y"]) + 0.9)
		var r := 0.75 if z["tur"] == "iri" else 0.55
		var t := (c - bas).dot(yon)
		if t < 0.0 or t > en_t:
			continue
		if (bas + yon * t).distance_to(c) <= r:
			en_t = t
			en_iyi = j
	var son := bas + yon * en_t
	_olay({"tur": "ates", "o": kim, "bas": bas, "son": son, "isabet": en_iyi >= 0})
	if en_iyi >= 0:
		_hasar_ver(zombiler[en_iyi], hasar)

func _hasar_ver(z: Dictionary, h: float) -> void:
	z["can"] = float(z["can"]) - h
	_olay({"tur": "isabet", "x": z["x"], "y": z["y"], "id": z["id"]})
	if float(z["can"]) <= 0.0 and not z.get("olu", false):
		z["olu"] = true
		hurda += int(S.ZOMBI[z["tur"]]["hurda"])
		mermi += 3 if z["tur"] == "iri" else 1
		istatistik["oldurulen"] += 1
		_olay({"tur": "oldu", "x": z["x"], "y": z["y"], "ztur": z["tur"], "zdurum": z["durum"]})

# --- zombiler ---
func _zombi_ekle(tur: String, x: float, durum_: String, v: float) -> void:
	zombiler.append({"id": _sonraki_id, "tur": tur, "x": x, "y": 0.0, "durum": durum_, "can": S.ZOMBI[tur]["can"],
		"t": 0.0, "v": v})
	_sonraki_id += 1

func _tur_sec(z: float) -> String:
	var r := rng.randf()
	if r < 0.03 + 0.025 * z:
		return "iri"
	if r < 0.22 + 0.06 * z:
		return "kosucu"
	return "yuruyen"

func _dogur(dt: float) -> void:
	var z := zorluk()
	var kalabalik := 1.0 + 0.3 * (oyuncular.size() - 1)
	_arka_t -= dt
	var kosan := 0
	for zz in zombiler:
		if zz["durum"] == "kos":
			kosan += 1
	if _arka_t <= 0.0 and kosan < S.ARKA_SINIR:
		_arka_t = 1.0 / ((0.45 + 0.2 * z) * kalabalik * hat_deger("suru")) * rng.randf_range(0.6, 1.4)
		var tur := _tur_sec(z)
		var v: float = float(S.ZOMBI[tur]["hiz"]) * rng.randf_range(0.92, 1.08)
		_zombi_ekle(tur, arka() - rng.randf_range(30.0, 45.0), "kos", v)
	_yan_t -= dt
	if _yan_t <= 0.0:
		_yan_t = 1.0 / ((0.14 + 0.06 * z) * kalabalik * hat_deger("yan")) * rng.randf_range(0.6, 1.4)
		var yx := 30.0 + rng.randf_range(0.0, 12.0)
		if not tunelde(yx + 4.0) and not tunelde(yx - 4.0):
			_zombi_ekle(_tur_sec(z * 0.6), yx, "yan", 0.0)
	_dalga_t -= dt
	if _dalga_t <= 0.0:
		_dalga_t = rng.randf_range(34.0, 44.0) / kalabalik
		var n := int((6 + int(z * 2.0)) * kalabalik * hat_deger("suru") * (0.75 if guc("duduk") > 0 else 1.0))
		for j in n:
			var tur := _tur_sec(z + 0.5)
			_zombi_ekle(tur, arka() - 32.0 - j * 1.6, "kos", float(S.ZOMBI[tur]["hiz"]) * rng.randf_range(1.0, 1.15))
		_olay({"tur": "suru", "n": n})

func _zombi_adim(dt: float) -> void:
	var a := arka()
	for z in zombiler:
		if z.get("olu", false):
			continue
		z["t"] = float(z["t"]) + dt
		var tur: String = z["tur"]
		match z["durum"]:
			"kos":
				z["x"] = float(z["x"]) + (float(z["v"]) - hiz) * dt
				if float(z["x"]) >= a:
					z["x"] = a
					z["durum"] = "carp"
					z["t"] = 0.0
				elif float(z["x"]) < a - 48.0:
					z["olu"] = true
					istatistik["geride_kalan"] += 1
			"carp":
				z["x"] = a
				if hiz > float(z["v"]) + 1.5:
					# tren hızlanınca düşer
					z["durum"] = "kos"
					z["x"] = a - 0.8
					_olay({"tur": "dustu", "x": a})
					continue
				if guc("diken") > 0:
					z["diken_t"] = float(z.get("diken_t", 0.0)) + dt
					if float(z["diken_t"]) >= 1.0:
						z["diken_t"] = 0.0
						_hasar_ver(z, S.DIKEN_HASAR)
						if z.get("olu", false):
							continue
				_vagon_hasar(vagonlar.size() - 1, float(S.ZOMBI[tur]["vagon_dps"]) * dt)
				var tirman_sure := 2.6 if tur != "iri" else 6.0
				if float(z["t"]) > tirman_sure and rng.randf() < dt * 0.9:
					z["durum"] = "tirman"
					z["t"] = 0.0
					z["x"] = a + 0.5
			"yan":
				z["x"] = float(z["x"]) - hiz * dt
				var x: float = z["x"]
				if x < a - 25.0:
					z["olu"] = true
				elif x < -0.5 and x > a:
					var sans := 0.55 * clampf(1.25 - hiz / 13.0, 0.12, 1.0) * (0.5 if guc("mahmuz") > 0 else 1.0)
					if rng.randf() < sans * dt:
						z["durum"] = "tirman"
						z["t"] = 0.0
			"tirman":
				z["y"] = minf(S.CATI, float(z["t"]) / 1.4 * S.CATI)
				if float(z["x"]) < a:
					z["x"] = a + 0.3
				if float(z["t"]) >= 1.4:
					z["durum"] = "cati"
					z["y"] = S.CATI
					_olay({"tur": "tirmandi", "x": z["x"]})
	_cati_zombileri(dt)

func _cati_zombileri(dt: float) -> void:
	for z in zombiler:
		if z.get("olu", false) or z["durum"] != "cati":
			continue
		var tur: String = z["tur"]
		var hedef := -1
		var en := 1e9
		for i in oyuncular.size():
			var o: Dictionary = oyuncular[i]
			if o["durum"] != "ayakta":
				continue
			var d := absf(float(o["x"]) - float(z["x"]))
			if d < en:
				en = d
				hedef = i
		if hedef < 0:
			continue
		var o: Dictionary = oyuncular[hedef]
		var dx: float = float(o["x"]) - float(z["x"])
		if absf(dx) > 0.8:
			z["x"] = float(z["x"]) + signf(dx) * float(S.ZOMBI[tur]["cati_hiz"]) * dt
			z["vur_t"] = 0.4
		else:
			z["vur_t"] = float(z.get("vur_t", 0.4)) - dt
			if float(z["vur_t"]) <= 0.0:
				z["vur_t"] = 1.0
				o["can"] = float(o["can"]) - float(S.ZOMBI[tur]["vurus"])
				o["sakin_t"] = 0.0
				_olay({"tur": "vuruldu", "o": hedef})
				if float(o["can"]) <= 0.0:
					_yere_dus(o, hedef)
		# kopan vagonun üstünde kaldıysa düşer
		if float(z["x"]) < arka():
			z["olu"] = true

func _vagon_hasar(i: int, h: float) -> void:
	if i < 0:
		loko_can -= h
		return
	var v: Dictionary = vagonlar[i]
	v["can"] = float(v["can"]) - h
	if float(v["can"]) <= 0.0:
		vagon_ayir(true)

## Son vagonu ayırır. Elle ayırmada yolcular öne geçer (yer varsa); kırılınca yolcular kaybolur.
func vagon_ayir(kirildi: bool) -> bool:
	if vagonlar.is_empty() or (not kirildi and vagonlar.size() < 2):
		return false
	var v: Dictionary = vagonlar.pop_back()
	var yolcu: int = v["yolcu"]
	if not kirildi:
		for w in vagonlar:
			var bos: int = int(S.VAGON[w["tur"]]["koltuk"]) - int(w["yolcu"])
			var n := mini(bos, yolcu)
			w["yolcu"] = int(w["yolcu"]) + n
			yolcu -= n
	istatistik["kaybedilen_yolcu"] += yolcu
	istatistik["kopan_vagon"] += 1
	var a := arka()
	for z in zombiler:
		if z["durum"] == "carp":
			z["durum"] = "kos"
			z["x"] = a - S.VAGON_BOY - 1.0
		elif (z["durum"] == "cati" or z["durum"] == "tirman") and float(z["x"]) < a:
			z["olu"] = true
	for o in oyuncular:
		if float(o["x"]) < a + 0.4:
			o["x"] = a + 0.4
	_olay({"tur": "kopma", "x": a, "kirildi": kirildi, "yolcu": yolcu, "vtur": v["tur"]})
	return true

func _taretler(dt: float) -> void:
	while _taret_t.size() < vagonlar.size():
		_taret_t.append(0.0)
	for i in vagonlar.size():
		if vagonlar[i]["tur"] != "taret":
			continue
		_taret_t[i] = float(_taret_t[i]) - dt
		if float(_taret_t[i]) > 0.0:
			continue
		var c := Vector2(vagon_bas(i) - S.VAGON_BOY * 0.5, S.CATI + 0.8)
		var en := -1
		var ed := S.TARET_MENZIL
		for j in zombiler.size():
			var z: Dictionary = zombiler[j]
			if z.get("olu", false) or z["durum"] == "yan":
				continue
			var d := c.distance_to(Vector2(float(z["x"]), float(z["y"]) + 0.9))
			if d < ed:
				ed = d
				en = j
		if en >= 0:
			_taret_t[i] = S.TARET_ARA * (0.75 if guc("yag") > 0 else 1.0)
			var z: Dictionary = zombiler[en]
			var yon := (Vector2(float(z["x"]), float(z["y"]) + 0.9) - c).normalized()
			_ates(c, yon, S.TARET_MENZIL + 1.0, S.HASAR, -1)

func _temizle() -> void:
	var kalan: Array = []
	for z in zombiler:
		if not z.get("olu", false):
			kalan.append(z)
	zombiler = kalan

func _bitis_kontrol() -> void:
	var ayakta := false
	for o in oyuncular:
		if o["durum"] == "ayakta":
			ayakta = true
	if loko_can <= 0.0 or not ayakta:
		istatistik["neden"] = "lokomotif" if loko_can <= 0.0 else "oyuncu"
		durum = "yenilgi"
		_olay({"tur": "yenilgi"})

## Otomatik nişan: çatıdaki en yakın, sonra arkaya yapışan, sonra koşan zombi. Yoksa geriye doğru.
func oto_nisan(i: int) -> Vector2:
	var o: Dictionary = oyuncular[i]
	var bas := Vector2(float(o["x"]), S.CATI + 1.3)
	var en_iyi := Vector2.ZERO
	var en_p := 1e9
	for z in zombiler:
		var c := Vector2(float(z["x"]), float(z["y"]) + 0.9)
		var d := bas.distance_to(c)
		if d > S.MENZIL * menzil_carpan() - 1.0:
			continue
		var p := d
		match z["durum"]:
			"cati":
				p -= 30.0
			"tirman":
				p -= 20.0
			"carp":
				p -= 10.0
			"yan":
				continue
		if p < en_p:
			en_p = p
			en_iyi = (c - bas).normalized()
	if en_iyi == Vector2.ZERO:
		return Vector2(-1.0, -0.12).normalized()
	return en_iyi
