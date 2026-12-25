extends CanvasLayer
## Gösterge (basınç saati, hız, kömür, rota, sürü uyarısı), istasyon dükkânı, menüler, olay yazıları.

signal secim(ad: String)

const S = preload("res://scripts/sim/sabit.gd")
const P = preload("res://scripts/oyun/palet.gd")

var d
var sahne
var kok: Control
var hud: Control
var yazi_tipi: SystemFont
var _bolum := {}               # ad → çizim düğümü
var _imza := {}
var _c: Control                 # o an çizilen bölüm
var _suru := [0, 0, 0]          # arkada, yetişen, yapışan
var _menu: PanelContainer
var _menu_kutu: VBoxContainer
var _dukkan: PanelContainer
var _dukkan_dugme := {}
var _kalkis: Button
var _hat_dugme: Array = []
var _hat_baslik: Label
var _izgara: Array = []         # [ürünler, hatlar]: parmakla iki sütun
var _son_menu: Array = []
var parmak := false              # dokunarak oynanıyor: menü düğmeleri ve istasyon satırları büyür, klavye işaretleri kalkar
var _dukkan_imlec := -1        # oyun koluyla gezilen satır (-1: kapalı)
var _dukkan_kapak: Control      # panel yeni açılmışken dokunuşu yutar
var _dukkan_ms := 0
var _dukkan_bilgi: Label
var _dukkan_komur: Label
var _banner: Label
var _banner_alt: Label
var _banner_t := 0.0
var ipucu_t := 0.0              # görünen açılış ipucunun kalan süresi (0: ipucu yok)
var _ipuclari: Array = []       # [metin, onu bitiren olay]
var _ipucu_i := 0
var _ipucu_olan := {}           # bu seferde yapılan işler: ipucu gösterilmeden atlanır
var _secili := 0
var _dugmeler: Array = []

func _ready() -> void:
	layer = 10
	yazi_tipi = SystemFont.new()
	yazi_tipi.font_names = PackedStringArray(["Segoe UI", "Arial", "DejaVu Sans"])
	yazi_tipi.font_weight = 700
	kok = Control.new()
	kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kok)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(hud)
	for ad in ["sol", "rota", "alt", "yazi"]:      # her bölüm yalnız kendi içeriği değişince çizilir
		var c := Control.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.draw.connect(func() -> void:
			_c = c
			if d != null and hud_acik:
				call("_%s_ciz" % ad))
		hud.add_child(c)
		_bolum[ad] = c
	_banner = _etiket("", 46, P.YAZI)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 150
	_banner.offset_bottom = 210
	_banner.add_theme_constant_override("outline_size", 10)
	_banner.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.9))
	kok.add_child(_banner)
	_banner_alt = _etiket("", 22, P.YAZI)
	_banner_alt.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner_alt.offset_top = 210
	_banner_alt.offset_bottom = 244
	_banner_alt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # geniş dükkânın yanında iki satıra iner
	_banner_alt.add_theme_constant_override("outline_size", 7)
	_banner_alt.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.9))
	kok.add_child(_banner_alt)
	_dukkan_kur()
	_menu = PanelContainer.new()
	_menu.add_theme_stylebox_override("panel", _kutu_stil(P.PANEL, P.FENER))
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	kok.add_child(_menu)
	_menu_kutu = VBoxContainer.new()
	_menu_kutu.add_theme_constant_override("separation", 10)
	_menu.add_child(_menu_kutu)
	_menu.visible = false

func _etiket(metin: String, boy: int, renk: Color) -> Label:
	var e := Label.new()
	e.text = metin
	e.add_theme_font_override("font", yazi_tipi)
	e.add_theme_font_size_override("font_size", boy)
	e.add_theme_color_override("font_color", renk)
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e

