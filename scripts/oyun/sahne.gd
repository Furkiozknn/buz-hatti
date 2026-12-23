extends Node2D
## Yandan görünüş: gökyüzü, katmanlı dağ/çam, ray, tren, zombiler, oyuncular, efektler. Hepsi _draw ile.
## Işıklar ayrı bir toplamalı (add) katmanda çizilir: sıcak fenerler + soğuk ay.

const S = preload("res://scripts/sim/sabit.gd")
const Kayit = preload("res://scripts/oyun/kayit.gd")
const P = preload("res://scripts/oyun/palet.gd")

var d
var olcek := 22.0
var ox := 1190.0
var zemin_y := 560.0
var sarsinti_acik := true
var fare_nisan := true
var buhar_kapali := false
var cam_kapali := false          # 1. oyuncu fareyle mi nişan alıyor (çizgi için)
var kamera = null                # ara sahne: Vector3(x, y, ölçek) kadrajın ortası; null: oyunun kendi kadrajı
var kisiler: Array = []          # ara sahnede yürüyen yolcular: {x, y, hiz, renk}
var safak_ek := 0.0              # ara sahnede şafağa eklenen pay
var fener := 1.0                 # ara sahnede sönen farın gücü (1: yanıyor)
var _sarsinti := 0.0
var _izler: Array = []          # {a, b, t}
var _parca: Array = []          # {p, v, t, omur, renk, boy}  (ekran koordinatı)
var _buhar: Array = []          # {x, y, t, r} tren çerçevesinde
var _cesetler: Array = []       # {x, y, vy, t, tur, don}
var _kar: Array = []
var _parlama: Dictionary = {}   # zombi id → kalan süre
var _namlu: Array = []          # {p, t}
var _taret_yon: Dictionary = {} # vagon index → açı
var _buhar_t := 0.0
var _isik: Node2D
var _isik_doku: Texture2D
var _ay_doku: Texture2D
var _k: Kayit
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 5
	_isik_doku = _radyal(Color(1, 1, 1, 1), Color(1, 1, 1, 0))
	_isik = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_isik.material = m
	add_child(_isik)
	_isik.draw.connect(_isik_ciz)
	for i in 140:
		_kar.append(Vector3(_rng.randf() * 1400.0, _rng.randf() * 760.0, _rng.randf_range(0.4, 1.0)))

func _radyal(ic: Color, dis: Color) -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, ic)
	g.set_color(1, dis)
	g.add_point(0.35, Color(ic, 0.35))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t

func kur(dunya) -> void:
	d = dunya
	_izler.clear()
	_parca.clear()
	_buhar.clear()
	_cesetler.clear()
	_parlama.clear()
	_namlu.clear()
	_taret_yon.clear()
	olcek = _hedef_olcek()

func _hedef_olcek() -> float:
	var ek := get_viewport_rect().size
	var boy: float = -d.arka() + 17.0
	return minf(clampf((ek.x - 100.0) / boy, 13.0, 34.0), ek.y / 21.0)

func E(x: float, y: float) -> Vector2:
	return Vector2(ox + x * olcek, zemin_y - y * olcek)

func ekran(x: float, y: float) -> Vector2:
	return E(x, y) + position

# --- olaylar ---
func olay(e: Dictionary) -> void:
	match e["tur"]:
		"ates":
			var a: Vector2 = e["bas"]
			var b: Vector2 = e["son"]
			_izler.append({"a": a, "b": b, "t": 0.08})
			_namlu.append({"p": a, "t": 0.06})
			if int(e["o"]) < 0:
				var vi: int = d.vagon_at(a.x)
				if vi >= 0:
					_taret_yon[vi] = (b - a).angle()
		"isabet":
			_parlama[e["id"]] = 0.12
			for i in 4:
				_parca.append({"p": E(float(e["x"]), float(e["y"]) + 1.0), "v": Vector2(_rng.randf_range(-120, 60), _rng.randf_range(-160, -20)),
					"t": 0.0, "omur": 0.4, "renk": P.ZOMBI_KOYU, "boy": 3.0})
		"oldu":
			_cesetler.append({"x": float(e["x"]), "y": float(e["y"]), "vy": 2.0 if e["zdurum"] == "cati" else 0.0, "t": 0.0,
				"tur": e["ztur"], "don": 0.0})
			for i in 8:
				_parca.append({"p": E(float(e["x"]), float(e["y"]) + 1.0), "v": Vector2(_rng.randf_range(-180, 80), _rng.randf_range(-220, -40)),
					"t": 0.0, "omur": 0.6, "renk": P.ZOMBI if i % 2 else P.KAR, "boy": 3.5})
		"kurek":
			for i in 3:
				_buhar.append({"x": -1.2, "y": 4.4, "t": 0.0, "r": 0.5 + i * 0.2})
			_parca.append({"p": E(-6.0, 1.8), "v": Vector2(_rng.randf_range(-40, 40), -80), "t": 0.0, "omur": 0.5, "renk": P.FENER, "boy": 2.5})
		"kopma":
			_sars(10.0)
			for i in 16:
				_parca.append({"p": E(float(e["x"]), 1.8), "v": Vector2(_rng.randf_range(-260, 40), _rng.randf_range(-260, -40)),
					"t": 0.0, "omur": 0.9, "renk": P.FENER if i % 3 == 0 else P.METAL, "boy": 3.0})
		"vuruldu":
			_sars(3.0)
		"tunel_carpti":
			_sars(9.0)
			var tp := E(float(d.oyuncular[int(e["o"])]["x"]), S.CATI + 1.6)
			for i in 10:
				_parca.append({"p": tp, "v": Vector2(_rng.randf_range(-260, 20), _rng.randf_range(-160, 60)), "t": 0.0, "omur": 0.6,
					"renk": P.FENER if i % 2 else P.METAL_ACIK, "boy": 3.0})
		"dustu_oyuncu":
			_sars(6.0)
		"dustu":
			for i in 5:
				_parca.append({"p": E(float(e["x"]), 0.5), "v": Vector2(_rng.randf_range(-200, -60), _rng.randf_range(-120, -30)),
					"t": 0.0, "omur": 0.5, "renk": P.KAR, "boy": 3.0})

