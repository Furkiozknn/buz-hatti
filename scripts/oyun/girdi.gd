extends RefCounted
## Klavye/fare → Komut.
## 1. oyuncu: A/D yürü, fare nişan + sol tık ateş (ya da J: otomatik nişanla ateş), E basılı etkileşim, R doldur.
## 2. oyuncu: ←/→ yürü, Enter ya da Sağ Ctrl ateş (otomatik nişan), Sağ Shift ya da Num 0 etkileşim, Nokta doldur.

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
	else:
		k["hareket"] = (1.0 if _bas(KEY_RIGHT) else 0.0) - (1.0 if _bas(KEY_LEFT) else 0.0)
		k["nisan"] = d.oto_nisan(1)
		k["ates"] = _bas(KEY_ENTER) or _bas(KEY_KP_ENTER) or bool(_sag[KEY_CTRL])
		k["etkilesim"] = bool(_sag[KEY_SHIFT]) or _bas(KEY_KP_0)
		k["dolum"] = _bas(KEY_PERIOD) or _bas(KEY_KP_PERIOD)
	return k