func _kutu_stil(arka: Color, kenar: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = arka
	s.border_color = kenar
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 18
	s.content_margin_bottom = 18
	return s

func _dugme(metin: String) -> Button:
	var b := Button.new()
	b.text = metin
	b.add_theme_font_override("font", yazi_tipi)
	b.add_theme_font_size_override("font_size", 22)
	b.custom_minimum_size = Vector2(420, 46)
	b.focus_mode = Control.FOCUS_NONE
	for durum in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(8)
		s.content_margin_left = 12
		s.content_margin_right = 12
		match durum:
			"normal": s.bg_color = Color("#1e2a40")
			"hover": s.bg_color = Color("#2c3d5c")
			"pressed": s.bg_color = P.FENER.darkened(0.25)
			"disabled": s.bg_color = Color("#151c2a")
		b.add_theme_stylebox_override(durum, s)
	b.add_theme_color_override("font_color", P.YAZI)
	b.add_theme_color_override("font_disabled_color", Color(P.SOLUK, 0.5))
	b.add_theme_color_override("font_hover_color", P.FENER)
	return b

# --- menüler ---
func menu_goster(baslik: String, alt: String, secenekler: Array, baslik_renk: Color = P.FENER) -> void:
	for c in _menu_kutu.get_children():
		_menu_kutu.remove_child(c)
		c.queue_free()
	_dugmeler.clear()
	_son_menu = [baslik, alt, secenekler, baslik_renk]
	var boy := _menu_boyu(alt, secenekler)
	var b := _etiket(baslik, 52, baslik_renk)
	b.add_theme_constant_override("outline_size", 8)
	b.add_theme_color_override("font_outline_color", P.TREN_KOYU)
	_menu_kutu.add_child(b)
	if alt != "":
		var olcu := _alt_olcu(alt)
		var a := _etiket(alt, olcu.y, P.SOLUK)
		a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		a.custom_minimum_size = Vector2(olcu.x, 0)
		_menu_kutu.add_child(a)
	for s in secenekler:
		var dg := _dugme(s[0])
		dg.custom_minimum_size.y = boy
		if parmak:
			dg.add_theme_font_size_override("font_size", 25)
		var yan: bool = s.size() > 2            # küçük ayarlar aynı satırda yan yana durur
		var ad: String = s[1]
		dg.pressed.connect(func(): secim.emit(ad))
		dg.mouse_entered.connect(func(): _secili = _dugmeler.find(dg); _vurgula())
		if yan:
			var satir: Node = _menu_kutu.get_child(_menu_kutu.get_child_count() - 1)
			if not satir is HBoxContainer:
				satir = HBoxContainer.new()
				satir.add_theme_constant_override("separation", 10)
				_menu_kutu.add_child(satir)
			dg.custom_minimum_size.x = 0
			dg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dg.add_theme_font_size_override("font_size", 19)
			satir.add_child(dg)
		else:
			_menu_kutu.add_child(dg)
		_dugmeler.append(dg)
	_secili = 0
	_vurgula()
	_menu.visible = true
	_ortala()
	_ortala.call_deferred()

func menu_sec(i: int) -> void:
	_secili = clampi(i, 0, _dugmeler.size() - 1)
	_vurgula()

func _ortala() -> void:
	_menu.reset_size()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	if parmak or _menu.size.x > 640.0:
		_menu.position.y = maxf(8.0, minf(_menu.position.y, _menu_alti() - _menu.size.y))

## Dar ekranda menü paneli sağ alttaki dil ve ses düğmelerinin üstünde biter.
func _menu_alti() -> float:
	var ek := get_viewport().get_visible_rect().size
	return ek.y - (8.0 if ek.x > 1480.0 else 112.0)

## Elde tutulan geniş ekran (18:9 ve üstü): bir birim yaklaşık yarım dp, yazılar ona göre büyür.
func genis_telefon() -> bool:
	return parmak and get_viewport().get_visible_rect().size.x >= 1400.0

## Menü yazısının genişliği ve punto büyüklüğü. Nasıl oynanır uzun: dar satırla ekrandan taşar.
func _alt_olcu(alt: String) -> Vector2i:
	if alt.length() < 300:
		return Vector2i(560, 19)
	return Vector2i(860, 20 if parmak else 19)

## Parmakla: satır sayısına göre sığan en büyük düğme (en çok 39 dp).
func _menu_boyu(alt: String, secenekler: Array) -> float:
	if not parmak:
		return 46.0
	var satir: int = secenekler.filter(func(s: Array) -> bool: return s.size() < 3).size() + int(secenekler.any(func(s: Array) -> bool: return s.size() > 2))
	var alt_h := 0.0
	if alt != "":
		var olcu := _alt_olcu(alt)
		alt_h = yazi_tipi.get_multiline_string_size(tr(alt), HORIZONTAL_ALIGNMENT_CENTER, olcu.x, olcu.y).y
		alt_h += 10.0 + 3.0 * alt_h / yazi_tipi.get_height(olcu.y)      # etiketin satır arası 3
	return clampf((_menu_alti() - 8.0 - 36.0 - 82.0 - alt_h) / satir - 10.0, 46.0, 78.0)

## Dokunma ya da klavye: açık menü yeni boyla yeniden kurulur, istasyon paneli yeniden dizilir.
func parmak_sec(p: bool) -> void:
	if p == parmak:
		return
	parmak = p
	_banner_alt.add_theme_font_size_override("font_size", 27 if p else 22)
	_dukkan_duzen()
	if _menu.visible:
		var s := _secili
		menu_goster.callv(_son_menu)
		menu_sec(s)

func menu_gizle() -> void:
	_menu.visible = false

func menu_acik() -> bool:
	return _menu.visible

func _vurgula() -> void:
	for i in _dugmeler.size():
		var b: Button = _dugmeler[i]
		b.add_theme_color_override("font_color", P.FENER if i == _secili else P.YAZI)

## Klavyeyle menü gezme: yukarı/aşağı + Enter.
func menu_tus(k: Key) -> void:
	if not _menu.visible or _dugmeler.is_empty():
		return
	if k == KEY_UP or k == KEY_W:
		_secili = (_secili - 1 + _dugmeler.size()) % _dugmeler.size()
	elif k == KEY_DOWN or k == KEY_S:
		_secili = (_secili + 1) % _dugmeler.size()
	elif k == KEY_ENTER or k == KEY_SPACE or k == KEY_KP_ENTER:
		(_dugmeler[_secili] as Button).pressed.emit()
	_vurgula()

# --- dükkân ---
const DUKKAN_SIRA := ["tamir", "mermi", "komur", "ilk_yardim", "vagon_yolcu", "vagon_taret", "vagon_zirh"]

func _dukkan_kur() -> void:
	_dukkan = PanelContainer.new()
	_dukkan.add_theme_stylebox_override("panel", _kutu_stil(P.PANEL, P.FENER))
	_dukkan.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_dukkan.offset_left = -500
	_dukkan.offset_right = -20
	_dukkan.offset_top = -244
	_dukkan.offset_bottom = 268
	kok.add_child(_dukkan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	_dukkan.add_child(v)
	var bas := _etiket("İSTASYON", 30, P.FENER)
	v.add_child(bas)
	_dukkan_bilgi = _etiket("", 17, P.SOLUK)
	_dukkan_bilgi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_dukkan_bilgi)
	_dukkan_komur = _etiket("", 16, P.SOLUK)
	v.add_child(_dukkan_komur)
	for i in 2:
		var g := GridContainer.new()
		g.add_theme_constant_override("h_separation", 8)
		_izgara.append(g)
	v.add_child(_izgara[0])
	for i in DUKKAN_SIRA.size():
		var ne: String = DUKKAN_SIRA[i]
		var b := _dugme("")
		b.custom_minimum_size = Vector2(430, 34)
		b.add_theme_font_size_override("font_size", 18)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func(): secim.emit("satin:" + ne))
		_izgara[0].add_child(b)
		_dukkan_dugme[ne] = b
	_hat_baslik = _etiket("Hat seç (ödülü varınca verilir)", 17, P.SOLUK)
	v.add_child(_hat_baslik)
	v.add_child(_izgara[1])
	for i in 2:
		var hb := _dugme("")
		hb.custom_minimum_size = Vector2(430, 34)
		hb.add_theme_font_size_override("font_size", 16)
		hb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		hb.clip_text = true
		hb.pressed.connect(func(): secim.emit("hat:%d" % i))
		_cerceveli(hb)
		_izgara[1].add_child(hb)
		_hat_dugme.append(hb)
	_kalkis = _dugme("Boşluk: Yola çık")
	_kalkis.custom_minimum_size = Vector2(430, 46)
	_kalkis.pressed.connect(func(): secim.emit("kalkis"))
	_cerceveli(_kalkis)
	v.add_child(_kalkis)
	_dukkan_kapak = Control.new()
	_dukkan_kapak.mouse_filter = Control.MOUSE_FILTER_STOP
	_dukkan.add_child(_dukkan_kapak)
	_dukkan.visible = false
	_dukkan_duzen()

