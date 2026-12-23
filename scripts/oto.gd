extends Node
## Otomatik tur: godot --path . -- --oto=ekran | perf | yayin
## Oyun botlarla oynanır; ekran görüntüleri araclar/ekran, yayın görselleri yayin-gorsel klasörüne yazılır.

const S = preload("res://scripts/sim/sabit.gd")
const P = preload("res://scripts/oyun/palet.gd")
const Bot = preload("res://scripts/bot.gd")

var ana
var senaryo := "ekran"
var _kareler: Array = []
var _olc := false

func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://araclar/ekran"))
	_calis.call_deferred()

func _process(delta: float) -> void:
	if _olc:
		_kareler.append(delta)

func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn).timeout

func _goruntu(ad: String, klasor := "araclar/ekran") -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [klasor, ad]))
	print("OTO: goruntu ", ad, " ", img.get_size())

func _oyun(n: int, profil := "yayinci", tohum := 11) -> void:
	ana.yeni_oyun(n, tohum)
	ana.botlar = [Bot.new(0, profil, "makinist" if n == 2 else "tek", tohum)]
	if n == 2:
		ana.botlar.append(Bot.new(1, profil, "nisanci", tohum))

func _olcum(ad: String) -> void:
	var s := _kareler.duplicate()
	s.sort()
	var ort := 0.0
	for k in s:
		ort += k
	ort /= maxf(s.size(), 1)
	var p95: float = s[int(s.size() * 0.95)] if s.size() > 0 else 0.0
	var en: float = s[-1] if s.size() > 0 else 0.0
	print("OTO: %s kare %d, ort %.1f ms (%.0f FPS), %%95 %.1f ms, en kotu %.1f ms, bellek %d MB, zombi %d" % [ad, s.size(), ort * 1000.0,
		1.0 / maxf(ort, 0.0001), p95 * 1000.0, en * 1000.0, int(OS.get_static_memory_usage() / 1048576), ana.dunya.zombiler.size()])

func _calis() -> void:
	await _bekle(1.0)
	match senaryo:
		"ekran":
			await _ekran()
		"perf":
			await _perf()
		"loko":
			await _lokolar()
		"yayin":
			await _yayin()
		"market":
			await _market()
	print("OTO: bitti")
	get_tree().quit()

func _ekran() -> void:
	await _bekle(2.0)
	await _goruntu("01_menu")
	_oyun(1)
	await _bekle(5.0)
	await _goruntu("02_yol")
	_kareler.clear()
	_olc = true
	await _bekle(25.0)
	_olc = false
	_olcum("yol 25 sn")
	await _goruntu("03_yol_ileri")
	# istasyona yaklaştır
	ana.dunya.yol = S.ISTASYONLAR[0] - 120.0
	ana.dunya.hurda = 40
	while ana.dunya.durum == "yol":
		await get_tree().process_frame
	ana.botlar = []
	await _bekle(1.5)
	await _goruntu("04_istasyon")
	# şafak (son ayak)
	_oyun(1, "yayinci", 4)
	ana.dunya.ayak = 4
	ana.dunya.yol = 5800.0
	ana.dunya.vagonlar.append({"tur": "taret", "can": 90.0, "can_max": 90.0, "yolcu": 1})
	ana.dunya.vagonlar.append({"tur": "zirh", "can": 120.0, "can_max": 190.0, "yolcu": 2})
	await _bekle(8.0)
	await _goruntu("05_safak")
	_oyun(2)
	await _bekle(10.0)
	await _goruntu("06_iki_kisi")
	get_window().size = Vector2i(960, 540)
	await _bekle(2.0)
	await _goruntu("07_960x540")
	# yan yana iki ipucu ve "yerde" yazısı (960x540)
	var oy: Array = ana.dunya.oyuncular
	oy[0]["x"] = -7.0
	oy[1]["x"] = -5.6
	await _bekle(0.05)
	await _goruntu("07b_ipucu_iki")
	oy[1]["durum"] = "yerde"
	oy[0]["x"] = float(oy[1]["x"]) - 0.6
	await _bekle(0.05)
	await _goruntu("07c_yerde")
	oy[1]["durum"] = "ayakta"
	get_window().size = Vector2i(1280, 720)
	await _bekle(1.0)
	ana.dunya.loko_can = 0.0
	await _bekle(1.0)
	await _goruntu("08_sonuc")

