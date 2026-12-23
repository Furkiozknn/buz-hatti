extends Node
## Kodla üretilen sesler ve iki kayıt (tipi rüzgârı, kazan ateşi: Polar_34, CC0; bkz. ses/KAYNAK.txt): tren ritmi hıza bağlı, düdük, kürek, tüfek, zombi.

const HZ := 22050
var acik := true
var muzik_acik := true
var sesler := {}
var _oyn: Array = []
var _tren: AudioStreamPlayer
var _ruzgar: AudioStreamPlayer
var _ates: AudioStreamPlayer
var _muzik: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 77
	sesler["tufek"] = _patlama(0.2, 0.85, 150.0, 0.04)
	sesler["taret"] = _patlama(0.12, 0.55, 220.0, 0.025)
	sesler["isabet"] = _vurus(0.08, 130.0, 0.6)
	sesler["oldu"] = _vurus(0.2, 75.0, 0.8)
	sesler["bos"] = _tik(1800.0, 0.03, 0.4)
	sesler["dolum"] = _cift_tik()
	sesler["kurek"] = _kurek()
	sesler["tamir"] = _tik(700.0, 0.08, 0.5)
	sesler["kopma"] = _hisirti(0.6, 0.9, false)
	sesler["vuruldu"] = _vurus(0.16, 95.0, 0.9)
	sesler["inilti"] = _inilti(0.9, 95.0)
	sesler["hirilti"] = _inilti(0.5, 150.0)
	sesler["suru"] = _siren(2.0)
	sesler["duduk"] = _duduk(1.3)
	sesler["istasyon"] = _akor([523.0, 659.0, 784.0], 1.2)
	sesler["zafer"] = _akor([392.0, 494.0, 587.0, 784.0], 1.8)
	sesler["yenilgi"] = _akor([196.0, 233.0, 277.0], 1.6)
	sesler["satin"] = _blip(660.0, 990.0, 0.12)
	sesler["tus"] = _tik(1200.0, 0.02, 0.3)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_oyn.append(p)
	_tren = AudioStreamPlayer.new()
	_tren.stream = _tren_dongu()
	add_child(_tren)
	_ruzgar = AudioStreamPlayer.new()
	_ruzgar.stream = _kayit(preload("res://ses/tipi.ogg"))
	add_child(_ruzgar)
	_ates = AudioStreamPlayer.new()
	_ates.stream = _kayit(preload("res://ses/ates.ogg"))
	_ates.volume_db = -20.0
	add_child(_ates)
	# müzik: Abstraction (CC0), bkz. muzik/KAYNAK.txt
	_muzik = AudioStreamPlayer.new()
	var m: AudioStreamOggVorbis = load("res://muzik/hat.ogg")
	m.loop = true
	_muzik.stream = m
	_muzik.volume_db = -60.0
	add_child(_muzik)

## Müzik menüde kısık, tehlike arttıkça (0..1) yükselir.
func muzik(oyunda: bool, tehlike: float, delta: float) -> void:
	if not muzik_acik:
		if _muzik.playing:
			_muzik.stop()
		return
	if not _muzik.playing:
		_muzik.play()
	var hedef := lerpf(-15.0, -9.0, clampf(tehlike, 0.0, 1.0)) if oyunda else -17.0
	_muzik.volume_db = move_toward(_muzik.volume_db, hedef, delta * (60.0 if _muzik.volume_db < -20.0 else 4.0))

func cal(ad: String, db := 0.0, perde := 1.0) -> void:
	if not acik or not sesler.has(ad):
		return
	for p in _oyn:
		if not p.playing:
			p.stream = sesler[ad]
			p.volume_db = db
			p.pitch_scale = perde
			p.play()
			return

## Tren ritmi hızla hızlanır; rüzgâr hep hafif.
func dongu(hiz: float, oyunda: bool) -> void:
	if not acik or not oyunda:
		if _tren.playing:
			_tren.stop()
		if _ruzgar.playing:
			_ruzgar.stop()
		if _ates.playing:
			_ates.stop()
		return
	if not _tren.playing:
		_tren.play()
	if not _ruzgar.playing:
		_ruzgar.play()
	if not _ates.playing:
		_ates.play()
	_tren.pitch_scale = clampf(0.35 + hiz / 12.0, 0.35, 2.0)
	_tren.volume_db = lerpf(-30.0, -9.0, clampf(hiz / 8.0, 0.0, 1.0))
	_ruzgar.volume_db = lerpf(-26.0, -14.0, clampf(hiz / 16.0, 0.0, 1.0))

func _wav(o: PackedFloat32Array, dongu_mu := false) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	var b := PackedByteArray()
	b.resize(o.size() * 2)
	for i in o.size():
		b.encode_s16(i * 2, int(clampf(o[i], -1.0, 1.0) * 32000.0))
	w.data = b
	if dongu_mu:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = o.size()
	return w