## Düğmenin iki hâli "stil" içinde durur: [düz, çerçeveli].
func _cerceveli(b: Button) -> void:
	var sade: StyleBoxFlat = b.get_theme_stylebox("normal")
	var cizgili: StyleBoxFlat = sade.duplicate()
	cizgili.border_color = P.FENER
	cizgili.set_border_width_all(2)
	b.set_meta("stil", [sade, cizgili])

## Parmakla: iki sütun, 34 dp satır, rota çizgisinin altından başlar. Klavyeyle: tek sütun, dar satır.
func _dukkan_duzen() -> void:
	for b: Button in _dukkan_dugme.values() + _hat_dugme:
		var hat: bool = b in _hat_dugme
		b.custom_minimum_size = Vector2(322, 68) if parmak else Vector2(430, 34)
		b.clip_text = hat or parmak
		b.add_theme_font_size_override("font_size", (17 if hat else 19) if parmak else (16 if hat else 18))
	_kalkis.custom_minimum_size = Vector2(430, 68 if parmak else 46)
	_kalkis.add_theme_stylebox_override("normal", _kalkis.get_meta("stil")[int(parmak)])      # karın üstünde düz düğme seçilmez
	_dukkan_bilgi.add_theme_font_size_override("font_size", 19 if parmak else 17)
	_dukkan_komur.add_theme_font_size_override("font_size", 19 if parmak else 16)
	_hat_baslik.add_theme_font_size_override("font_size", 18 if parmak else 15)
	for g: GridContainer in _izgara:
		g.columns = 2 if parmak else 1
		g.add_theme_constant_override("v_separation", 7 if parmak else 5)
	_dukkan.anchor_top = 0.0 if parmak else 0.5
	_dukkan.anchor_bottom = _dukkan.anchor_top
	_dukkan.offset_left = -714 if parmak else -500
	_dukkan.offset_right = -14 if parmak else -20
	_dukkan.offset_top = 86 if parmak else -244
	_dukkan.offset_bottom = 600 if parmak else 268

func dukkan_gez(yon: int) -> void:
	_dukkan_imlec = posmod(_dukkan_imlec + yon, DUKKAN_SIRA.size() + 1) if _dukkan_imlec >= 0 else 0

func dukkan_secimi() -> String:
	if _dukkan_imlec >= 0 and _dukkan_imlec < DUKKAN_SIRA.size():
		return "satin:" + DUKKAN_SIRA[_dukkan_imlec]
	return "kalkis" if _dukkan_imlec == DUKKAN_SIRA.size() else "bos"

## Parmakla istasyonda çatıda zombi kaldı: ekran tuşları durur, trenin önünü kapatan panel çatı temizlenince açılır.
func parmak_savas() -> bool:
	return parmak and d != null and d.durum == "istasyon" and not d.cati_temiz()

