extends "res://scripts/oyun/kayit.gd"
## Trenin değişmeyen gövdesi tek ağdır: yalnız vagon dizilişi, dolu pencere ya da hasar değişince yeniden kurulur.
## Ölçü metre * B, y aşağı; sahne bunu olcek / B ile çizer.

const S = preload("res://scripts/sim/sabit.gd")
const P = preload("res://scripts/oyun/palet.gd")
const B := 32.0
var u := PackedVector2Array()


func _n(x: float, y: float) -> Vector2:
	return Vector2(x, -y) * B


## Sol üst köşesi (x, y) olan w x h metre kutu; üstten alta renk geçişi.
func kutu(x: float, y: float, w: float, h: float, ust: Color, alt = null) -> void:
	var a: Color = ust if alt == null else alt
	var p := _n(x, y)
	var q := p + Vector2(w, h) * B
	v.append_array(PackedVector2Array([p, Vector2(q.x, p.y), q, p, q, Vector2(p.x, q.y)]))
	r.append_array(PackedColorArray([ust, ust, a, ust, a, a]))


func cokgen(k: Array, renk: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in k:
		p.append(_n(q.x, q.y))
	draw_colored_polygon(p, renk)


func cizgi(k: Array, renk: Color, kalin: float) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in k:
		p.append(_n(q.x, q.y))
	draw_polyline(p, renk, kalin * B, true)


func top(x: float, y: float, yc: float, renk: Color) -> void:
	daire(_n(x, y), yc * B, renk)


func _govde(x: float, y: float, w: float, h: float, renk: Color) -> void:
	kutu(x, y, w, h * 0.3, renk.lightened(0.16), renk.lightened(0.03))
	kutu(x, y - h * 0.3, w, h * 0.7, renk.lightened(0.03), renk.darkened(0.34))


## Karlı çatı: koyu saçak, üstünde pürüzlü kar.
func _cati(x: float, w: float, y: float) -> void:
	kutu(x, y, w, 0.27, P.TREN_SIYAH.lightened(0.1), P.TREN_SIYAH)
	var ust := []
	var n := int(w / 0.5)
	for i in n + 1:
		var h := 0.13 + 0.05 * sin(i * 1.7 + x) + 0.03 * sin(i * 3.1)
		if i == 0 or i == n:
			h = 0.02
		ust.append(Vector2(x + w * i / n, y + h))
	for i in n:
		var a: Vector2 = ust[i]
		var b: Vector2 = ust[i + 1]
		v.append_array(PackedVector2Array([_n(a.x, a.y), _n(b.x, b.y), _n(b.x, y - 0.05), _n(a.x, a.y), _n(b.x, y - 0.05), _n(a.x, y - 0.05)]))
		var k1 := P.KAR
		var k2 := P.KAR_GOLGE.darkened(0.12)
		r.append_array(PackedColorArray([k1, k1, k2, k1, k2, k2]))
		if i % 3 == 1:                                    # buz sarkıtı
			draw_primitive(PackedVector2Array([_n(a.x, y - 0.26), _n(a.x + 0.1, y - 0.26), _n(a.x + 0.05, y - 0.42 - 0.08 * sin(i * 2.3))]),
				PackedColorArray([Color(P.KAR, 0.8), Color(P.KAR, 0.8), Color(P.KAR, 0.35)]), PackedVector2Array())


func _pencere(x: float, y: float, w: float, h: float, dolu: bool, cerceve: Color) -> void:
	kutu(x - 0.08, y + 0.08, w + 0.16, h + 0.16, cerceve.darkened(0.45))
	if dolu:
		kutu(x, y, w, h, P.PENCERE.lightened(0.18), P.PENCERE.darkened(0.12))
	else:
		kutu(x, y, w, h, Color("#2a3042"), Color("#1a1d2a"))
		draw_primitive(PackedVector2Array([_n(x + w * 0.15, y), _n(x + w * 0.45, y), _n(x + w * 0.1, y - h)]),
			PackedColorArray([Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.02)]), PackedVector2Array())


func _percin(x: float, son: float, y: float, renk: Color, ara := 0.55) -> void:
	while x <= son:
		kutu(x, y, 0.07, 0.07, renk.lightened(0.3), renk.darkened(0.2))
		x += ara


func _teker(bas: float, son: float) -> void:
	var yc := 0.48 * B
	var x := bas
	while x <= son + 0.01:
		var c := _n(x, 0.48)
		_uv()
		var n0 := v.size()
		daire(c, yc, P.TREN_SIYAH)
		draw_arc(c, yc * 0.8, 0, TAU, 17, P.METAL, 2.0, true)
		for k in 6:
			draw_line(c, c + Vector2.from_angle(k * TAU / 6.0) * yc * 0.8, P.METAL.darkened(0.15), 1.7)
		draw_circle(c, yc * 0.2, P.METAL_ACIK)
		for i in range(n0, v.size()):
			u.append(v[i] - c + Vector2(100, 0))
		x += 1.4