func _sars(g: float) -> void:
	if sarsinti_acik:
		_sarsinti = maxf(_sarsinti, g)

# --- güncelleme ---
func _process(delta: float) -> void:
	if d == null:
		return
	var ek := get_viewport_rect().size
	zemin_y = ek.y * 0.8
	ox = ek.x - 80.0
	olcek = lerpf(olcek, _hedef_olcek(), minf(1.0, delta * 2.0))
	if kamera != null:
		olcek = kamera.z
		ox = ek.x * 0.5 - kamera.x * olcek
		zemin_y = ek.y * (0.5 + 0.13 * clampf(ek.y / ek.x - 0.6, 0.0, 1.0)) + kamera.y * olcek      # dik ekranda ufuk aşağıda
	var hiz: float = d.hiz
	# sarsıntı
	_sarsinti = move_toward(_sarsinti, 0.0, delta * 30.0)
	position = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _sarsinti if _sarsinti > 0.1 else Vector2.ZERO
	for k in _parlama.keys():
		_parlama[k] = float(_parlama[k]) - delta
		if float(_parlama[k]) <= 0.0:
			_parlama.erase(k)
	for l in [_izler, _namlu]:
		for i in range(l.size() - 1, -1, -1):
			l[i]["t"] = float(l[i]["t"]) - delta
			if float(l[i]["t"]) <= 0.0:
				l.remove_at(i)
	for i in range(_parca.size() - 1, -1, -1):
		var p: Dictionary = _parca[i]
		p["t"] = float(p["t"]) + delta
		p["v"] = (p["v"] as Vector2) + Vector2(-hiz * olcek * 0.6, 520.0) * delta
		p["p"] = (p["p"] as Vector2) + (p["v"] as Vector2) * delta
		if float(p["t"]) > float(p["omur"]):
			_parca.remove_at(i)
	# buhar: basınç arttıkça yoğun
	if d.durum == "yol" or d.durum == "istasyon":
		_buhar_t -= delta
		if _buhar_t <= 0.0:
			_buhar_t = lerpf(0.5, 0.12, d.basinc)
			_buhar.append({"x": -1.2, "y": 4.4, "t": 0.0, "r": 0.4 + d.basinc * 0.5})
	for i in range(_buhar.size() - 1, -1, -1):
		var b: Dictionary = _buhar[i]
		b["t"] = float(b["t"]) + delta
		b["x"] = float(b["x"]) - (hiz * 0.85 + 0.6) * delta
		b["y"] = float(b["y"]) + (1.4 - float(b["t"]) * 0.3) * delta
		b["r"] = float(b["r"]) + delta * 0.9
		if float(b["t"]) > 3.0:
			_buhar.remove_at(i)
	for i in range(_cesetler.size() - 1, -1, -1):
		var c: Dictionary = _cesetler[i]
		c["t"] = float(c["t"]) + delta
		if float(c["y"]) > 0.0:
			c["vy"] = float(c["vy"]) - 18.0 * delta
			c["y"] = maxf(0.0, float(c["y"]) + float(c["vy"]) * delta)
			c["x"] = float(c["x"]) - 2.0 * delta
		c["x"] = float(c["x"]) - hiz * delta
		c["don"] = minf(PI * 0.5, float(c["don"]) + delta * 5.0)
		if float(c["x"]) < d.arka() - 60.0 or float(c["t"]) > 12.0:
			_cesetler.remove_at(i)
	for i in _kar.size():
		var k: Vector3 = _kar[i]
		k.x -= (hiz * olcek * 0.7 * k.z + 30.0) * delta
		k.y += (40.0 + 50.0 * k.z) * delta
		if k.x < -10.0:
			k.x += ek.x + 20.0
		if k.y > ek.y + 5.0:
			k.y = -5.0
			k.x = _rng.randf() * (ek.x + 200.0)
		_kar[i] = k
	queue_redraw()
	_isik.queue_redraw()

# --- çizim ---
func _gok_renk() -> Array:
	var s: float = clampf((d.zorluk() - 3.2) / 1.6 + safak_ek, 0.0, 1.0) if d else 0.0
	return [P.GOK_UST.lerp(P.SAFAK_UST, s), P.GOK_ALT.lerp(P.SAFAK_ALT, s)]