func _dukkan_guncelle() -> void:
	var savas := parmak_savas()
	var acik: bool = d != null and d.durum == "istasyon" and not _menu.visible and not savas
	if savas and _banner_t <= 0.4:
		olay("", "Önce çatıdaki zombileri temizle", P.KOTU, 1.0)
	if acik and not _dukkan.visible:
		_dukkan_ms = Time.get_ticks_msec()
	_dukkan.visible = acik
	if not acik:
		return
	# Kürek ve Ateş tuşları "Yola çık"ın yerindeydi: basmayı sürdüren parmak alışveriş yapmadan yola çıkmasın.
	var gecen := Time.get_ticks_msec() - _dukkan_ms
	_dukkan_kapak.visible = parmak and gecen < 1000
	_dukkan.modulate.a = 0.4 + 0.6 * gecen / 1000.0 if _dukkan_kapak.visible else 1.0
	_dukkan.get_child(0).get_child(0).text = S.ISTASYON_ADLARI[d.ayak] + " istasyonu"
	_dukkan_bilgi.text = "Hurda: %d  ·  Yolcu %d/%d  ·  Kömür %d/%d" % [d.hurda, d.yolcu_sayisi(), d.koltuk(), d.komur, S.KOMUR_MAX]
	if parmak:                    # sağ üstteki kutu panelin altında kalır
		_dukkan_bilgi.text += "  ·  Mermi %d" % d.mermi
	var gk: int = d.gereken_komur()
	_dukkan_komur.text = "Sıradaki yol yaklaşık %d kömür ister" % gk if d.komur >= gk else "Kömür yetmez: sıradaki yol yaklaşık %d ister" % gk
	_dukkan_komur.add_theme_color_override("font_color", P.SOLUK if d.komur >= gk else P.KOTU)
	for i in DUKKAN_SIRA.size():
		var ne: String = DUKKAN_SIRA[i]
		var b: Button = _dukkan_dugme[ne]
		var f: int = S.DUKKAN[ne]["fiyat"]
		b.text = "%s\n%d hurda" % [S.DUKKAN[ne]["ad"], f] if parmak else "%d  %s  —  %d hurda" % [i + 1, S.DUKKAN[ne]["ad"], f]
		var olmaz: bool = d.hurda < f
		if ne.begins_with("vagon_") and d.vagonlar.size() >= S.MAX_VAGON:
			olmaz = true
		if ne == "komur" and d.komur >= S.KOMUR_MAX:
			olmaz = true
		b.disabled = olmaz
		if _dukkan_imlec == i:
			b.text = "> " + b.text
	for i in _hat_dugme.size():
		var hb: Button = _hat_dugme[i]
		hb.visible = i < d.hat_secenek.size()
		if not hb.visible:
			continue
		var h: Dictionary = S.HAT[d.hat_secenek[i]]
		var bu: bool = i == d.hat_secili
		hb.text = "%s\n%s" % [h["ad"], h["bilgi"]] if parmak else "%s %s: %s" % ["Q  [x]" if bu else "Q  [  ]", h["ad"], h["bilgi"]]
		hb.add_theme_stylebox_override("normal", hb.get_meta("stil")[int(bu and parmak)])
		hb.add_theme_color_override("font_color", P.FENER if bu else P.SOLUK)
	if d.cati_temiz():
		_kalkis.text = "Boşluk: Yola çık (sonraki: %s)" % S.ISTASYON_ADLARI[mini(d.ayak + 1, S.ISTASYONLAR.size() - 1)]
		_kalkis.disabled = false
		if _dukkan_imlec == DUKKAN_SIRA.size():
			_kalkis.text = "> " + _kalkis.text
	else:
		_kalkis.text = "Önce çatıdaki zombileri temizle"
		_kalkis.disabled = true

# --- olay yazısı ---
func olay(metin: String, alt: String = "", renk: Color = P.YAZI, sure: float = 2.2) -> void:
	_banner.text = metin
	_banner_alt.text = alt
	_banner.add_theme_color_override("font_color", renk)
	_banner_t = sure

## İlk sefer ipuçları: her seferinde tek satır. Oyuncu işi yapınca ya da süre dolunca sıradaki gelir.
func ipucu_ver(satirlar: Array) -> void:
	_ipuclari = satirlar
	_ipucu_olan.clear()
	_ipucu_i = -1
	_ipucu_ilerle()

func ipucu_oldu(olay_adi: String) -> void:
	_ipucu_olan[olay_adi] = true
	if ipucu_t > 0.0 and _ipuclari[_ipucu_i][1] == olay_adi:
		ipucu_t = minf(ipucu_t, 0.8)

func _ipucu_ilerle() -> void:
	_ipucu_i += 1
	while _ipucu_i < _ipuclari.size() and _ipucu_olan.has(_ipuclari[_ipucu_i][1]):
		_ipucu_i += 1
	ipucu_t = 9.0 if _ipucu_i < _ipuclari.size() else 0.0

func _process(delta: float) -> void:
	_banner_t -= delta
	var a := 0.0 if _menu.visible else clampf(_banner_t / 0.4, 0.0, 1.0)      # olay yazısı menünün arkasından sızmasın
	_banner.modulate.a = a
	_banner_alt.modulate.a = a
	if ipucu_t > 0.0 and not _menu.visible:
		ipucu_t -= delta
		if ipucu_t <= 0.0:
			_ipucu_ilerle()
	_dukkan_guncelle()
	var sag := -_dukkan.size.x - 40.0 if _dukkan.visible else 0.0
	_banner.offset_right = sag
	_banner_alt.offset_right = sag
	_hud_yenile()

