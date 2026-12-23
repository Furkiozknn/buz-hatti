extends RefCounted
## Manzara ağları: her köşe yalnız türünü ve sırasını bilir, yerini manzara.gdshader hesaplar. Bir kez kurulur.

enum { GOK, YILDIZ, AY, DAG_UZAK, DAG, CAM, CAM_ON, KAR, TRAVERS, RAY, TIPI, TANE }
const DORT := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
const ORTA := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]

var _v := PackedVector2Array()
var _u := PackedVector2Array()
var _r := PackedColorArray()


func _koy(tur: int, sira: float, k: Array, kar := 0.0) -> void:
	for p: Vector2 in k:
		_v.append(p)
		_u.append(Vector2(tur, sira))
		_r.append(Color(kar, 0, 0))


func _dag(tur: int) -> void:
	for i in 128:
		var a := i / 128.0
		var b := (i + 1) / 128.0
		_koy(tur, 0, [Vector2(a, 0), Vector2(b, 0), Vector2(b, 1), Vector2(a, 0), Vector2(b, 1), Vector2(a, 1)])


func _cam(tur: int, n: int) -> void:
	for i in range(-1, n):
		for k in 3:
			var g := 1.0 - k * 0.22
			var y := k * 0.28
			var t := 0.45 + k * 0.28
			_koy(tur, i, [Vector2(-g, y), Vector2(0, y), Vector2(0, t), Vector2(0, y), Vector2(g, y), Vector2(0, t)])
			var c := lerpf(y, t, 0.62)                    # dal ucundaki kar
			_koy(tur, i, [Vector2(-g * 0.38, c), Vector2(g * 0.3, c + 0.03), Vector2(0, t)], 1.0)


func _ag() -> ArrayMesh:
	var m := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_TEX_UV] = _u
	a[Mesh.ARRAY_COLOR] = _r
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(-1e5, -1e5, -1), Vector3(2e5, 2e5, 2))
	_v = PackedVector2Array()
	_u = PackedVector2Array()
	_r = PackedColorArray()
	return m


func arka() -> ArrayMesh:
	_koy(GOK, 0, DORT)
	for i in 60:
		_koy(YILDIZ, i, DORT)
	_koy(AY, 0, ORTA)
	_dag(DAG_UZAK)
	_dag(DAG)
	_cam(CAM, 84)
	_koy(KAR, 0, DORT)
	for i in 150:
		_koy(TRAVERS, i, DORT)
	_koy(RAY, 0, DORT)
	return _ag()


func on() -> ArrayMesh:
	_cam(CAM_ON, 30)
	_koy(TIPI, 0, DORT)
	for i in 150:
		_koy(TANE, i, ORTA)
	return _ag()