func _uv() -> void:
	u.resize(v.size())


func kur(d) -> ArrayMesh:
	# kardaki gölge
	var ar: float = d.arka()
	var gl := Color(0.10, 0.14, 0.24, 0.5)
	var yok := Color(gl, 0.0)
	kutu(ar, 0.02, -ar + 0.4, 0.5, gl, yok)
	draw_primitive(PackedVector2Array([_n(ar, 0.02), _n(ar, -0.48), _n(ar - 0.7, 0.02)]), PackedColorArray([gl, yok, yok]), PackedVector2Array())
	draw_primitive(PackedVector2Array([_n(0.4, 0.02), _n(0.4, -0.48), _n(1.1, 0.02)]), PackedColorArray([gl, yok, yok]), PackedVector2Array())
	for i in d.vagonlar.size():
		_vagon(d, i)
	_loko(d)
	_uv()
	var m := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = r
	a[Mesh.ARRAY_TEX_UV] = u
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _alt(x: float, w: float) -> void:                 # şasi
	kutu(x, 0.98, w, 0.3, P.TREN_SIYAH.lightened(0.12), P.TREN_SIYAH.darkened(0.3))


func _loko(d) -> void:
	var ar := -S.LOKO_BOY
	var boya: Array = P.BOYA.get(d.boya, P.LOKO[d.loko])
	var renk: Color = boya[0]
	var serit: Color = boya[1]
	_teker(ar + 1.0, -0.6)
	_alt(ar, S.LOKO_BOY - 0.4)
	_govde(ar, S.CATI, 3.5, S.CATI - 0.9, renk)
	kutu(ar, 1.35, 3.5, 0.1, serit.lightened(0.25), serit)
	_percin(ar + 0.15, -4.7, 1.18, renk, 0.42)
	_cati(ar - 0.2, 3.9, S.CATI + 0.3)
	kutu(-7.32, 2.82, 1.84, 1.24, renk.darkened(0.5))
	# kazan: silindir gibi ışıklı
	var kara := P.TREN_SIYAH
	kutu(-4.5, 2.9, 4.1, 0.5, kara.lightened(0.10), kara.lightened(0.24))
	kutu(-4.5, 2.4, 4.1, 1.4, kara.lightened(0.24), kara.darkened(0.35))
	kutu(-4.5, 2.6, 4.1, 0.25, serit.lightened(0.18), serit.darkened(0.12))
	for x in [-3.6, -2.3, -1.0]:
		kutu(x, 2.9, 0.09, 1.9, P.METAL.lightened(0.1), P.METAL.darkened(0.45))
	kutu(-1.6, 4.4, 0.8, 1.5, kara.lightened(0.14), kara)                      # baca
	kutu(-1.42, 4.4, 0.16, 1.5, Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.02))
	kutu(-1.8, 4.6, 1.2, 0.3, P.TREN_KOYU.lightened(0.15), P.TREN_KOYU.darkened(0.2))
	top(-3.0, 3.0, 0.45, P.TREN_KOYU)                                          # dom
	top(-3.12, 3.16, 0.16, Color(1, 1, 1, 0.14))
	match d.loko:
		"ruzgar":   # sivri burun
			cokgen([Vector2(-0.4, 2.9), Vector2(0.7, 1.9), Vector2(-0.4, 1.0)], renk)
			cokgen([Vector2(-0.4, 2.9), Vector2(0.7, 1.9), Vector2(-0.4, 2.2)], renk.lightened(0.14))
		"kale":     # perçinli çelik levha
			_govde(-4.3, 2.3, 3.8, 1.2, renk.darkened(0.2))
			_percin(-4.1, -0.8, 2.15, serit, 0.42)
			_percin(-4.1, -0.8, 1.3, serit, 0.42)
		"simsek":   # kabinde yıldırım
			cokgen([Vector2(-5.1, 2.7), Vector2(-5.5, 1.8), Vector2(-5.15, 1.8), Vector2(-5.4, 1.1), Vector2(-4.7, 2.0), Vector2(-5.05, 2.0), Vector2(-4.8, 2.7)], P.PENCERE)
	cokgen([Vector2(-0.4, 1.0), Vector2(0.6, 0.2), Vector2(-0.4, 0.2)], P.METAL)                 # mahmuz
	for k in 3:
		cizgi([Vector2(-0.35 + k * 0.25, 0.92 - k * 0.2), Vector2(-0.35 + k * 0.25, 0.22)], P.METAL.darkened(0.4), 0.05)
	cizgi([Vector2(-4.5, S.CATI), Vector2(-0.6, S.CATI)], P.METAL, 0.07)                         # korkuluk
	for x in [-4.4, -2.2, -0.7]:
		cizgi([Vector2(x, S.CATI), Vector2(x, 2.88)], P.METAL.darkened(0.2), 0.05)