func _patlama(sure: float, guc: float, govde: float, keskin: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / HZ
		var zarf := exp(-t / (sure * 0.28))
		var gur := _rng.randf_range(-1, 1)
		lp += (gur - lp) * 0.35
		var ust := gur * exp(-t / keskin)
		o[i] = (lp * 0.7 * zarf + ust * 0.6 + sin(TAU * govde * t * (1.0 - t * 2.0)) * zarf * 0.8) * guc
	return _wav(o)

func _hisirti(sure: float, guc: float, yukselen: bool) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		var zarf := sin(PI * t) if yukselen else exp(-t * 4.0)
		lp += (_rng.randf_range(-1, 1) - lp) * (0.15 + 0.5 * t if yukselen else 0.25)
		o[i] = lp * zarf * guc
	return _wav(o)

func _vurus(sure: float, frek: float, guc: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		var zarf := exp(-t / (sure * 0.3))
		o[i] = (sin(TAU * frek * t * (1.0 - t * 1.5)) * 0.8 + _rng.randf_range(-1, 1) * 0.3 * exp(-t * 60.0)) * zarf * guc
	return _wav(o)

func _tik(frek: float, sure: float, guc: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		o[i] = sin(TAU * frek * t) * exp(-t / (sure * 0.3)) * guc
	return _wav(o)

func _cift_tik() -> AudioStreamWAV:
	var n := int(0.22 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		var a := sin(TAU * 1400.0 * t) * exp(-t / 0.008)
		var t2 := t - 0.14
		var b := sin(TAU * 900.0 * t2) * exp(-t2 / 0.012) if t2 > 0.0 else 0.0
		o[i] = (a + b) * 0.45
	return _wav(o)

func _blip(f0: float, f1: float, sure: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var faz := 0.0
	for i in n:
		var t := float(i) / n
		faz += TAU * lerpf(f0, f1, t) / HZ
		o[i] = sin(faz) * sin(PI * t) * 0.3
	return _wav(o)

func _inilti(sure: float, frek: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var faz := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		var f := frek * (1.0 + 0.25 * sin(t * PI) - 0.2 * t) + sin(t * 40.0) * 6.0
		faz += TAU * f / HZ
		lp += (_rng.randf_range(-1, 1) - lp) * 0.1
		var ses := sin(faz) + 0.5 * sin(faz * 2.01) + 0.3 * sin(faz * 3.03)
		o[i] = (ses * 0.25 + lp * 0.5) * sin(PI * t) * (0.6 + 0.4 * sin(faz * 0.013))
	return _wav(o)

func _siren(sure: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var faz := 0.0
	for i in n:
		var t := float(i) / n
		faz += TAU * (260.0 + 140.0 * sin(t * PI)) / HZ
		o[i] = (sin(faz) * 0.5 + sin(faz * 1.5) * 0.2) * sin(PI * t) * 0.45
	return _wav(o)

func _akor(frekler: Array, sure: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		var v := 0.0
		for k in frekler.size():
			var tt := t - k * 0.12
			if tt > 0.0:
				v += sin(TAU * frekler[k] * tt) * exp(-tt * 1.6)
		o[i] = v * 0.22
	return _wav(o)

func _kurek() -> AudioStreamWAV:
	var n := int(0.25 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / HZ
		lp += (_rng.randf_range(-1, 1) - lp) * 0.3
		o[i] = lp * exp(-t / 0.08) * 0.8 + sin(TAU * 480.0 * t) * exp(-t / 0.03) * 0.3
	return _wav(o)

func _duduk(sure: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		lp += (_rng.randf_range(-1, 1) - lp) * 0.2
		var z := minf(1.0, t * 12.0) * minf(1.0, (1.0 - t) * 5.0)
		var tt := float(i) / HZ
		o[i] = (sin(TAU * 440.0 * tt) * 0.4 + sin(TAU * 554.0 * tt) * 0.3 + sin(TAU * 659.0 * tt) * 0.2 + lp * 0.15) * z * 0.5
	return _wav(o)

func _tren_dongu() -> AudioStreamWAV:
	# 4 vuruşluk "çuf-çuf" + ray tıkırtısı
	var n := int(1.0 * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / HZ
		var vur := fmod(t, 0.25)
		lp += (_rng.randf_range(-1, 1) - lp) * 0.12
		var cuf := lp * exp(-vur / 0.07) * (1.0 if int(t / 0.25) % 2 == 0 else 0.6)
		var tik := 0.0
		var r := fmod(t, 0.5)
		if r < 0.02:
			tik = sin(TAU * 900.0 * r) * (1.0 - r / 0.02) * 0.3
		o[i] = cuf * 1.1 + tik
	return _wav(o, true)

func _kayit(k: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	k.loop = true
	return k