## Market: --oto=market [--dil=en]; 1280x720 ve 960x540, iki sekme, menü, sonuç.
func _market() -> void:
	ana.kayit.merge({"top_yol": 27600.0, "top_oldurulen": 628, "zafer": 1, "en_iyi_yolcu": 18, "en_uzak": 6800.0}, true)
	ana.kayit["market"].merge({"para": 64, "gor": 3, "al": {"sandik": 2, "kemer": 1, "boya_gece": 1, "boya_kutup": 1, "duman_kutup": 1}, "sec": {"boya": "boya_kutup", "duman": "duman_kutup"}}, true)
	ana._vitrin()
	ana.ana_menu()
	await _bekle(1.0)
	await _goruntu("market_menu")
	for b in [Vector2i(1280, 720), Vector2i(960, 540)]:
		get_window().size = b
		for s in 2:
			ana.arayuz.visible = false
			ana.market.ac(s)
			await _bekle(0.6)
			await _goruntu("market_%d_%d" % [b.x, s])
			ana.market.kapat()
	_oyun(1)
	await _bekle(4.0)
	await _goruntu("market_oyun")
	ana.dunya.loko_can = 0.0
	await _bekle(1.0)
	await _goruntu("market_sonuc")

## Lokomotif açılımı: menü, dört görünüş, yeni lokomotif sonucu.
func _lokolar() -> void:
	ana.kayit.merge({"top_yol": 2300.0, "top_oldurulen": 0, "zafer": 0, "loko": "kizil"}, true)
	ana.ana_menu()
	await _bekle(0.5)
	await _goruntu("loko_menu_kilitli")
	ana.kayit.merge({"top_yol": 9000.0, "top_oldurulen": 149, "zafer": 1}, true)
	for ad in S.LOKO_SIRA:
		if ad == "kale":
			continue
		ana.kayit["loko"] = ad
		_oyun(1)
		await _bekle(4.0)
		await _goruntu("loko_" + ad)
	ana.kayit["loko"] = "kale"
	_oyun(1)
	await _bekle(4.0)
	await _goruntu("loko_kale")
	ana.dunya.istatistik["oldurulen"] = 9
	ana.dunya.loko_can = 0.0
	await _bekle(1.0)
	await _goruntu("loko_sonuc")
	ana._secim("menu")
	await _bekle(0.5)
	ana._secim("loko")
	await _bekle(0.5)
	await _goruntu("loko_menu")