func _draw() -> void:
	if d == null:
		return
	_k = Kayit.new(self)               # hepsi tek çizimde toplanır (bkz. kayit.gd)
	var ek := get_viewport_rect().size
	var g := _gok_renk()
	var ust: Color = g[0]
	var alt: Color = g[1]
	_k.draw_polygon(PackedVector2Array([Vector2(-20, -20), Vector2(ek.x + 20, -20), Vector2(ek.x + 20, zemin_y), Vector2(-20, zemin_y)]),
		PackedColorArray([ust, ust, alt, alt]))
	# ay ve yıldızlar
	var ay := Vector2(ek.x * 0.36, ek.y * 0.3)
	_k.draw_circle(ay, 24.0, P.AY)
	_k.draw_circle(ay + Vector2(-7, 5), 5.0, P.AY.darkened(0.08))
	_k.draw_circle(ay + Vector2(8, -6), 3.5, P.AY.darkened(0.08))
	for i in 50:
		var sx := fmod(i * 197.3, ek.x)
		var sy := fmod(i * 83.7, zemin_y * 0.55)
		_k.draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, 0.25 + 0.2 * sin(d.zaman * 2.0 + i)))
	var kay: float = d.yol
	_dag(ek, kay * 0.6, 0.009, zemin_y - 110.0, 170.0, P.DAG.lerp(alt, 0.5), P.DAG_KAR.lerp(alt, 0.35))
	_dag(ek, kay * 2.2, 0.014, zemin_y - 30.0, 120.0, P.DAG, P.DAG_KAR)
	_camlar(ek, kay * 7.0, zemin_y - 8.0, 0.75, P.CAM_ACIK)
	# zemin
	_k.draw_rect(Rect2(-20, zemin_y - 6.0, ek.x + 40, ek.y - zemin_y + 30), P.KAR_GOLGE)
	_k.draw_rect(Rect2(-20, zemin_y + 0.35 * olcek, ek.x + 40, ek.y), P.KAR)
	_istasyonlar()
	_ray(ek, kay)
	_direkler(ek, kay)
	_tuneller(false)
	# yandaki (raydan uzak) zombiler önce, koyu
	for z in d.zombiler:
		if z["durum"] == "yan":
			_zombi(z, true)
	for c in _cesetler:
		_ceset(c)
	for z in d.zombiler:
		if z["durum"] == "kos" or z["durum"] == "carp":
			_zombi(z, false)
	_buhar_ciz()
	_tren()
	for z in d.zombiler:
		if z["durum"] == "tirman" or z["durum"] == "cati":
			_zombi(z, false)
	for i in d.oyuncular.size():
		_oyuncu(i)
	for q in kisiler:
		_yolcu(q)
	_tuneller(true)
	for iz in _izler:
		var a := E((iz["a"] as Vector2).x, (iz["a"] as Vector2).y)
		var b := E((iz["b"] as Vector2).x, (iz["b"] as Vector2).y)
		_k.draw_line(a, b, Color(P.FENER, float(iz["t"]) / 0.08 * 0.9), 2.0)
	for p in _parca:
		var a := 1.0 - float(p["t"]) / float(p["omur"])
		_k.draw_rect(Rect2((p["p"] as Vector2) - Vector2.ONE * float(p["boy"]) * 0.5, Vector2.ONE * float(p["boy"])), Color(p["renk"], a))
	# önde çam siluetleri (derinlik) ve kar
	_camlar(ek, kay * 28.0, ek.y + 30.0, 1.9, Color(P.CAM, 0.92), 3.0)
	var tipi: bool = d.hat == "tipi" and d.durum == "yol"
	if tipi:
		_k.draw_rect(Rect2(-20, -20, ek.x + 40, ek.y + 40), Color(P.KAR, 0.16))
	for k in _kar:
		if tipi:
			_k.draw_line(Vector2(k.x, k.y), Vector2(k.x + 26.0 * k.z, k.y - 5.0 * k.z), Color(1, 1, 1, 0.5 * k.z), 1.0 + k.z)
			continue
		if _tunelde_ekran(k.x, k.y):
			continue
		_k.draw_rect(Rect2(k.x, k.y, 2.0 * k.z + 1.0, 2.0 * k.z + 1.0), Color(1, 1, 1, 0.35 + 0.45 * k.z))
	_k.bas(self)

func _yukseklik(u: float, olc: float) -> float:
	# yumuşak tepeler + seyrek sivri zirveler
	var a := sin(u * olc) * 0.55 + sin(u * olc * 1.9 + 1.7) * 0.3
	var zirve := pow(maxf(0.0, sin(u * olc * 0.7 + 0.5)), 6.0) * 0.6
	return a + zirve

func _dag(ek: Vector2, kay: float, olc: float, taban: float, yuk: float, renk: Color, tepe: Color) -> void:
	# önce kar renginde tüm dağ, sonra zirvelerde aşağı kaydırılmış gövde: kar örtüsü yalnız tepelerde kalır
	var ust := PackedVector2Array()
	var govde := PackedVector2Array()
	var esik := taban - yuk * 0.62
	var x := -20.0
	while x <= ek.x + 40.0:
		var y := taban - (0.45 + 0.5 * _yukseklik(x + kay, olc)) * yuk
		ust.append(Vector2(x, y))
		govde.append(Vector2(x, y + maxf(0.0, esik - y) * 0.75))
		x += 10.0
	for p in [ust, govde]:
		p.append(Vector2(ek.x + 40.0, zemin_y))
		p.append(Vector2(-20.0, zemin_y))
	_k.draw_colored_polygon(ust, tepe)
	_k.draw_colored_polygon(govde, renk)

func _camlar(ek: Vector2, kay: float, taban: float, boy: float, renk: Color, seyrek: float = 1.0) -> void:
	if cam_kapali:
		return
	var renkler := PackedColorArray([renk, renk, renk])
	var bos_uv := PackedVector2Array()
	var ara := 26.0 * seyrek
	var bas := floorf(kay / ara)
	var i := bas
	while (i * ara - kay) < ek.x + 60.0:
		var h := fmod(absf(sin(i * 12.9898) * 43758.5453), 1.0)
		if seyrek > 1.0 and h < 0.55:
			i += 1.0
			continue
		var x := i * ara - kay + h * 10.0
		var y := taban
		var b := (34.0 + h * 26.0) * boy
		var w := b * 0.32
		for k in 3:
			var kk := float(k)
			var g := w * (1.0 - kk * 0.22)
			var ty := y - b * kk * 0.28
			_k.draw_primitive(PackedVector2Array([Vector2(x - g, ty), Vector2(x + g, ty), Vector2(x, y - b * (0.45 + kk * 0.28))]), renkler, bos_uv)
		i += 1.0