func _vagon(d, i: int) -> void:
	var w: Dictionary = d.vagonlar[i]
	var b: float = d.vagon_bas(i)
	var a := b - S.VAGON_BOY
	_teker(a + 0.9, a + 2.3)
	_teker(b - 2.3, b - 0.9)
	kutu(b, 1.27, S.ARALIK, 0.14, P.METAL, P.TREN_SIYAH)                       # kuplör
	_alt(a, S.VAGON_BOY)
	var tur: String = w["tur"]
	var govde: Color = P.TREN if tur == "yolcu" else (P.METAL if tur == "taret" else P.METAL.darkened(0.35))
	var oran: float = float(w["can"]) / float(w["can_max"])
	_govde(a, S.CATI, S.VAGON_BOY, S.CATI - 0.9, govde)
	kutu(a, S.CATI, 0.12, 2.4, govde.darkened(0.45))
	kutu(b - 0.12, S.CATI, 0.12, 2.4, govde.darkened(0.45))
	match tur:
		"yolcu":
			kutu(a, 1.5, S.VAGON_BOY, 0.09, Color("#d9a441"), Color("#8f6524"))
			_percin(a + 0.25, b - 0.2, 1.3, govde)
			for k in 4:
				var wx := a + 0.6 + k * 1.6
				var dolu := k < int(ceil(float(w["yolcu"]) / 1.5))
				_pencere(wx, 2.9, 1.1, 1.0, dolu, govde)
				if dolu:
					top(wx + 0.55, 2.27, 0.2, P.TREN_KOYU)
					kutu(wx + 0.26, 2.13, 0.58, 0.23, P.TREN_KOYU)
				kutu(wx + 0.52, 2.9, 0.06, 1.0, govde.darkened(0.4))
		"taret":
			kutu(a + 0.5, 2.6, 6.0, 0.35, P.TREN_SIYAH, Color("#10131c"))
			_percin(a + 0.25, b - 0.2, 3.05, govde)
			_percin(a + 0.25, b - 0.2, 1.3, govde)
			for k in 7:                                    # uyarı şeridi
				cokgen([Vector2(a + 0.5 + k * 0.9, 1.9), Vector2(a + 0.95 + k * 0.9, 1.9), Vector2(a + 0.7 + k * 0.9, 1.6), Vector2(a + 0.25 + k * 0.9, 1.6)], Color("#c8932b"))
		"zirh":
			for k in 3:
				kutu(a + 0.3 + k * 2.2, 2.5, 2.0, 1.4, Color(1, 1, 1, 0.07), Color(0, 0, 0, 0.2))
			for s in 2:
				_percin(a + 0.4, b - 0.3, 1.75 + s * 1.05, P.METAL_ACIK, 0.5)
			kutu(a + 1.0, 2.75, 5.0, 0.18, P.PENCERE.lightened(0.1), P.PENCERE)
	_cati(a - 0.15, S.VAGON_BOY + 0.3, S.CATI + 0.2)
	if tur == "taret":
		top(b - S.VAGON_BOY * 0.5, S.CATI + 0.5, 0.55, P.METAL_ACIK.darkened(0.15))
		top(b - S.VAGON_BOY * 0.5 - 0.12, S.CATI + 0.65, 0.26, P.METAL_ACIK.lightened(0.15))
	if oran < 0.6:
		cizgi([Vector2(a + 1.5, 3.0), Vector2(a + 2.1, 2.3), Vector2(a + 1.7, 1.6)], Color(P.TREN_SIYAH, 0.9), 0.1)
		cizgi([Vector2(a + 2.1, 2.3), Vector2(a + 2.7, 2.1)], Color(P.TREN_SIYAH, 0.9), 0.07)
	if oran < 0.3:
		cizgi([Vector2(b - 1.8, 3.1), Vector2(b - 2.6, 2.4), Vector2(b - 2.1, 1.4)], Color(P.TREN_SIYAH, 0.9), 0.1)
		cizgi([Vector2(b - 2.6, 2.4), Vector2(b - 3.2, 2.0)], Color(P.TREN_SIYAH, 0.9), 0.07)