func _hud_yenile() -> void:
	if d == null:
		return
	var ek := hud.size
	var genel := [hud_acik, ek, d.durum, d.get_instance_id(), TranslationServer.get_locale(), parmak, parmak_savas()]
	_suru_say()
	var im := {
		"sol": genel + [int(d.basinc * 90.0), int(d.hiz * 3.6), d.komur, int(d.kutle() * 100.0), d.hurda, d.mermi, d.yolcu_sayisi(), d.koltuk()] + _suru,
		"rota": genel + [int(d.yol / S.ISTASYONLAR[-1] * 520.0), int(d.istasyona_kalan()), d.ayak],
		"alt": genel + [dokunmatik],
		"yazi": genel,
	}
	for t in d.tuneller:
		im["rota"].append(t["bitti"])
	var kayan: bool = ipucu_t > 0.0
	im["yazi"].append_array([kayan, _ipucu_i, _menu.visible])
	for i in d.oyuncular.size():
		var o: Dictionary = d.oyuncular[i]
		im["alt"].append_array([int(o["can"]), o["sarjor"], float(o["dolum_t"]) > 0.0, o["durum"]])
		if o["durum"] == "ayakta" and sahne != null:
			var tur: String = d.etkilesim_turu(i)
			var tk: float = d.tunele_kalan(float(o["x"]))
			var uyar: bool = tk < maxf(24.0, d.hiz * 2.6) and not o["kurek"] and d.durum == "yol"
			im["yazi"].append_array([tur, uyar])
			if uyar or tur in ["kurek", "ayir", "tamir", "canlandir"]:
				im["yazi"].append_array([sahne.ekran(float(o["x"]), S.CATI).round(), o["egik"], int(tk) if uyar else 0, int(float(o["is_t"]) * 30.0)])
	if d.durum == "yol" and d.basinc < 0.35 and not kayan and sahne != null:
		im["yazi"].append_array([fmod(d.zaman, 1.0) < 0.6, sahne.ekran(-6.2, S.CATI).round()])
	for ad in _bolum:
		if im[ad] != _imza.get(ad):
			_imza[ad] = im[ad]
			_bolum[ad].queue_redraw()

func _suru_say() -> void:
	_suru = [0, 0, 0]
	var a: float = d.arka()
	for z in d.zombiler:
		match z["durum"]:
			"kos":
				if float(z["x"]) > a - 45.0:
					_suru[0] += 1
					if float(z["v"]) > d.hiz:
						_suru[1] += 1
			"carp":
				_suru[2] += 1

# --- gösterge ---
func _yaz(p: Vector2, metin: String, boy: int, renk: Color, hiza := HORIZONTAL_ALIGNMENT_LEFT, gen := -1.0) -> void:
	metin = tr(metin)
	_c.draw_string_outline(yazi_tipi, p, metin, hiza, gen, boy, 5, Color(0.02, 0.03, 0.06, 0.85))
	_c.draw_string(yazi_tipi, p, metin, hiza, gen, boy, renk)

func _panel(r: Rect2) -> void:
	_c.draw_rect(r, P.PANEL)
	_c.draw_rect(r, Color(P.FENER, 0.35), false, 1.5)

func _sol_ciz() -> void:
	var ek := hud.size
	# sol üst: basınç saati
	_panel(Rect2(14, 14, 300, 118))
	var c := Vector2(76, 82)
	_c.draw_arc(c, 46, PI * 0.8, PI * 2.2, 32, Color(1, 1, 1, 0.15), 8)
	var bas: float = d.basinc
	var renk: Color = P.KOTU if bas < 0.3 else (P.FENER if bas < 0.6 else P.IYI)
	_c.draw_arc(c, 46, PI * 0.8, PI * 0.8 + PI * 1.4 * bas, 32, renk, 8)
	var ib := PI * 0.8 + PI * 1.4 * bas
	_c.draw_line(c, c + Vector2(cos(ib), sin(ib)) * 38, P.YAZI, 3)
	_c.draw_circle(c, 5, P.YAZI)
	_yaz(Vector2(40, 124), "BASINÇ", 14, P.SOLUK, HORIZONTAL_ALIGNMENT_CENTER, 72)
	_yaz(Vector2(140, 52), "%d km/sa" % int(d.hiz * 3.6), 26, P.YAZI)
	var kr: float = float(d.komur) / S.KOMUR_MAX
	_yaz(Vector2(140, 82), "Kömür %d" % d.komur, 18, P.KOTU if d.komur < 5 else P.YAZI)
	_c.draw_rect(Rect2(140, 90, 160, 8), Color(0, 0, 0, 0.5))
	_c.draw_rect(Rect2(140, 90, 160 * kr, 8), P.FENER)
	_yaz(Vector2(140, 120), "Yük %.2f" % d.kutle(), 15, P.SOLUK)
	# sürü uyarısı
	var arkada: int = _suru[0]
	var yetisen: int = _suru[1]
	var yapisan: int = _suru[2]
	if arkada + yapisan > 0 and d.durum == "yol":
		var metin := ""
		var r2 := P.IYI
		if yapisan > 0:
			metin = "Son vagona %d zombi yapıştı!" % yapisan
			r2 = P.KOTU
		elif yetisen > 0:
			metin = "Sürü yetişiyor (%d)  —  basıncı artır" % yetisen
			r2 = P.FENER
		else:
			metin = "Sürü geride kalıyor (%d)" % arkada
		_yaz(Vector2(18, 165 if parmak else 160), metin, 25 if parmak else 19, r2)
	# sağ üst
	if parmak and d.durum == "istasyon" and not parmak_savas():      # geniş dükkân buraya gelir, aynı sayılar onda yazar
		return
	_panel(Rect2(ek.x - 234, 14, 220, 96))
	_yaz(Vector2(ek.x - 220, 42), "Hurda  %d" % d.hurda, 20, P.YAZI)
	_yaz(Vector2(ek.x - 220, 70), "Mermi  %d" % d.mermi, 20, P.KOTU if d.mermi < 15 else P.YAZI)
	_yaz(Vector2(ek.x - 220, 98), "Yolcu  %d / %d" % [d.yolcu_sayisi(), d.koltuk()], 20, P.PENCERE)