func _ray(ek: Vector2, kay: float) -> void:
	var y := zemin_y
	var ara := 1.3 * olcek
	var off := fmod(kay * olcek, ara)
	var x := -off
	while x < ek.x + ara:
		_k.draw_rect(Rect2(x, y - 2.0, olcek * 0.55, 5.0), P.TRAVERS)
		x += ara
	_k.draw_line(Vector2(-20, y - 3.0), Vector2(ek.x + 20, y - 3.0), P.RAY, 3.0)

func _direkler(ek: Vector2, kay: float) -> void:
	var ara := 42.0
	var bas := floorf((kay - 80.0) / ara)
	var onceki := Vector2.INF
	var i := bas
	while true:
		var x: float = i * ara - kay
		var p := E(x, 0.0)
		if p.x > ek.x + 200.0:
			break
		var tepe := E(x, 6.5)
		_k.draw_line(Vector2(p.x, p.y + 4), tepe, P.TREN_SIYAH, maxf(2.0, olcek * 0.16))
		_k.draw_line(tepe + Vector2(-olcek * 0.5, 4), tepe + Vector2(olcek * 0.5, 4), P.TREN_SIYAH, 2.0)
		if onceki != Vector2.INF:
			var orta := (onceki + tepe) * 0.5 + Vector2(0, olcek * 0.9)
			_k.draw_polyline(PackedVector2Array([onceki + Vector2(0, 4), orta, tepe + Vector2(0, 4)]), Color(P.TREN_SIYAH, 0.7), 1.0)
		onceki = tepe
		i += 1.0

func _tunelde_ekran(px: float, py: float) -> bool:
	return py > zemin_y - (S.CATI + S.TUNEL_TAVAN) * olcek and d.tunelde((px - ox) / olcek)

## Tünel kesiti: önce tepe ve karanlık iç (trenin arkasında), sonra alçak tavan (herkesin önünde).
func _tuneller(on: bool) -> void:
	var tavan: float = S.CATI + S.TUNEL_TAVAN
	for t in d.tuneller:
		var x1: float = float(t["bas"]) - d.yol
		var x2: float = float(t["son"]) - d.yol
		if x2 + 26.0 < d.arka() - 70.0 or x1 - 20.0 > 20.0:
			continue
		if not on:
			_k.draw_colored_polygon(PackedVector2Array([E(x1 - 13.0, 0.0), E(x1 - 6.0, 5.6), E(x1, 8.2), E(x2, 8.2), E(x2 + 6.0, 5.6), E(x2 + 13.0, 0.0)]), P.DAG)
			_k.draw_polyline(PackedVector2Array([E(x1 - 13.0, 0.1), E(x1 - 6.0, 5.7), E(x1, 8.3)]), P.DAG_KAR, olcek * 0.35)
			_k.draw_polyline(PackedVector2Array([E(x2, 8.3), E(x2 + 6.0, 5.7), E(x2 + 13.0, 0.1)]), P.DAG_KAR, olcek * 0.35)
			_k.draw_rect(Rect2(E(x1, tavan), Vector2((x2 - x1) * olcek, tavan * olcek)), P.TREN_SIYAH)
			var lx := x1 + 5.0
			while lx < x2 - 2.0:
				_k.draw_rect(Rect2(E(lx, 3.4), Vector2(olcek * 0.3, olcek * 0.45)), P.FENER.darkened(0.25))
				lx += 9.0
			continue
		var orta := (x1 + x2) * 0.5
		_k.draw_colored_polygon(PackedVector2Array([E(x1, tavan), E(x1, 8.2), E(x1 + 4.0, 9.6), E(orta, 11.4), E(x2 - 4.0, 9.8), E(x2, 8.2), E(x2, tavan)]), P.DAG.lightened(0.05))
		_k.draw_polyline(PackedVector2Array([E(x1, 8.3), E(x1 + 4.0, 9.7), E(orta, 11.5), E(x2 - 4.0, 9.9), E(x2, 8.3)]), P.DAG_KAR, olcek * 0.4)
		_k.draw_rect(Rect2(E(x1, tavan + 0.35), Vector2((x2 - x1) * olcek, olcek * 0.35)), P.METAL)
		for kx in [x1, x2]:   # ağız taşları ve uyarı lambası
			_k.draw_rect(Rect2(E(kx - 0.45, tavan + 1.2), Vector2(olcek * 0.9, olcek * 1.2)), P.METAL_ACIK)
			_k.draw_circle(E(kx, tavan + 1.6), olcek * 0.24, P.KOTU if fmod(d.zaman, 0.5) < 0.3 else P.TREN_SIYAH)

