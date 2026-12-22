extends RefCounted
## Oyuncu taklidi (profil testleri, vitrin, otomatik ekran turu). Komutu yalnız dünyayı okuyarak üretir.

const S = preload("res://scripts/sim/sabit.gd")

var i := 0
var profil := "siradan"
var rol := "tek"          # tek | makinist | nisanci
var p := {}
var rng := RandomNumberGenerator.new()
var _kurekte := false
var _tepki_t := 0.0
var _ates_basili := false
var _alis_t := 0.0
var _alinan := 0

const PROFIL := {
	# esik/ust: kürek atmaya başlama ve bırakma basıncı; isabet: nişan sapması (rad); tepki: ateşe başlama gecikmesi
	"vitrin": {"esik": 0.5, "ust": 0.85, "sapma": 0.03, "tepki": 0.1, "alis": ["mermi", "komur", "tamir"], "ayir": true, "tamir": true},
	"siradan": {"esik": 0.4, "ust": 0.75, "sapma": 0.07, "tepki": 0.35, "alis": ["komur", "mermi", "tamir", "vagon_yolcu"], "ayir": false, "tamir": true},
	"acemi": {"esik": 0.2, "ust": 0.5, "sapma": 0.16, "tepki": 0.8, "alis": ["mermi", "vagon_yolcu"], "ayir": false, "tamir": false},
	"hirsli": {"esik": 0.5, "ust": 0.9, "sapma": 0.04, "tepki": 0.2, "alis": ["komur", "vagon_taret", "tamir", "mermi", "vagon_yolcu"], "ayir": true, "tamir": true},
	"hikaye": {"esik": 0.35, "ust": 0.7, "sapma": 0.1, "tepki": 0.5, "alis": ["vagon_yolcu", "tamir", "mermi", "komur"], "ayir": false, "tamir": true},
	"kesifci": {"esik": 0.3, "ust": 0.65, "sapma": 0.08, "tepki": 0.4, "alis": ["vagon_zirh", "vagon_taret", "mermi", "komur"], "ayir": true, "tamir": false},
	"cok_harcayan": {"esik": 0.45, "ust": 0.85, "sapma": 0.06, "tepki": 0.3, "alis": ["vagon_taret", "vagon_zirh", "vagon_yolcu", "tamir", "mermi", "komur"], "ayir": false, "tamir": true},
	"ucretsiz": {"esik": 0.4, "ust": 0.75, "sapma": 0.08, "tepki": 0.4, "alis": ["mermi", "komur"], "ayir": true, "tamir": true},
	"yayinci": {"esik": 0.45, "ust": 0.8, "sapma": 0.05, "tepki": 0.25, "alis": ["vagon_taret", "komur", "mermi", "tamir"], "ayir": true, "tamir": true},
}

func _init(indeks: int = 0, ad: String = "siradan", rol_: String = "tek", tohum: int = 1) -> void:
	i = indeks
	profil = ad
	rol = rol_
	p = PROFIL.get(ad, PROFIL["siradan"])
	rng.seed = tohum * 31 + indeks

