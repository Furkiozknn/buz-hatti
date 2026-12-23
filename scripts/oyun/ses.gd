extends Node
## Lokomotif, düdük, kürek, silah ve zombi sesleri gerçek kayıt (ses/KAYNAK.txt); birkaç tını kodla üretilir. Tren vuruşu hıza bağlı.

const HZ := 22050
var acik := true
var muzik_acik := true
var sesler := {}
var _oyn: Array = []
const TREN_VURUS := [1.74, 3.49, 5.18]      # yavaş, orta, hızlı kayıttaki buhar vuruşu (saniyede)
var _tren: Array = []
var _ruzgar: AudioStreamPlayer
var _ates: AudioStreamPlayer
var _muzik: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 77
	sesler["tufek"] = preload("res://ses/tufek.ogg")
	sesler["taret"] = preload("res://ses/taret.ogg")
	sesler["isabet"] = [preload("res://ses/isabet1.ogg"), preload("res://ses/isabet2.ogg")]
	sesler["oldu"] = [preload("res://ses/oldu1.ogg"), preload("res://ses/oldu2.ogg")]
	sesler["bos"] = preload("res://ses/bos.ogg")
	sesler["dolum"] = preload("res://ses/dolum.ogg")
	sesler["kurek"] = [preload("res://ses/kurek1.ogg"), preload("res://ses/kurek2.ogg"), preload("res://ses/kurek3.ogg")]
	sesler["tamir"] = [preload("res://ses/tamir1.ogg"), preload("res://ses/tamir2.ogg")]
	sesler["kopma"] = preload("res://ses/kopma.ogg")
	sesler["vuruldu"] = [preload("res://ses/aci1.ogg"), preload("res://ses/aci2.ogg")]
	sesler["hirilti"] = preload("res://ses/hirilti.ogg")
	sesler["suru"] = preload("res://ses/suru.ogg")
	sesler["duduk"] = [preload("res://ses/duduk1.ogg"), preload("res://ses/duduk2.ogg")]
	sesler["istasyon"] = preload("res://ses/can.ogg")
	sesler["zafer"] = _akor([392.0, 494.0, 587.0, 784.0], 1.8)
	sesler["yenilgi"] = _akor([196.0, 233.0, 277.0], 1.6)
	sesler["satin"] = preload("res://ses/hurda.ogg")
	sesler["tus"] = _tik(1200.0, 0.02, 0.3)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_oyn.append(p)
	for k: AudioStreamOggVorbis in [preload("res://ses/tren_yavas.ogg"), preload("res://ses/tren_orta.ogg"), preload("res://ses/tren_hizli.ogg")]:
		var t := AudioStreamPlayer.new()
		t.stream = _kayit(k)
		add_child(t)
		_tren.append(t)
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
			var ses_: Variant = sesler[ad]
			p.stream = (ses_ as Array).pick_random() if ses_ is Array else ses_
			p.volume_db = db
			p.pitch_scale = perde
			p.play()
			return

## Tren ritmi hızla hızlanır; rüzgâr hep hafif.
func dongu(hiz: float, oyunda: bool) -> void:
	if not acik or not oyunda:
		for t: AudioStreamPlayer in _tren:
			t.stop()
		if _ruzgar.playing:
			_ruzgar.stop()
		if _ates.playing:
			_ates.stop()
		return
	if not _ruzgar.playing:
		_ruzgar.play()
	if not _ates.playing:
		_ates.play()
	# Üç gerçek kayıt arasında geçiş: her biri kendi vuruş hızına yakın çalar, perde çok bozulmaz.
	var vurus := 4.0 * clampf(0.35 + hiz / 12.0, 0.35, 2.0)
	var yer := 0.0
	for i in 2:
		if vurus > TREN_VURUS[i]:
			yer = i + minf(1.0, log(vurus / TREN_VURUS[i]) / log(TREN_VURUS[i + 1] / TREN_VURUS[i]))
	var db := lerpf(-28.0, -7.0, clampf(hiz / 8.0, 0.0, 1.0))
	for i in 3:
		var t: AudioStreamPlayer = _tren[i]
		var pay := 1.0 - absf(yer - i)
		if pay <= 0.01:
			t.stop()
			continue
		if not t.playing:
			t.play()
		t.pitch_scale = vurus / TREN_VURUS[i]
		t.volume_db = db + 10.0 * log(pay) / log(10.0)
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

func _tik(frek: float, sure: float, guc: float) -> AudioStreamWAV:
	var n := int(sure * HZ)
	var o := PackedFloat32Array()
	o.resize(n)
	for i in n:
		var t := float(i) / HZ
		o[i] = sin(TAU * frek * t) * exp(-t / (sure * 0.3)) * guc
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

func _kayit(k: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	k.loop = true
	return k