func _istasyonlar() -> void:
	for k in S.ISTASYONLAR.size():
		var x: float = float(S.ISTASYONLAR[k]) - d.yol
		if x < d.arka() - 60.0 or x > 80.0:
			continue
		# peron
		var a := E(x - 64.0, 0.9)
		var b := E(x + 6.0, 0.0)
		_k.draw_rect(Rect2(a, b - a), P.METAL)
		_k.draw_rect(Rect2(a, Vector2(b.x - a.x, olcek * 0.15)), P.KAR)
		# bina
		var bx := x - 26.0
		var b1 := E(bx - 6.0, 5.6)
		var b2 := E(bx + 6.0, 0.9)
		_k.draw_rect(Rect2(b1, b2 - b1), P.TREN_KOYU)
		_k.draw_colored_polygon(PackedVector2Array([E(bx - 7.0, 5.6), E(bx + 7.0, 5.6), E(bx, 7.6)]), P.KAR)
		for w in 3:
			var wp := E(bx - 4.5 + w * 3.4, 3.8)
			_k.draw_rect(Rect2(wp, Vector2(olcek * 1.4, olcek * 1.6)), P.PENCERE)
		# tabela
		var t := E(bx - 4.0, 6.9)
		_k.draw_rect(Rect2(t, Vector2(olcek * 8.0, olcek * 0.9)), P.TREN_SIYAH)
		_k.draw_string(ThemeDB.fallback_font, t + Vector2(6, olcek * 0.75), tr(S.ISTASYON_ADLARI[k]), HORIZONTAL_ALIGNMENT_LEFT, olcek * 7.6,
			int(olcek * 0.8), P.FENER)
		# lamba direği
		var l := E(x - 50.0, 0.9)
		_k.draw_line(l, E(x - 50.0, 5.0), P.TREN_SIYAH, 3.0)
		_k.draw_circle(E(x - 50.0, 5.0), olcek * 0.3, P.FENER)

func _buhar_ciz() -> void:
	if buhar_kapali:
		return
	for b in _buhar:
		var a := clampf(1.0 - float(b["t"]) / 3.0, 0.0, 1.0)
		_k.draw_circle(E(float(b["x"]), float(b["y"])), float(b["r"]) * olcek, Color(P.BUHAR, a * 0.55))

func _sallanti() -> float:
	return sin(d.yol * 1.9) * 0.04 + sin(d.yol * 0.7) * 0.03 if d.hiz > 0.5 else 0.0

func _tren() -> void:
	var dy := _sallanti()
	# vagonlar
	for i in d.vagonlar.size():
		_vagon(i, dy)
	# lokomotif
	var ar := -S.LOKO_BOY
	_tekerler(ar + 1.0, -0.6, dy)
	var k1 := E(ar, S.CATI + dy)
	var k2 := E(-4.5, 0.9 + dy)
	_k.draw_rect(Rect2(k1, k2 - k1), P.LOKO[d.loko][0])            # kabin
	_k.draw_rect(Rect2(E(ar - 0.2, S.CATI + 0.3 + dy), Vector2((3.9) * olcek, 0.3 * olcek)), P.TREN_SIYAH)
	var ates: float = 0.55 + 0.45 * d.basinc
	_k.draw_rect(Rect2(E(-7.2, 2.7 + dy), Vector2(1.6 * olcek, 1.0 * olcek)), P.PENCERE.lerp(P.FENER, 0.5) * Color(ates, ates, ates, 1))
	var b1 := E(-4.5, 2.9 + dy)
	var b2 := E(-0.4, 1.0 + dy)
	_k.draw_rect(Rect2(b1, b2 - b1), P.TREN_SIYAH)                 # kazan
	_k.draw_rect(Rect2(b1 + Vector2(0, olcek * 0.3), Vector2(b2.x - b1.x, olcek * 0.25)), P.LOKO[d.loko][1])
	_k.draw_rect(Rect2(E(-1.6, 4.4 + dy), Vector2(0.8 * olcek, 1.5 * olcek)), P.TREN_SIYAH)   # baca
	_k.draw_rect(Rect2(E(-1.8, 4.6 + dy), Vector2(1.2 * olcek, 0.3 * olcek)), P.TREN_KOYU)
	_k.draw_circle(E(-3.0, 3.0 + dy), olcek * 0.45, P.TREN_KOYU)                              # dom
	match d.loko:
		"ruzgar":   # sivri burun
			_k.draw_colored_polygon(PackedVector2Array([E(-0.4, 2.9 + dy), E(0.7, 1.9 + dy), E(-0.4, 1.0 + dy)]), P.LOKO[d.loko][0])
		"kale":     # perçinli çelik levha
			_k.draw_rect(Rect2(E(-4.3, 2.3 + dy), Vector2(3.8 * olcek, 1.2 * olcek)), P.LOKO[d.loko][0].darkened(0.25))
			for n in 5:
				_k.draw_circle(E(-4.0 + n * 0.8, 2.05 + dy), olcek * 0.08, P.LOKO[d.loko][1])
		"simsek":   # kabinde yıldırım
			_k.draw_colored_polygon(PackedVector2Array([E(-5.1, 2.7 + dy), E(-5.5, 1.8 + dy), E(-5.15, 1.8 + dy), E(-5.4, 1.1 + dy), E(-4.7, 2.0 + dy), E(-5.05, 2.0 + dy), E(-4.8, 2.7 + dy)]), P.PENCERE)
	_k.draw_colored_polygon(PackedVector2Array([E(-0.4, 1.0 + dy), E(0.6, 0.2 + dy), E(-0.4, 0.2 + dy)]), P.METAL)  # mahmuz
	_k.draw_circle(E(-0.2, 2.5 + dy), olcek * 0.32, P.METAL.lerp(P.FENER, fener))            # far
	# yürüme yolu korkuluğu
	_k.draw_line(E(-4.5, S.CATI + dy), E(-0.6, S.CATI + dy), P.METAL, 2.0)
	_can_cubugu(-S.LOKO_BOY, 0.0, d.loko_can / d.loko_can_max, dy)

