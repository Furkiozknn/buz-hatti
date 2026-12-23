extends RefCounted
## Buz Hattı'nın ara sahneleri. Trenin ve sürünün kendi çizimi kullanılır; yalnız kamera (sahne.kamera) ve sahneye özel bir Dunya değişir.
## Giriş ilk oyunda bir kez; ilk istasyon ve son ayak tek kişide birer kez; varış her zaferde, yenilgi ilk seferde.

const Dunya = preload("res://scripts/sim/dunya.gd")
const S = preload("res://scripts/sim/sabit.gd")
const P = preload("res://scripts/oyun/palet.gd")

var ana


func _init(a) -> void:
	ana = a


func _bak(x: float, y: float, olcek: float) -> void:
	var b: Vector2 = ana.sahne.get_viewport_rect().size
	ana.sahne.kamera = Vector3(x, y, olcek * minf(b.y / 720.0, b.x / 1280.0 * 1.35))      # dik ekranda tren kadrajdan taşmaz


static func _y(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


## Dünyanın saatini ve yolunu ilerletir (yalnız görüntü); sahne bitince eski değerler geri konur.
func _yuru(d, dt: float) -> void:
	d.zaman += dt
	d.yol += d.hiz * dt


func _ac(l: Array, bitti: Callable, koru := 0.35) -> void:
	var eski: String = ana.durum
	var d = ana.dunya
	var sakla := [d.zaman, d.yol, d.hiz, d.basinc]
	ana.durum = "sahne"
	ana.arayuz.visible = false
	ana.sahne.fare_nisan = false
	ana.ara.oyna(l, func() -> void:
		d.zaman = sakla[0]
		d.yol = sakla[1]
		d.hiz = sakla[2]
		d.basinc = sakla[3]
		ana.sahne.kamera = null
		ana.sahne.kisiler.clear()
		ana.arayuz.visible = true
		ana.durum = eski
		bitti.call(), koru)


func giris(bitti: Callable) -> void:
	ana.arayuz.menu_gizle()
	var d = Dunya.new(11, 1, ana.kayit["loko"])
	d.tuneller.clear()
	d.yol = 420.0
	d.hiz = 9.0
	d.basinc = 0.45
	ana.botlar = []
	ana.dunya = d
	ana.sahne.kur(d)
	ana.arayuz.d = d
	var o: Dictionary = d.oyuncular[0]
	o["x"] = -6.0
	_ac([
		{"sure": 3.8, "yazi": "Karlı bir gece. Hatta tek bir tren kaldı.", "gir": func() -> void: ana.ses.cal("duduk", -8.0),
			"kare": func(k: float, _t: float, dt: float) -> void:
				_yuru(d, dt)
				_bak(lerpf(38.0, -6.0, _y(k)), 9.5 - k * 1.5, lerpf(12.0, 14.5, k))},
		{"sure": 3.6, "yazi": "Vagonda yanan her pencere sana güvenen bir yolcu.",
			"kare": func(k: float, _t: float, dt: float) -> void:
				_yuru(d, dt)
				_bak(lerpf(-19.0, -12.4, _y(k)), 2.5, lerpf(62.0, 72.0, k))},
		{"sure": 3.6, "yazi": "Ama raylarda yalnız değilsin. Sürü arkandan koşuyor.", "gir": func() -> void:
				ana.ses.cal("suru", -6.0)
				for i in 26:
					d._zombi_ekle("kosucu" if i % 6 == 0 else ("iri" if i % 9 == 4 else "yuruyen"), d.arka() - 9.0 - i * 1.25 - d.rng.randf() * 1.5, "kos", 8.0),
			"kare": func(k: float, _t: float, dt: float) -> void:
				_yuru(d, dt)
				for z in d.zombiler:
					z["x"] = float(z["x"]) + (1.4 + float(int(z["id"]) % 5) * 0.22) * dt
				_bak(lerpf(-28.0, -34.0, _y(k)), 3.6, lerpf(33.0, 40.0, k))},
		{"sure": 4.0, "yazi": "Kürek at. Ateş sönerse yetişirler.", "gir": func() -> void:
				d.basinc = 0.1
				o["kurek"] = true
				ana.ses.cal("kurek", -6.0),
			"kare": func(k: float, t: float, dt: float) -> void:
				_yuru(d, dt)
				if int(t / S.KUREK_SURE) != int((t - dt) / S.KUREK_SURE):
					ana.ses.cal("kurek", -7.0, 1.0)
					ana.sahne.olay({"tur": "kurek"})
				d.basinc = lerpf(0.1, 0.95, _y(k))
				d.hiz = lerpf(6.0, 16.0, _y(k))
				var g := _y(clampf((k - 0.62) / 0.38, 0.0, 1.0))
				_bak(lerpf(-6.2, -14.0, g), lerpf(3.0, 5.0, g), lerpf(74.0, 27.0, g))},
	], bitti)


## İlk istasyon: tren durur, peronda bekleyenler biner. Dünya olduğu gibi kalır.
func istasyon(bitti: Callable) -> void:
	var d = ana.dunya
	for i in 7:
		ana.sahne.kisiler.append({"x": -21.0 - i * 1.5 - (i % 3) * 0.3, "y": 0.9, "hedef": -12.5 - i * 1.1, "renk": i, "hiz": 0.0})
	_ac([
		{"sure": 3.4, "yazi": "Ayaz İstasyonu. Işık yanıyor: hâlâ bekleyenler var.", "gir": func() -> void: ana.ses.cal("istasyon", -7.0),
			"kare": func(k: float, _t: float, dt: float) -> void:
				d.zaman += dt
				_bak(lerpf(-30.0, -24.0, _y(k)), 4.2, lerpf(34.0, 46.0, _y(k)))},
		{"sure": 3.2, "yazi": "Her yolcu treni ağırlaştırır. Yine de binsinler.",
			"kare": func(k: float, _t: float, dt: float) -> void:
				d.zaman += dt
				for q in ana.sahne.kisiler:
					q["hiz"] = 1.5
					q["x"] = move_toward(float(q["x"]), float(q["hedef"]), dt * 1.5)
				_bak(lerpf(-20.0, -14.5, _y(k)), 3.0, lerpf(48.0, 58.0, k))},
	], bitti, 0.8)


## Son ayak: gökyüzü şafağa döner.
func safak(bitti: Callable) -> void:
	var d = ana.dunya
	_ac([{"sure": 4.0, "yazi": "Son ayak. Ufuk ağarıyor, sürü de bunu biliyor.", "gir": func() -> void:
				d.hiz = 10.0
				ana.ses.cal("duduk", -6.0),
			"kare": func(k: float, _t: float, dt: float) -> void:
				_yuru(d, dt)
				ana.sahne.safak_ek = _y(k) * 0.55
				_bak(lerpf(-22.0, 6.0, _y(k)), lerpf(4.0, 9.0, k), lerpf(26.0, 15.0, _y(k)))}],
		func() -> void:
			ana.sahne.safak_ek = 0.0
			bitti.call(), 0.8)


func son(zafer: bool, bitti: Callable) -> void:
	var d = ana.dunya
	if zafer:
		var n: int = d.teslim
		for i in mini(n, 14):
			ana.sahne.kisiler.append({"x": -11.0 - i * 0.7, "y": 0.9, "hedef": -20.0 - i * 1.6 - (i % 3) * 0.5, "renk": i, "hiz": 0.0})
		_ac([
			{"sure": 3.6, "yazi": "Son Durak. Kapılar gün ışığına açıldı.", "gir": func() -> void: ana.ses.cal("duduk", -6.0),
				"kare": func(k: float, _t: float, dt: float) -> void:
					d.zaman += dt
					for q in ana.sahne.kisiler:
						q["hiz"] = 1.3
						q["x"] = move_toward(float(q["x"]), float(q["hedef"]), dt * 1.3)
					_bak(lerpf(-12.0, -17.0, _y(k)), 3.2, lerpf(54.0, 44.0, k))},
			{"sure": 3.4, "yazi": ("%d yolcu bu geceyi atlattı." % n) if n > 0 else "Vagonlar boş kaldı. Ama yol artık açık.",
				"kare": func(k: float, _t: float, dt: float) -> void:
					d.zaman += dt
					for q in ana.sahne.kisiler:
						q["x"] = move_toward(float(q["x"]), float(q["hedef"]), dt * 1.3)
						q["hiz"] = 1.3
					_bak(lerpf(-20.0, -16.0, k), lerpf(4.5, 11.0, _y(k)), lerpf(34.0, 14.0, _y(k)))},
		], bitti, 0.6)
		return
	var h0: float = d.hiz
	var loko: bool = d.istatistik.get("neden", "") == "lokomotif"
	_ac([
		{"sure": 3.4, "yazi": "Kazan patladı. Tren hattın ortasında kaldı." if loko else "Kürek yere düştü. Ateşi besleyecek kimse kalmadı.", "gir": func() -> void: ana.ses.cal("kopma", -8.0),
			"kare": func(k: float, _t: float, dt: float) -> void:
				_yuru(d, dt)
				d.hiz = h0 * (1.0 - _y(minf(1.0, k * 1.3)))
				d.basinc = lerpf(d.basinc, 0.0, minf(1.0, dt * 1.6))
				ana.sahne.fener = 1.0 - _y(clampf(k * 1.4 - 0.2, 0.0, 1.0)) * (0.9 + 0.1 * sin(d.zaman * 40.0))
				_bak(lerpf(-9.0, -6.0, k), 3.0, lerpf(44.0, 60.0, _y(k)))},
		{"sure": 3.2, "yazi": "Farlar söndü. Ama hatta bir tren daha kalkacak.",
			"kare": func(k: float, _t: float, dt: float) -> void:
				d.zaman += dt
				d.hiz = 0.0
				d.basinc = 0.0
				ana.sahne.fener = 0.0
				_bak(lerpf(-10.0, 4.0, _y(k)), lerpf(5.0, 9.0, k), lerpf(30.0, 13.0, _y(k)))},
	], func() -> void:
		ana.sahne.fener = 1.0
		bitti.call(), 0.6)