func _perf() -> void:
	_oyun(1, "yayinci", 7)
	ana.dunya.vagonlar.append({"tur": "taret", "can": 90.0, "can_max": 90.0, "yolcu": 1})
	ana.dunya.vagonlar.append({"tur": "yolcu", "can": 100.0, "can_max": 100.0, "yolcu": 6})
	ana.dunya.vagonlar.append({"tur": "zirh", "can": 190.0, "can_max": 190.0, "yolcu": 2})
	ana.dunya.ayak = 3
	ana.dunya.yol = 3800.0
	await _bekle(3.0)
	_kareler.clear()
	_olc = true
	await _bekle(30.0)
	_olc = false
	_olcum("5 vagon, ayak 4, 30 sn")
	var vp := get_viewport().get_viewport_rid()
	print("OTO: islem %.1f ms, cpu cizim %.1f ms, gpu %.1f ms, cizim cagrisi %d" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	for adim in ["buhar", "isik", "cam"]:
		match adim:
			"buhar":
				ana.sahne.set("buhar_kapali", true)
			"isik":
				ana.sahne._isik.visible = false
			"cam":
				ana.sahne.set("cam_kapali", true)
		_kareler.clear()
		_olc = true
		await _bekle(6.0)
		_olc = false
		_olcum(adim + " kapali")

func _yayin() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://yayin-gorsel"))
	var w := get_window()
	_oyun(1, "yayinci", 11)
	ana.dunya.vagonlar.append({"tur": "taret", "can": 90.0, "can_max": 90.0, "yolcu": 1})
	ana.arayuz.ipucu_t = 0.0
	await _bekle(10.0)
	await _hareket()
	await _goruntu("ekran-1", "yayin-gorsel")
	ana.dunya.yol = S.ISTASYONLAR[0] - 120.0
	ana.dunya.hurda = 46
	while ana.dunya.durum == "yol":
		await get_tree().process_frame
	ana.botlar = []
	await _bekle(1.5)
	await _goruntu("ekran-2", "yayin-gorsel")
	_oyun(2, "yayinci", 12)
	ana.dunya.ayak = 2
	ana.dunya.yol = 2600.0
	ana.arayuz.ipucu_t = 0.0
	await _bekle(6.0)
	await _hareket()
	await _goruntu("ekran-3", "yayin-gorsel")
	_oyun(1, "yayinci", 4)
	ana.dunya.ayak = 4
	ana.dunya.yol = 5900.0
	ana.dunya.vagonlar.append({"tur": "zirh", "can": 190.0, "can_max": 190.0, "yolcu": 2})
	ana.arayuz.ipucu_t = 0.0
	await _bekle(4.0)
	await _hareket()
	await _goruntu("ekran-4", "yayin-gorsel")
	# afiş, kapak, ikon: oyun sahnesi + başlık (arayüz gizli)
	_oyun(1, "yayinci", 21)
	ana.dunya.vagonlar.append({"tur": "taret", "can": 90.0, "can_max": 90.0, "yolcu": 1})
	ana.dunya.ayak = 1
	ana.dunya.yol = 1500.0
	await _bekle(5.0)
	await _hareket()
	ana.arayuz.hud_acik = false
	ana.arayuz.ipucu_t = 0.0
	ana.arayuz._banner.visible = false
	ana.arayuz._banner_alt.visible = false
	var baslik := _baslik()
	ana.arayuz.kok.add_child(baslik)
	w.size = Vector2i(1280, 640)
	await _bekle(1.0)
	await _goruntu("afis", "yayin-gorsel")
	w.size = Vector2i(630, 500)
	await _bekle(1.0)
	await _goruntu("kapak", "yayin-gorsel")
	baslik.queue_free()
	w.size = Vector2i(512, 512)
	var ikon := Ikon.new()
	ikon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ana.arayuz.kok.add_child(ikon)
	await _bekle(0.6)
	await _goruntu("ikon", "yayin-gorsel")
	w.size = Vector2i(1280, 720)

## Çekimden önce sürü dalgası: basınç düşer, zombiler yetişip tırmanır.
func _hareket() -> void:
	ana.dunya._dalga_t = 0.0
	ana.dunya.basinc = 0.15
	ana.dunya.hiz = 4.0
	for i in 4:
		ana.dunya._zombi_ekle("yuruyen", ana.dunya.arka() + 3.0 + i * 5.0, "tirman", 0.0)
	await _bekle(4.5)

func _baslik() -> Control:
	var k := VBoxContainer.new()
	k.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	k.offset_top = 24
	k.offset_bottom = 260
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Segoe UI", "Arial"])
	f.font_weight = 900
	var l := Label.new()
	l.text = "BUZ HATTI"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", 96)
	l.add_theme_color_override("font_color", P.FENER)
	l.add_theme_constant_override("outline_size", 16)
	l.add_theme_color_override("font_outline_color", P.TREN_KOYU.darkened(0.4))
	k.add_child(l)
	var a := Label.new()
	a.text = "Treni besle, vagonları savun — arkadaşınla aynı klavyede"
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	a.add_theme_font_override("font", f)
	a.add_theme_font_size_override("font_size", 28)
	a.add_theme_color_override("font_color", P.YAZI)
	a.add_theme_constant_override("outline_size", 9)
	a.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06))
	k.add_child(a)
	return k

class Ikon extends Control:
	func _draw() -> void:
		var s := size
		var P2 = preload("res://scripts/oyun/palet.gd")
		draw_rect(Rect2(Vector2.ZERO, s), P2.GOK_UST)
		draw_circle(Vector2(s.x * 0.72, s.y * 0.26), s.x * 0.12, P2.AY)
		draw_rect(Rect2(0, s.y * 0.74, s.x, s.y * 0.26), P2.KAR)
		# lokomotif silueti
		var u := s.x / 10.0
		var y0 := s.y * 0.74
		draw_rect(Rect2(u * 1.0, y0 - u * 3.6, u * 2.6, u * 3.0), P2.TREN)
		draw_rect(Rect2(u * 3.6, y0 - u * 2.6, u * 4.4, u * 2.0), P2.TREN_SIYAH)
		draw_rect(Rect2(u * 3.6, y0 - u * 2.3, u * 4.4, u * 0.35), P2.TREN)
		draw_rect(Rect2(u * 6.6, y0 - u * 4.2, u * 0.8, u * 1.7), P2.TREN_SIYAH)
		draw_rect(Rect2(u * 1.4, y0 - u * 3.1, u * 1.2, u * 0.9), P2.PENCERE)
		draw_colored_polygon(PackedVector2Array([Vector2(u * 8.0, y0 - u * 0.6), Vector2(u * 9.0, y0), Vector2(u * 8.0, y0)]), P2.METAL)
		for x in [2.0, 4.4, 6.6]:
			draw_circle(Vector2(u * x, y0 - u * 0.1), u * 0.6, P2.TREN_SIYAH)
		draw_circle(Vector2(u * 8.1, y0 - u * 1.6), u * 0.35, P2.FENER)
		for i in 3:
			draw_circle(Vector2(u * (6.2 - i * 1.1), y0 - u * (5.0 + i * 0.7)), u * (0.5 + i * 0.25), Color(P2.BUHAR, 0.7 - i * 0.15))