func _tekerler(bas: float, son: float, dy: float) -> void:
	var r := 0.48
	var x := bas
	var don: float = d.yol / r
	while x <= son + 0.01:
		var c := E(x, r)
		_k.draw_circle(c, r * olcek, P.TREN_SIYAH)
		_k.draw_arc(c, r * olcek * 0.8, 0, TAU, 14, P.METAL, 1.5)
		for k in 3:
			var a := -don + k * TAU / 3.0
			_k.draw_line(c, c + Vector2(cos(a), sin(a)) * r * olcek * 0.8, P.METAL, 1.5)
		x += 1.4

func _vagon(i: int, dy: float) -> void:
	var v: Dictionary = d.vagonlar[i]
	var b: float = d.vagon_bas(i)
	var a := b - S.VAGON_BOY
	_tekerler(a + 0.9, a + 2.3, dy)
	_tekerler(b - 2.3, b - 0.9, dy)
	_k.draw_line(E(b, 1.2 + dy), E(b + S.ARALIK, 1.2 + dy), P.TREN_SIYAH, 4.0)   # kuplör
	var p1 := E(a, S.CATI + dy)
	var p2 := E(b, 0.9 + dy)
	var tur: String = v["tur"]
	var govde: Color = P.TREN if tur == "yolcu" else (P.METAL if tur == "taret" else P.METAL.darkened(0.35))
	var oran: float = float(v["can"]) / float(v["can_max"])
	_k.draw_rect(Rect2(p1, p2 - p1), govde)
	_k.draw_rect(Rect2(E(a - 0.15, S.CATI + 0.2 + dy), Vector2((S.VAGON_BOY + 0.3) * olcek, 0.25 * olcek)), P.TREN_SIYAH)
	_k.draw_rect(Rect2(E(a, 1.3 + dy), Vector2(S.VAGON_BOY * olcek, 0.15 * olcek)), P.TREN_KOYU)
	match tur:
		"yolcu":
			for w in 4:
				var wx := a + 0.6 + w * 1.6
				var wp := E(wx, 2.9 + dy)
				var dolu := w < int(ceil(float(v["yolcu"]) / 1.5))
				_k.draw_rect(Rect2(wp, Vector2(1.1 * olcek, 1.0 * olcek)), P.PENCERE if dolu else P.TREN_KOYU)
				if dolu:
					_k.draw_circle(E(wx + 0.55, 2.25 + dy), olcek * 0.22, P.TREN_KOYU)
					_k.draw_rect(Rect2(E(wx + 0.3, 2.05 + dy), Vector2(0.5 * olcek, 0.3 * olcek)), P.TREN_KOYU)
		"taret":
			var c := E(b - S.VAGON_BOY * 0.5, S.CATI + 0.5 + dy)
			_k.draw_circle(c, olcek * 0.55, P.METAL_ACIK)
			var ang: float = _taret_yon.get(i, PI)
			var ucv := Vector2(cos(ang), -sin(ang))
			_k.draw_line(c, c + ucv * olcek * 1.3, P.TREN_SIYAH, maxf(3.0, olcek * 0.22))
			_k.draw_rect(Rect2(E(a + 0.5, 2.6 + dy), Vector2(6.0 * olcek, 0.35 * olcek)), P.TREN_SIYAH)
		"zirh":
			for r in 2:
				for c2 in 6:
					_k.draw_circle(E(a + 0.6 + c2 * 1.15, 1.7 + r * 1.1 + dy), olcek * 0.07, P.METAL_ACIK)
			_k.draw_rect(Rect2(E(a + 1.0, 2.75 + dy), Vector2(5.0 * olcek, 0.18 * olcek)), P.PENCERE)
	# hasar
	if oran < 0.6:
		var cat := Color(P.TREN_SIYAH, 0.9)
		_k.draw_polyline(PackedVector2Array([E(a + 1.5, 3.0 + dy), E(a + 2.1, 2.3 + dy), E(a + 1.7, 1.6 + dy)]), cat, 2.0)
	if oran < 0.3:
		_k.draw_polyline(PackedVector2Array([E(b - 1.8, 3.1 + dy), E(b - 2.6, 2.4 + dy), E(b - 2.1, 1.4 + dy)]), Color(P.TREN_SIYAH, 0.9), 2.0)
	_can_cubugu(a, b, oran, dy)

func _can_cubugu(a: float, b: float, oran: float, dy: float) -> void:
	if oran >= 0.999:
		return
	var p := E(a + 0.4, S.CATI + 0.75 + dy)
	var w := (b - a - 0.8) * olcek
	_k.draw_rect(Rect2(p, Vector2(w, 4)), Color(0, 0, 0, 0.6))
	_k.draw_rect(Rect2(p, Vector2(w * clampf(oran, 0.0, 1.0), 4)), P.IYI if oran > 0.5 else (P.FENER if oran > 0.25 else P.KOTU))

