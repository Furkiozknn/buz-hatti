extends Node2D
## Yandan görünüş: gökyüzü, katmanlı dağ/çam, ray, tren, zombiler, oyuncular, efektler. Hepsi _draw ile.
## Işıklar ayrı bir toplamalı (add) katmanda çizilir: sıcak fenerler + soğuk ay.

const S = preload("res://scripts/sim/sabit.gd")
const Kayit = preload("res://scripts/oyun/kayit.gd")
const TrenAg = preload("res://scripts/oyun/tren_ag.gd")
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
var _arka: Node2D               # gök, dağ, çam, kar zemini, ray: kalıcı ağ (manzara.gd)
var _on: Node2D                 # önde çam ve yağan kar
var _manzara: ShaderMaterial
var _tren_dugum: Node2D         # trenin gövdesi: kalıcı ağ (tren_ag.gd)
var _tren_m: ShaderMaterial
var _tren_imza: Array = []
var _tren_ag: ArrayMesh
var _ustte: Node2D              # trenin önündeki her şey
var _akis := 0.0
var _yagis := 0.0
var _duman: Texture2D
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
	_duman = _radyal(Color(1, 1, 1, 1), Color(1, 1, 1, 0), 0.72)
	_manzara = ShaderMaterial.new()
	_manzara.shader = preload("res://scripts/oyun/manzara.gdshader")
	var mz = preload("res://scripts/oyun/manzara.gd").new()
	_arka = _ag_dugum(mz.arka(), _manzara)
	_arka.show_behind_parent = true
	_tren_m = ShaderMaterial.new()
	_tren_m.shader = preload("res://scripts/oyun/tren.gdshader")
	_tren_dugum = Node2D.new()
	_tren_dugum.material = _tren_m
	_tren_dugum.draw.connect(func() -> void:
		if _tren_ag != null:
			_tren_dugum.draw_mesh(_tren_ag, null))
	add_child(_tren_dugum)
	_ustte = Node2D.new()
	add_child(_ustte)
	_ustte.draw.connect(_ust_ciz)
	_on = _ag_dugum(mz.on(), _manzara)
	_isik = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_isik.material = m
	add_child(_isik)
	_isik.draw.connect(_isik_ciz)

func _ag_dugum(ag: ArrayMesh, m: Material) -> Node2D:
	var n := Node2D.new()
	n.material = m
	n.draw.connect(func() -> void: n.draw_mesh(ag, null))
	add_child(n)
	return n

func _radyal(ic: Color, dis: Color, dolgun := 0.35) -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, ic)
	g.set_color(1, dis)
	g.add_point(0.35, Color(ic, dolgun))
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
	_tren_imza = []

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
	_akis += hiz * olcek * 0.7 * delta
	_yagis += delta
	_manzara_guncelle(ek)
	_tren_guncelle()
	_ustte.queue_redraw()
	queue_redraw()
	_isik.queue_redraw()

func _manzara_guncelle(ek: Vector2) -> void:
	var g := _gok_renk()
	var m := _manzara
	m.set_shader_parameter("ekran", ek)
	m.set_shader_parameter("zy", zemin_y)
	m.set_shader_parameter("ol", olcek)
	m.set_shader_parameter("kay", d.yol)
	m.set_shader_parameter("zaman", d.zaman)
	m.set_shader_parameter("akis", _akis)
	m.set_shader_parameter("yagis", _yagis)
	m.set_shader_parameter("gok_ust", g[0])
	m.set_shader_parameter("gok_alt", g[1])
	m.set_shader_parameter("cam", 0.0 if cam_kapali else 1.0)
	m.set_shader_parameter("tipi", 1.0 if d.hat == "tipi" and d.durum == "yol" else 0.0)
	var t := [1e6, 1e6, 1e6, 1e6]            # tünelde kar yağmaz
	var n := 0
	for q in d.tuneller:
		var x1: float = ox + (float(q["bas"]) - d.yol) * olcek
		var x2: float = ox + (float(q["son"]) - d.yol) * olcek
		if x2 > 0.0 and x1 < ek.x and n < 4:
			t[n] = x1
			t[n + 1] = x2
			n += 2
	m.set_shader_parameter("tunel", Vector4(t[0], t[1], t[2], t[3]))
	m.set_shader_parameter("tunel_y", zemin_y - (S.CATI + S.TUNEL_TAVAN) * olcek)