func komut(d) -> Dictionary:
	var k := {}
	var o: Dictionary = d.oyuncular[i]
	if o["durum"] != "ayakta":
		return k
	var x: float = o["x"]
	# istasyon: alışveriş, çatıyı temizle, kalk
	if d.durum == "istasyon":
		_alis_t -= S.DT
		if _alis_t <= 0.0:
			_alis_t = 0.4
			var liste: Array = p["alis"]
			for ne in liste:
				if d.hurda >= int(S.DUKKAN[ne]["fiyat"]) and _gerekli(d, ne):
					k["satin"] = ne
					break
			# atılgan alıcılar ödüllü hattı, ötekiler sakin olanı seçer
			if not d.hat_secenek.is_empty():
				var istenen: Array = ["dag", "koy"] if profil in ["hirsli", "cok_harcayan", "yayinci"] else ["ova", "tipi"]
				k["hat"] = 1 if d.hat_secenek[1] in istenen and not (d.hat_secenek[0] in istenen) else 0
			if not k.has("satin") and d.cati_temiz():
				k["kalkis"] = true
		_nisan_ates(d, k, x)
		k["hareket"] = signf(_konum_hedef(d) - x) if absf(_konum_hedef(d) - x) > 0.6 else 0.0
		return k
	var cati_yakin := false
	for z in d.zombiler:
		if z["durum"] == "cati" and absf(float(z["x"]) - x) < 5.0:
			cati_yakin = true
	# kürek kararı
	var makinist := rol == "makinist" or rol == "tek"
	if makinist and d.komur > 0:
		if _kurekte:
			if d.basinc >= float(p["ust"]) or (cati_yakin and rol == "tek"):
				_kurekte = false
		elif d.basinc < float(p["esik"]) and not cati_yakin:
			_kurekte = true
	else:
		_kurekte = false
	if rol == "makinist" and d.komur > 0 and d.basinc < 0.9 and not cati_yakin:
		_kurekte = true
	var hedef_x := _konum_hedef(d)
	if _kurekte:
		hedef_x = -6.2
	# tamir / ayırma
	var son: Dictionary = d.vagonlar[-1] if not d.vagonlar.is_empty() else {}
	var islem := ""
	if not son.is_empty() and p["tamir"] and d.hurda > 0 and d.basinc > 0.15 and float(son["can"]) / float(son["can_max"]) < 0.35:
		_kurekte = false
	if not _kurekte and not son.is_empty():
		var oran: float = float(son["can"]) / float(son["can_max"])
		if p["ayir"] and d.vagonlar.size() >= 2 and oran < 0.25 and int(son["yolcu"]) <= _bos_koltuk(d, d.vagonlar.size() - 1):
			islem = "ayir"
			hedef_x = d.ayirma_x()
		elif p["tamir"] and oran < 0.45 and d.hurda >= 2 and (not cati_yakin or oran < 0.3):
			islem = "tamir"
			hedef_x = d.arka() + 3.0
	var dx := hedef_x - x
	k["hareket"] = clampf(dx * 1.5, -1.0, 1.0) if absf(dx) > 0.3 else 0.0
	if _kurekte and absf(dx) < 1.0:
		k["etkilesim"] = true
	elif islem != "" and absf(dx) < 0.8:
		k["etkilesim"] = d.etkilesim_turu(i) == islem
	else:
		_nisan_ates(d, k, x)
	# tünel: ağız yaklaşınca eğil (tepkisi yavaş olan geç eğilir)
	if d.tunele_kalan(x) < d.hiz * (1.0 - float(p["tepki"])) + 0.3 and not (_kurekte and absf(dx) < 1.0):
		k["egil"] = true
	if int(o["sarjor"]) == 0 or (int(o["sarjor"]) < 4 and not _ates_basili):
		k["dolum"] = true
	return k

func _bos_koltuk(d, haric: int) -> int:
	var n := 0
	for j in d.vagonlar.size():
		if j != haric:
			n += int(S.VAGON[d.vagonlar[j]["tur"]]["koltuk"]) - int(d.vagonlar[j]["yolcu"])
	return n

func _gerekli(d, ne: String) -> bool:
	match ne:
		"komur":
			return d.komur < S.KOMUR_MAX - 8
		"mermi":
			return d.mermi < 180
		"tamir":
			var eksik: float = d.loko_can_max - d.loko_can
			for v in d.vagonlar:
				eksik += float(v["can_max"]) - float(v["can"])
			return eksik > 60.0
		"ilk_yardim":
			return float(d.oyuncular[i]["can"]) < 50.0
		_:
			if d.vagonlar.size() >= mini(S.MAX_VAGON, 2 + d.ayak):
				return false
			if ne == "vagon_yolcu":
				return d.bekleyen_yolcu > 0 or d.vagonlar.size() < 3
			return true

func _konum_hedef(d) -> float:
	# mermisi bittiyse tekme için en yakın çatı zombisine yürü
	var o: Dictionary = d.oyuncular[i]
	if d.mermi <= 0 and int(o["sarjor"]) <= 0:
		var en := 1e9
		var hx := 0.0
		for z in d.zombiler:
			if z["durum"] == "cati" or z["durum"] == "tirman":
				var dd := absf(float(z["x"]) - float(o["x"]))
				if dd < en:
					en = dd
					hx = float(z["x"])
		if en < 1e9:
			return hx
	# nişancı: arka tarafta, son vagonun biraz önünde
	var a: float = d.arka()
	if rol == "nisanci":
		return a + 2.5
	return a + 4.0

func _nisan_ates(d, k: Dictionary, x: float) -> void:
	var n: Vector2 = d.oto_nisan(i)
	# yalnız gerçek tehdide ateş: çatı, tırmanan, yapışan ya da yetişen koşucu
	var var_mi := false
	var a: float = d.arka()
	for z in d.zombiler:
		var dz: String = z["durum"]
		if dz == "cati" or dz == "tirman" or dz == "carp":
			var_mi = true
			break
		if dz == "kos" and float(z["x"]) > a - 14.0 and float(z["v"]) > d.hiz - 0.5:
			var_mi = true
			break
	if var_mi:
		_tepki_t += S.DT
	else:
		_tepki_t = 0.0
	k["nisan"] = n.rotated(rng.randf_range(-1.0, 1.0) * float(p["sapma"]))
	_ates_basili = var_mi and _tepki_t > float(p["tepki"])
	k["ates"] = _ates_basili