func _zombi(z: Dictionary, uzak: bool) -> void:
	var tur: String = z["tur"]
	var boy := 2.3 if tur == "iri" else 1.8
	var gen := 1.45 if tur == "iri" else 1.0
	var x: float = z["x"]
	var y: float = z["y"] + (_sallanti() if z["durum"] == "cati" else 0.0)
	var yon := 1.0
	if z["durum"] == "cati" and not d.oyuncular.is_empty():
		var en := 1e9
		for o in d.oyuncular:
			var dx: float = float(o["x"]) - x
			if absf(dx) < en:
				en = absf(dx)
				yon = signf(dx) if dx != 0.0 else 1.0
	elif z["durum"] == "yan":
		yon = -1.0
	var o_ := olcek * (0.8 if uzak else 1.0)
	var ayak := E(x, y)
	if uzak:
		ayak.y -= olcek * 0.9
	var faz: float = d.zaman * (11.0 if tur == "kosucu" else 7.0) + float(z["id"])
	var kos: bool = z["durum"] == "kos" or z["durum"] == "cati"
	var adim := sin(faz) * 0.35 if kos else 0.0
	var ten := P.ZOMBI
	var giysi := P.ZOMBI_GIYSI
	if uzak:
		ten = P.ZOMBI.lerp(P.DAG, 0.5)
		giysi = P.ZOMBI_GIYSI.lerp(P.DAG, 0.5)
	if _parlama.has(z["id"]):
		ten = Color.WHITE
		giysi = Color.WHITE
	var kalca := ayak + Vector2(0, -boy * 0.48 * o_)
	var kal := maxf(2.0, 0.22 * gen * o_)
	_k.draw_line(kalca, ayak + Vector2((adim + 0.05) * o_, 0), giysi.darkened(0.3), kal)
	_k.draw_line(kalca, ayak + Vector2((-adim - 0.05) * o_, 0), giysi.darkened(0.3), kal)
	var omuz := ayak + Vector2(yon * 0.12 * o_, -boy * 0.82 * o_)
	_k.draw_line(kalca, omuz, giysi, maxf(3.0, 0.5 * gen * o_))
	var kol := omuz + Vector2(yon * 0.65 * gen * o_, (0.05 + sin(faz * 0.5) * 0.08) * o_)
	if z["durum"] == "tirman" or z["durum"] == "carp":
		kol = omuz + Vector2(yon * 0.4 * o_, -0.5 * o_)
	_k.draw_line(omuz, kol, ten, maxf(2.0, 0.16 * gen * o_))
	var bas := omuz + Vector2(yon * 0.12 * o_, -0.2 * gen * o_)
	_k.draw_circle(bas, 0.22 * gen * o_, ten)
	if not uzak:
		_k.draw_circle(bas + Vector2(yon * 0.1 * o_, -0.02 * o_), maxf(1.0, 0.05 * o_), P.ZOMBI_GOZ)

func _ceset(c: Dictionary) -> void:
	var p := E(float(c["x"]), float(c["y"]))
	var don: float = c["don"]
	var boy := (2.3 if c["tur"] == "iri" else 1.8) * olcek
	var u := p + Vector2(-sin(don), -cos(don)) * boy * 0.8
	var a := clampf(1.0 - (float(c["t"]) - 8.0) / 4.0, 0.0, 1.0)
	_k.draw_line(p, u, Color(P.ZOMBI_GIYSI, a), maxf(3.0, 0.45 * olcek))
	_k.draw_circle(u, 0.22 * olcek, Color(P.ZOMBI, a))

func _oyuncu(i: int) -> void:
	var o: Dictionary = d.oyuncular[i]
	var renk: Color = P.OYUNCU[i % 2]
	var koyu: Color = P.OYUNCU_KOYU[i % 2]
	var x: float = o["x"]
	var ayak := E(x, S.CATI + _sallanti())
	if o["durum"] == "yerde":
		_k.draw_line(ayak + Vector2(-0.8 * olcek, -3), ayak + Vector2(0.8 * olcek, -3), koyu, 0.4 * olcek)
		_k.draw_circle(ayak + Vector2(0.9 * olcek, -4), 0.22 * olcek, renk)
		return
	if o["egik"] or (o["kurek"] and d.tunelde(x)):
		var ey: float = o["yon"]
		_k.draw_line(ayak + Vector2(-0.35 * ey * olcek, -0.12 * olcek), ayak + Vector2(0.35 * ey * olcek, -0.12 * olcek), P.TREN_SIYAH, 0.22 * olcek)
		_k.draw_line(ayak + Vector2(-0.3 * ey * olcek, -0.4 * olcek), ayak + Vector2(0.3 * ey * olcek, -0.6 * olcek), renk, 0.5 * olcek)
		_k.draw_circle(ayak + Vector2(0.55 * ey * olcek, -0.6 * olcek), 0.22 * olcek, P.KAR.lerp(P.FENER, 0.25))
		_k.draw_rect(Rect2(ayak + Vector2(0.55 * ey - 0.25, -0.9) * olcek, Vector2(0.5, 0.16) * olcek), koyu)
		return
	var yon: float = o["yon"]
	var n: Vector2 = o["nisan"]
	if absf(n.x) > 0.2 and not o["kurek"]:
		yon = signf(n.x)
	var faz: float = d.zaman * 9.0
	var adim := 0.0
	var kalca := ayak + Vector2(0, -0.85 * olcek)
	_k.draw_line(kalca, ayak + Vector2(adim * olcek + 0.12 * olcek, 0), P.TREN_SIYAH, 0.2 * olcek)
	_k.draw_line(kalca, ayak + Vector2(-adim * olcek - 0.12 * olcek, 0), P.TREN_SIYAH, 0.2 * olcek)
	var omuz := ayak + Vector2(0, -1.45 * olcek)
	_k.draw_line(kalca + Vector2(0, 2), omuz, renk, 0.55 * olcek)          # palto
	_k.draw_line(omuz + Vector2(-0.2 * olcek, 2), omuz + Vector2(0.2 * olcek, 2), koyu, 0.22 * olcek)  # atkı
	var bas := omuz + Vector2(0, -0.28 * olcek)
	_k.draw_circle(bas, 0.22 * olcek, P.KAR.lerp(P.FENER, 0.25))
	_k.draw_rect(Rect2(bas + Vector2(-0.25 * olcek, -0.3 * olcek), Vector2(0.5 * olcek, 0.16 * olcek)), koyu)   # bere
	# sırttaki fener
	_k.draw_circle(omuz + Vector2(-yon * 0.3 * olcek, 0.25 * olcek), 0.12 * olcek, P.FENER)
	if o["kurek"]:
		var s := sin(faz * 0.9)
		var el := omuz + Vector2(-0.4 * olcek, 0.3 * olcek)
		var uc := el + Vector2(-0.9 - s * 0.3, 0.6 + s * 0.3) * olcek
		_k.draw_line(el, uc, P.METAL_ACIK, 2.5)
		_k.draw_rect(Rect2(uc - Vector2(0.2, 0.1) * olcek, Vector2(0.4, 0.25) * olcek), P.TREN_SIYAH)
	else:
		var ucn := Vector2(n.x, -n.y)
		var el := omuz + Vector2(0, 0.15 * olcek)
		_k.draw_line(el, el + ucn * 1.1 * olcek, P.TREN_SIYAH, maxf(3.0, 0.16 * olcek))
		if i == 0 and fare_nisan:
			var a := el + ucn * 1.4 * olcek
			for k in 5:
				_k.draw_circle(a + ucn * k * 0.9 * olcek, 1.5, Color(renk, 0.5 - k * 0.08))
	# etiket
	if d.oyuncular.size() > 1:
		_k.draw_string(ThemeDB.fallback_font, bas + Vector2(-10, -0.55 * olcek), "%dP" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, renk)

