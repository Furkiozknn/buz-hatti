extends RefCounted
## Klavye/fare → Komut.
## 1. oyuncu: A/D yürü, fare nişan + sol tık ateş (ya da J: otomatik nişanla ateş), E basılı etkileşim, R doldur, S eğil.
## 2. oyuncu: ←/→ yürü, Enter ya da Sağ Ctrl ateş (otomatik nişan), Sağ Shift ya da Num 0 etkileşim, Nokta doldur, ↓ eğil.
## Oyun kolu: sol çubuk yürü, sağ çubuk nişan (bırakınca otomatik), RT/X ateş, A etkileşim, Y doldur, B/LB eğil. İki kişide tek kol 2. oyuncunun.

static var _sag := {KEY_CTRL: false, KEY_SHIFT: false}

static func _bas(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)

## ana.gd her tuş olayında çağırır: sağ Ctrl/Shift'i soldakinden ayırır.
static func olay(e: InputEvent) -> void:
	var ke := e as InputEventKey
	if ke == null or not _sag.has(ke.keycode):
		return
	if ke.location == KEY_LOCATION_RIGHT or not ke.pressed:
		_sag[ke.keycode] = ke.pressed and ke.location == KEY_LOCATION_RIGHT

## Bu oyuncunun kolu (yoksa -1).
static func kol(i: int, oyuncu_sayisi: int) -> int:
	var k := Input.get_connected_joypads()
	if oyuncu_sayisi < 2:
		return k[0] if not k.is_empty() else -1
	if k.size() >= 2:
		return k[i]
	return k[0] if k.size() == 1 and i == 1 else -1

static func _kol_ekle(k: Dictionary, i: int, d) -> void:
	var c := kol(i, d.oyuncular.size())
	if c < 0:
		return
	var sx := Input.get_joy_axis(c, JOY_AXIS_LEFT_X)
	if absf(sx) > 0.25:
		k["hareket"] = sx
	elif Input.is_joy_button_pressed(c, JOY_BUTTON_DPAD_LEFT):
		k["hareket"] = -1.0
	elif Input.is_joy_button_pressed(c, JOY_BUTTON_DPAD_RIGHT):
		k["hareket"] = 1.0
	var ates := Input.get_joy_axis(c, JOY_AXIS_TRIGGER_RIGHT) > 0.4 or Input.is_joy_button_pressed(c, JOY_BUTTON_X)
	var n := Vector2(Input.get_joy_axis(c, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(c, JOY_AXIS_RIGHT_Y))
	if n.length() > 0.35:
		k["nisan"] = n.normalized()
	elif ates:
		k["nisan"] = d.oto_nisan(i)
	k["ates"] = k["ates"] or ates
	k["etkilesim"] = k["etkilesim"] or Input.is_joy_button_pressed(c, JOY_BUTTON_A)
	k["dolum"] = k["dolum"] or Input.is_joy_button_pressed(c, JOY_BUTTON_Y)
	k["egil"] = k["egil"] or Input.is_joy_button_pressed(c, JOY_BUTTON_B) or Input.is_joy_button_pressed(c, JOY_BUTTON_LEFT_SHOULDER)

static func komut(i: int, d, oyuncu_ekran: Vector2, fare: Vector2, fare_aktif: bool) -> Dictionary:
	var k := {}
	if i == 0:
		k["hareket"] = (1.0 if _bas(KEY_D) else 0.0) - (1.0 if _bas(KEY_A) else 0.0)
		var otomatik := _bas(KEY_J)
		if fare_aktif and not otomatik:
			var v := fare - oyuncu_ekran
			k["nisan"] = Vector2(v.x, -v.y).normalized() if v.length() > 4.0 else Vector2(-1, 0)
			k["ates"] = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		else:
			k["nisan"] = d.oto_nisan(0)
			k["ates"] = otomatik
		k["etkilesim"] = _bas(KEY_E)
		k["dolum"] = _bas(KEY_R)
		k["egil"] = _bas(KEY_S)
	else:
		k["hareket"] = (1.0 if _bas(KEY_RIGHT) else 0.0) - (1.0 if _bas(KEY_LEFT) else 0.0)
		k["nisan"] = d.oto_nisan(1)
		k["ates"] = _bas(KEY_ENTER) or _bas(KEY_KP_ENTER) or bool(_sag[KEY_CTRL])
		k["etkilesim"] = bool(_sag[KEY_SHIFT]) or _bas(KEY_KP_0)
		k["dolum"] = _bas(KEY_PERIOD) or _bas(KEY_KP_PERIOD)
		k["egil"] = _bas(KEY_DOWN)
	_kol_ekle(k, i, d)
	return k