func _rota_ciz() -> void:
	var ek := hud.size
	# üst orta: rota
	var rw := minf(520.0, ek.x - 760.0)
	if rw > 200.0:
		var rx := (ek.x - rw) * 0.5
		_panel(Rect2(rx - 16, 14, rw + 32, 64))
		_c.draw_line(Vector2(rx, 44), Vector2(rx + rw, 44), Color(1, 1, 1, 0.3), 4)
		var son: float = S.ISTASYONLAR[-1]
		_c.draw_line(Vector2(rx, 44), Vector2(rx + rw * clampf(d.yol / son, 0, 1), 44), P.FENER, 4)
		var vardi: bool = d.durum in ["istasyon", "zafer"]
		for k in S.ISTASYONLAR.size():
			var sx: float = rx + rw * float(S.ISTASYONLAR[k]) / son
			_c.draw_circle(Vector2(sx, 44), 6, P.FENER if k < d.ayak or (k == d.ayak and vardi) else P.SOLUK)
		for t in d.tuneller:
			var t1: float = rx + rw * float(t["bas"]) / son
			_c.draw_rect(Rect2(t1 - 2.0, 37, 6, 14), P.TREN_SIYAH if t["bitti"] else P.KOTU)
		var tx: float = rx + rw * clampf(d.yol / son, 0, 1)
		_c.draw_rect(Rect2(tx - 7, 36, 14, 10), P.TREN)
		var kalan: float = d.istasyona_kalan()
		var hedef: String = S.ISTASYON_ADLARI[mini(d.ayak, S.ISTASYONLAR.size() - 1)]
		_yaz(Vector2(rx, 70), hedef if vardi else "%s: %d m" % [hedef, int(kalan)], 17, P.YAZI, HORIZONTAL_ALIGNMENT_CENTER, rw)

func _alt_ciz() -> void:
	var ek := hud.size
	# oyuncular
	for i in d.oyuncular.size():
		var o: Dictionary = d.oyuncular[i]
		var px := 14.0 if i == 0 else ek.x - 274.0
		var yuk := 64.0 if parmak else 58.0
		var py := ek.y - 14.0 - yuk
		if dokunmatik:
			px = minf(ek.x * 0.5 - 150.0, ek.x - 860.0)   # Doldur düğmesinin soluna
		_panel(Rect2(px, py, 260, yuk))
		var pr: Color = P.OYUNCU[i % 2]
		_yaz(Vector2(px + 10, py + 22), "%dP" % (i + 1), 16, pr)
		var can: float = float(o["can"]) / d.can_max
		_c.draw_rect(Rect2(px + 44, py + 10, 200, 10), Color(0, 0, 0, 0.5))
		_c.draw_rect(Rect2(px + 44, py + 10, 200 * can, 10), P.IYI if can > 0.4 else P.KOTU)
		var ara: float = 200.0 / d.sarjor_max
		for m in d.sarjor_max:
			var dolu: bool = m < int(o["sarjor"])
			_c.draw_rect(Rect2(px + 44 + m * ara, py + 28, ara * 0.7, 10), P.FENER if dolu else Color(1, 1, 1, 0.15))
		if float(o["dolum_t"]) > 0.0:
			_yaz(Vector2(px + 44, py + 54), "dolduruluyor", 17 if parmak else 13, P.SOLUK)
		if o["durum"] == "yerde":
			_yaz(Vector2(px + 44, py + 53), "YERDE: arkadaşın kaldırsın" if d.oyuncular.size() > 1 else "YERDE", 13, P.KOTU, HORIZONTAL_ALIGNMENT_LEFT, 206)