## Ara sahnede yürüyen yolcu: palto, bere, sırtında bohça.
func _yolcu(q: Dictionary) -> void:
	var ayak := E(float(q["x"]), float(q["y"]))
	var renk: Color = [P.TREN, P.OYUNCU_KOYU[1], P.CAM_ACIK, P.METAL, P.OYUNCU_KOYU[0]][int(q["renk"]) % 5]
	var boy := 0.86 + 0.07 * float(int(q["renk"]) % 4)
	var o := olcek * boy
	var yurur: bool = q.has("hedef") and absf(float(q["x"]) - float(q["hedef"])) > 0.05 and float(q["hiz"]) > 0.0
	var yon := signf(float(q["hedef"]) - float(q["x"])) if yurur else -1.0
	var adim := sin(d.zaman * 7.0 + float(q["renk"]) * 1.3) * 0.28 if yurur else 0.1
	var kalca := ayak + Vector2(0, -0.8 * o)
	_k.draw_line(kalca, ayak + Vector2(adim * o, 0), P.TREN_SIYAH, 0.18 * o)
	_k.draw_line(kalca, ayak + Vector2(-adim * o, 0), P.TREN_SIYAH, 0.18 * o)
	var omuz := ayak + Vector2(0, -1.36 * o)
	_k.draw_line(kalca + Vector2(0, 0.12 * o), omuz, renk, 0.52 * o)
	_k.draw_circle(omuz + Vector2(-yon * 0.32 * o, 0.22 * o), 0.2 * o, renk.darkened(0.35))
	var bas := omuz + Vector2(0.04 * yon * o, -0.27 * o)
	_k.draw_circle(bas, 0.21 * o, P.KAR.lerp(P.FENER, 0.25))
	_k.draw_rect(Rect2(bas + Vector2(-0.24, -0.29) * o, Vector2(0.48, 0.16) * o), renk.lightened(0.25))

func _isik_ciz() -> void:
	if d == null:
		return
	var dy := _sallanti()
	var ek := get_viewport_rect().size
	var ay := Vector2(ek.x * 0.36, ek.y * 0.3)
	_isik_at(ay, 150.0, Color(0.45, 0.55, 0.7, 0.35))
	# far konisi
	var far := E(-0.2, 2.5 + dy)
	_isik.draw_colored_polygon(PackedVector2Array([far, far + Vector2(ek.x, -olcek * 3.0), far + Vector2(ek.x, olcek * 3.5)]),
		Color(P.FENER, 0.10 * fener))
	_isik_at(far, olcek * 2.0, Color(P.FENER, 0.7 * fener))
	# kabin ateşi: basınçla parlar
	_isik_at(E(-6.4, 3.2 + dy), olcek * (2.0 + d.basinc * 2.0), Color(P.FENER, 0.25 + d.basinc * 0.35))
	for i in d.vagonlar.size():
		var v: Dictionary = d.vagonlar[i]
		if v["tur"] == "yolcu" and int(v["yolcu"]) > 0:
			_isik_at(E(d.vagon_bas(i) - S.VAGON_BOY * 0.5, 2.4 + dy), olcek * 3.5, Color(P.PENCERE, 0.22))
	for o in d.oyuncular:
		if o["durum"] == "ayakta":
			_isik_at(E(float(o["x"]), S.CATI + 1.3 + dy), olcek * 3.2, Color(P.FENER, 0.28))
	for n in _namlu:
		_isik_at(E((n["p"] as Vector2).x, (n["p"] as Vector2).y), olcek * 1.6, Color(P.FENER, 0.9))
	for k in S.ISTASYONLAR.size():
		var x: float = float(S.ISTASYONLAR[k]) - d.yol
		if x > d.arka() - 60.0 and x < 80.0:
			_isik_at(E(x - 50.0, 5.0), olcek * 5.0, Color(P.FENER, 0.4))
			_isik_at(E(x - 26.0, 3.5), olcek * 6.0, Color(P.PENCERE, 0.25))

func _isik_at(p: Vector2, r: float, renk: Color) -> void:
	_isik.draw_texture_rect(_isik_doku, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, renk)
