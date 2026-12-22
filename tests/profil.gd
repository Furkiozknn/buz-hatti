extends SceneTree
## 8 oyuncu profili, yalnız simülasyon (çizimsiz). Sonuç araclar/profil_sonuc.txt'ye de yazılır.
## godot --headless --script res://tests/profil.gd -- --tohum=5 --iki

const Dunya = preload("res://scripts/sim/dunya.gd")
const S = preload("res://scripts/sim/sabit.gd")
const Bot = preload("res://scripts/bot.gd")
const PROFILLER := ["siradan", "acemi", "hirsli", "hikaye", "kesifci", "cok_harcayan", "ucretsiz", "yayinci"]
const SINIR := 1500.0

var _dosya: FileAccess
var _loko := "kizil"           # --loko=ruzgar | kale | simsek

func _init() -> void:
	var tohum := 5
	var iki := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tohum="):
			tohum = int(a.substr(8))
		if a.begins_with("--loko="):
			_loko = a.substr(7)
		if a == "--iki":
			iki = true
	_dosya = FileAccess.open("res://araclar/profil_sonuc.txt", FileAccess.WRITE)
	_yaz("profil | sonuc | sure | km | yolcu | olduren | geride | kopan | kayip_yolcu | kurek | en_uzun_bosluk | istasyon_sureleri")
	for ad in PROFILLER:
		_oyna(ad, tohum, iki)
	quit()

func _yaz(s: String) -> void:
	print(s)
	_dosya.store_line(s)
	_dosya.flush()

func _oyna(ad: String, tohum: int, iki: bool) -> void:
	var d := Dunya.new(tohum, 2 if iki else 1, _loko)
	var botlar: Array = [Bot.new(0, ad, "makinist" if iki else "tek", tohum)]
	if iki:
		botlar.append(Bot.new(1, ad, "nisanci", tohum))
	var bosluk := 0.0
	var en_bosluk := 0.0
	var varis: Array = []
	var onceki_durum := "yol"
	while d.zaman < SINIR and d.durum != "zafer" and d.durum != "yenilgi":
		var k: Array = []
		for b in botlar:
			k.append(b.komut(d))
		d.adim(S.DT, k)
		if d.durum == "istasyon" and onceki_durum != "istasyon":
			varis.append("%d:%02d" % [int(d.zaman) / 60, int(d.zaman) % 60])
		onceki_durum = d.durum
		var tehdit := false
		for z in d.zombiler:
			if z["durum"] == "carp" or z["durum"] == "cati" or z["durum"] == "tirman" or (z["durum"] == "kos" and float(z["x"]) > d.arka() - 30.0):
				tehdit = true
				break
		if tehdit or d.durum != "yol":
			bosluk = 0.0
		else:
			bosluk += S.DT
			en_bosluk = maxf(en_bosluk, bosluk)
	var ist: Dictionary = d.istatistik
	var son := d.durum if d.durum != "yol" and d.durum != "istasyon" else "sure_doldu"
	if son == "yenilgi":
		son += "(" + String(ist.get("neden", "?")) + ")"
	_yaz("%s | %s | %d:%02d | %.1f | %d | %d | %d | %d | %d | %d | %ds | %s" % [ad, son, int(d.zaman) / 60, int(d.zaman) % 60,
		d.yol / 1000.0, d.teslim, ist["oldurulen"], ist["geride_kalan"], ist["kopan_vagon"], ist["kaybedilen_yolcu"], ist["kurek"],
		int(en_bosluk), ",".join(varis)])