## Oyuncunun başındaki uyarı ve ipuçları, ilk oyunun açıklama satırları.
func _yazi_ciz() -> void:
	if _menu.visible or (parmak and d.durum == "istasyon" and not parmak_savas()):      # geniş dükkân trenin önünde, ekran tuşları da kapalı
		return
	var ek := hud.size
	var boy := 23 if parmak else 16            # makinistin başındaki yazılar
	var onceki_ipucu := Vector2(-9999, -9999)
	for i in d.oyuncular.size():
		var o: Dictionary = d.oyuncular[i]
		# tünel ağzı bu oyuncuya yaklaşıyor
		if o["durum"] == "ayakta" and sahne != null and d.durum == "yol":
			var tk: float = d.tunele_kalan(float(o["x"]))
			if tk < maxf(24.0, d.hiz * 2.6) and not o["kurek"]:
				var tp: Vector2 = sahne.ekran(float(o["x"]), S.CATI + 2.6) - Vector2(0, boy * 1.7)      # ipucu kutusunun üstü
				var ts := "S" if i == 0 else "Aşağı ok"
				var tm := "%s basılı: EĞİL  %d m" % [ts, int(tk)] if tk > 0.0 else ("eğik kal" if o["egik"] else "%s: EĞİL!" % ts)
				tp.x = clampf(tp.x, 200.0, ek.x - 200.0)
				_yaz(tp + Vector2(-200, 0), tm, 28 if parmak else 20, P.IYI if o["egik"] else P.KOTU, HORIZONTAL_ALIGNMENT_CENTER, 400)
		# bağlamsal ipucu
		if o["durum"] == "ayakta" and sahne != null:
			var tur: String = d.etkilesim_turu(i)
			var tus := "E" if i == 0 else "Sağ Shift"
			var metin := ""
			if tur == "kurek" and d.durum != "yol":      # istasyonda kömür yanmaz
				tur = ""
			match tur:
				"kurek":
					metin = "Kazan dolu: kömür yanmıyor" if d.kazan_dolu() else "%s basılı: kürek at (kömür harcar, basınç artar)" % tus
				"ayir":
					metin = "%s basılı: son vagonu ayır (yolcular öne geçer)" % tus
				"tamir":
					metin = "%s basılı: tamir (1 hurda)" % tus
				"canlandir":
					metin = "%s basılı: arkadaşını kaldır" % tus
			if metin != "":
				var p: Vector2 = sahne.ekran(float(o["x"]), S.CATI + 2.6)
				# iki oyuncu yakınsa ikinci ipucu bir satır yukarı çıkar; ekran dışına taşmaz
				if absf(p.x - onceki_ipucu.x) < boy * 26.0 and absf(p.y - onceki_ipucu.y) < boy * 1.9:
					p.y = onceki_ipucu.y - boy * 1.9
				var mg := _kutu_eni(metin, boy)
				p.x = clampf(p.x, maxf(210.0, mg * 0.5 + 10.0), ek.x - maxf(210.0, mg * 0.5 + 10.0))
				onceki_ipucu = p
				if tur != "kurek" or ipucu_t <= 0.0 or _ipuclari[_ipucu_i][1] != "kurek":      # açılış ipucu aynı şeyi söylüyorsa bir kez yazılır
					_kutulu(p, metin, boy)
				if float(o["is_t"]) > 0.0:
					var sure := S.KUREK_SURE if tur == "kurek" else (1.0 if tur == "ayir" else (2.0 if tur == "canlandir" else 0.5))
					_c.draw_arc(p + Vector2(0, boy * 0.45 + 7.0), 9, -PI * 0.5, -PI * 0.5 + TAU * float(o["is_t"]) / sure, 20, P.FENER, 3)
	# kabin ipucu: basınç düşükse
	if d.durum == "yol" and d.basinc < 0.35 and ipucu_t <= 0.0 and sahne != null and fmod(d.zaman, 1.0) < 0.6:
		var kp: Vector2 = sahne.ekran(-6.2, S.CATI + 2.6) - Vector2(0, boy * 3.4)      # tünel uyarısının da üstü
		_yaz(kp + Vector2(-200, 0), "basınç düşük: kabinde kürek", 24 if parmak else 16, P.FENER, HORIZONTAL_ALIGNMENT_CENTER, 400)
	if ipucu_t > 0.0:
		_kutulu(Vector2(ek.x * 0.5, 296.0), _ipuclari[_ipucu_i][0], 28 if parmak else 21)