func _tren_guncelle() -> void:
	var im := [d.loko, d.boya, d.vagonlar.size(), d.arka()]
	for v in d.vagonlar:
		var oran: float = float(v["can"]) / float(v["can_max"])
		im.append_array([v["tur"], ceil(float(v["yolcu"]) / 1.5), oran < 0.6, oran < 0.3])
	if im != _tren_imza:
		_tren_imza = im
		_tren_ag = TrenAg.new().kur(d)
		_tren_dugum.queue_redraw()
	_tren_dugum.position = E(0.0, 0.0)
	_tren_dugum.scale = Vector2.ONE * (olcek / TrenAg.B)
	_tren_m.set_shader_parameter("don", fmod(d.yol / 0.48, TAU))
	_tren_m.set_shader_parameter("dy", _sallanti() * TrenAg.B)

# --- çizim ---
func _gok_renk() -> Array:
	var s: float = clampf((d.zorluk() - 3.2) / 1.6 + safak_ek, 0.0, 1.0) if d else 0.0
	return [P.GOK_UST.lerp(P.SAFAK_UST, s), P.GOK_ALT.lerp(P.SAFAK_ALT, s)]

func _draw() -> void:
	if d == null:
		return
	_k = Kayit.new(self)               # hepsi tek çizimde toplanır (bkz. kayit.gd)
	var ek := get_viewport_rect().size
	var kay: float = d.yol
	_istasyonlar()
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
	_k.bas(self)

## Trenin önünde kalanlar.
func _ust_ciz() -> void:
	if d == null:
		return
	_k = Kayit.new(_ustte)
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
	_k.bas(_ustte)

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
	_k.bas(self)
	for b in _buhar:
		var y := float(b["t"]) / 3.0
		var a := clampf(1.0 - y, 0.0, 1.0)
		var r := float(b["r"]) * olcek * 1.25
		var renk: Color = P.BUHAR.lerp(P.FENER, 0.3 * maxf(0.0, 1.0 - y * 5.0) * d.basinc)
		if d.duman != "":
			renk = P.KUTUP[0].lerp(P.KUTUP[1], 0.5 + 0.5 * sin(float(b["t"]) * 2.4 - d.zaman * 0.8))
		draw_texture_rect(_duman, Rect2(E(float(b["x"]), float(b["y"])) - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(renk, a * 0.7))

func _sallanti() -> float:
	return sin(d.yol * 1.9) * 0.04 + sin(d.yol * 0.7) * 0.03 if d.hiz > 0.5 else 0.0

## Trenin gövdesi kalıcı ağda; burada yalnız değişen parçalar var: ateş, far, taret namlusu, can çubukları.
func _tren() -> void:
	var dy := _sallanti()
	for i in d.vagonlar.size():
		var v: Dictionary = d.vagonlar[i]
		var b: float = d.vagon_bas(i)
		if v["tur"] == "taret":
			var c := E(b - S.VAGON_BOY * 0.5, S.CATI + 0.5 + dy)
			var ang: float = _taret_yon.get(i, PI)
			_k.draw_line(c, c + Vector2(cos(ang), -sin(ang)) * olcek * 1.3, P.TREN_SIYAH, maxf(3.0, olcek * 0.22))
		_can_cubugu(b - S.VAGON_BOY, b, float(v["can"]) / float(v["can_max"]), dy)
	var ates: float = 0.55 + 0.45 * d.basinc
	var renk: Color = P.PENCERE.lerp(P.FENER, 0.5) * Color(ates, ates, ates, 1)
	_k.draw_rect(Rect2(E(-7.2, 2.7 + dy), Vector2(1.6 * olcek, 1.0 * olcek)), renk)
	_k.draw_rect(Rect2(E(-6.44, 2.7 + dy), Vector2(0.08 * olcek, 1.0 * olcek)), P.TREN_KOYU)
	_k.draw_circle(E(-0.2, 2.5 + dy), olcek * 0.38, P.TREN_SIYAH)
	_k.draw_circle(E(-0.2, 2.5 + dy), olcek * 0.3, P.METAL.lerp(P.FENER.lightened(0.35), fener))            # far
	_can_cubugu(-S.LOKO_BOY, 0.0, d.loko_can / d.loko_can_max, dy)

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
	var koni := olcek * 16.0
	var sar := Color(P.FENER, 0.34 * fener)
	var bos := Color(P.FENER, 0.0)
	for q in [[-0.24, 0.0], [0.0, 0.28]]:                  # ortası parlak, kenarı ve ucu sönük
		_isik.draw_polygon(PackedVector2Array([far, far + Vector2(koni, koni * float(q[0])), far + Vector2(koni, koni * float(q[1]))]),
			PackedColorArray([sar, bos, bos]))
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