func _kutu_eni(metin: String, boy: int) -> float:
	return yazi_tipi.get_string_size(tr(metin), HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + boy * 1.25

## Koyu kutuda tek satır; p yazının alt orta noktası.
func _kutulu(p: Vector2, metin: String, boy: int) -> void:
	var mg := _kutu_eni(metin, boy)
	_panel(Rect2(p + Vector2(-mg * 0.5, -boy * 1.2), Vector2(mg, boy * 1.65)))
	_yaz(p + Vector2(-mg * 0.5, 0), metin, boy, P.YAZI, HORIZONTAL_ALIGNMENT_CENTER, mg)

var hud_acik := false
var dokunmatik := false          # ekran tuşları açık: yazılar ve paneller onların altından kaçar

## Market kartındaki resim. Ölçü: 15 birim yarıçap.
static func urun_ciz(c: Control, id: String, r: Rect2) -> void:
	var k := preload("res://scripts/oyun/kayit.gd").new(c)
	k.draw_set_transform(r.get_center(), 0.0, Vector2.ONE * r.size.x / 30.0)
	match id:
		"sandik", "kemer":
			var n := 5 if id == "kemer" else 3
			for i in n:
				var x := (i - (n - 1) * 0.5) * (5.4 if id == "kemer" else 6.5)
				k.draw_rect(Rect2(x - 2, -4, 4, 11), Color("#c99a3a"))
				k.draw_colored_polygon(PackedVector2Array([Vector2(x - 2, -4), Vector2(x, -10), Vector2(x + 2, -4)]), Color("#e8cf8a"))
			if id == "kemer":
				k.draw_rect(Rect2(-14, -1, 28, 5), Color("#7a4a2c"))
			else:
				k.draw_rect(Rect2(-13, 2, 26, 11), Color("#6b4a2f"))
				k.draw_rect(Rect2(-13, 6, 26, 2), Color("#8d6844"))
		"kazan":
			k.draw_circle(Vector2(0, 1), 12.0, P.METAL_ACIK)
			k.draw_circle(Vector2(0, 1), 9.5, Color("#f3ead6"))
			k.draw_arc(Vector2(0, 1), 7.5, -PI * 0.35, PI * 0.15, 12, P.KOTU, 2.4)
			k.draw_line(Vector2(0, 1), Vector2(6, -3), P.TREN_SIYAH, 1.8)
			k.draw_circle(Vector2(0, 1), 1.8, P.TREN_SIYAH)
		"erken":
			k.draw_set_transform(r.get_center(), -0.25, Vector2.ONE * r.size.x / 30.0)
			k.draw_rect(Rect2(-13, -7, 26, 14), P.PENCERE)
			k.draw_circle(Vector2(-13, 0), 3.0, Color("#101828"))
			k.draw_circle(Vector2(13, 0), 3.0, Color("#101828"))
			k.draw_dashed_line(Vector2(5, -7), Vector2(5, 7), Color("#8a5a14"), 1.4, 2.0)
			k.draw_rect(Rect2(-8, -3, 10, 2), Color("#8a5a14"))
			k.draw_rect(Rect2(-8, 1, 7, 2), Color("#8a5a14"))
		"sargi":
			k.draw_rect(Rect2(-12, -7, 24, 18), Color("#e9eef2"))
			k.draw_rect(Rect2(-5, -11, 10, 4), P.METAL)
			k.draw_rect(Rect2(-2, -3, 4, 11), P.KOTU)
			k.draw_rect(Rect2(-6, 0.5, 12, 4), P.KOTU)
		"kiralik", "yag":
			k.draw_rect(Rect2(-13, 5, 26, 6), P.METAL)
			k.draw_circle(Vector2(0, 3), 7.5, P.METAL_ACIK)
			k.draw_line(Vector2(2, 0), Vector2(14, -6), P.METAL_ACIK.lightened(0.2), 4.0)
			if id == "yag":
				k.draw_colored_polygon(PackedVector2Array([Vector2(-8, -13), Vector2(-4, -5), Vector2(-8, -2), Vector2(-12, -5)]), P.FENER)
		"sarjor":
			k.draw_colored_polygon(PackedVector2Array([Vector2(-6, -12), Vector2(4, -12), Vector2(8, 12), Vector2(-3, 12)]), P.METAL)
			for i in 4:
				k.draw_line(Vector2(-3 + i * 0.8, -8 + i * 5), Vector2(4 + i * 0.8, -8 + i * 5), P.FENER, 1.8)
		"yelek":
			k.draw_colored_polygon(PackedVector2Array([Vector2(-11, -8), Vector2(-5, -12), Vector2(0, -7), Vector2(5, -12), Vector2(11, -8), Vector2(10, 12), Vector2(-10, 12)]), Color("#4d6a8f"))
			k.draw_line(Vector2(0, -7), Vector2(0, 12), P.TREN_SIYAH, 1.4)
			for i in 2:
				k.draw_rect(Rect2(-8 + i * 10, 2, 6, 5), Color("#35507a"))
		"kurek":
			k.draw_line(Vector2(10, -13), Vector2(-3, 3), Color("#a87b4a"), 3.0)
			k.draw_colored_polygon(PackedVector2Array([Vector2(-7, -2), Vector2(2, 6), Vector2(-4, 13), Vector2(-13, 11), Vector2(-13, 4)]), P.METAL_ACIK)
		"sac":
			k.draw_rect(Rect2(-12, -10, 24, 20), P.METAL)
			k.draw_rect(Rect2(-12, -10, 24, 4), P.METAL_ACIK)
			for x in [-9, 9]:
				for y in [-7, 7]:
					k.draw_circle(Vector2(x, y), 1.6, P.TREN_SIYAH)
		"mahmuz":
			k.draw_colored_polygon(PackedVector2Array([Vector2(-10, -10), Vector2(13, 11), Vector2(-10, 11)]), P.METAL_ACIK)
			for i in 3:
				k.draw_line(Vector2(-6 + i * 5, -5 + i * 5), Vector2(-6 + i * 5, 11), P.TREN_SIYAH, 1.6)
			k.draw_circle(Vector2(10, 0), 2.6, P.KAR)
			k.draw_circle(Vector2(5, -8), 2.0, P.KAR)
		"far":
			k.draw_colored_polygon(PackedVector2Array([Vector2(-3, -4), Vector2(14, -11), Vector2(14, 11), Vector2(-3, 4)]), Color(P.FENER, 0.35))
			k.draw_circle(Vector2(-5, 0), 8.0, P.METAL)
			k.draw_circle(Vector2(-4, 0), 5.5, P.PENCERE)
		"diken":
			k.draw_rect(Rect2(-3, -11, 5, 22), P.METAL)
			for i in 4:
				k.draw_colored_polygon(PackedVector2Array([Vector2(-3, -10 + i * 5.4), Vector2(-13, -7.5 + i * 5.4), Vector2(-3, -5 + i * 5.4)]), P.KOTU.lerp(P.METAL_ACIK, 0.6))
			k.draw_rect(Rect2(2, -3, 11, 6), P.TREN_SIYAH.lightened(0.25))
		"duduk":
			k.draw_rect(Rect2(-6, -2, 9, 13), Color("#c99a3a"))
			k.draw_rect(Rect2(-8, -5, 13, 4), Color("#e8cf8a"))
			for i in 3:
				k.draw_arc(Vector2(-1, -5), 5.0 + i * 3.6, -PI * 0.42, -PI * 0.08, 10, Color(P.BUHAR, 0.95 - i * 0.25), 1.8)
		"duman_kutup":
			k.draw_rect(Rect2(-5, 4, 9, 10), P.TREN_SIYAH.lightened(0.25))
			k.draw_rect(Rect2(-7, 2, 13, 3), P.METAL)
			for i in 4:
				k.draw_circle(Vector2(-1 + i * 3.2, -1 - i * 4.4), 4.0 + i * 1.3, Color(P.KUTUP[i % 2], 0.85 - i * 0.14))
		"boya_gece", "boya_cam", "boya_kar", "boya_kutup":
			var b: Array = P.BOYA[id]
			k.draw_rect(Rect2(-13, -9, 11, 16), b[0])
			k.draw_rect(Rect2(-11, -6, 6, 5), P.PENCERE)
			k.draw_rect(Rect2(-2, -2, 14, 9), P.TREN_SIYAH.lightened(0.18))
			k.draw_rect(Rect2(-2, 0, 14, 2), b[1])
			k.draw_rect(Rect2(7, -9, 4, 7), P.TREN_SIYAH.lightened(0.18))
			for x in [-9, -1, 8]:
				k.draw_circle(Vector2(x, 9), 3.6, P.METAL)
	k.bas(c)
