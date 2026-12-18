extends Node
## Buz Hattı: menü, sabit adımlı oyun döngüsü, olay dağıtımı, kayıt.

const Dunya = preload("res://scripts/sim/dunya.gd")
const S = preload("res://scripts/sim/sabit.gd")
const P = preload("res://scripts/oyun/palet.gd")
const Girdi = preload("res://scripts/oyun/girdi.gd")
const Sahne = preload("res://scripts/oyun/sahne.gd")
const Arayuz = preload("res://scripts/oyun/arayuz.gd")
const Ses = preload("res://scripts/oyun/ses.gd")
const Bot = preload("res://scripts/bot.gd")
const KAYIT := "user://kayit.cfg"

var dunya
var sahne
var arayuz
var ses
var durum := "menu"            # menu | oyun | duraklat | sonuc | yardim
var oyuncu_sayisi := 1
var fare_aktif := true
var botlar: Array = []          # otomatik oynatma için (oto.gd doldurur)
var hizli := 1                  # oto: adım çarpanı
var _birikim := 0.0
var _bekleyen: Array = []       # arayüzden gelen satın alma / kalkış
var _tohum := 1
var kayit := {"en_iyi_yolcu": 0, "en_uzak": 0.0, "zafer": 0}
var ayar := {"ses": true, "sarsinti": true}

func _ready() -> void:
	_yukle()
	sahne = Sahne.new()
	add_child(sahne)
	arayuz = Arayuz.new()
	add_child(arayuz)
	arayuz.sahne = sahne
	arayuz.secim.connect(_secim)
	ses = Ses.new()
	add_child(ses)
	ses.acik = ayar["ses"]
	sahne.sarsinti_acik = ayar["sarsinti"]
	_tohum = int(Time.get_unix_time_from_system()) % 100000
	_vitrin()
	ana_menu()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--oto="):
			var oto: Node = load("res://scripts/oto.gd").new()
			oto.name = "Oto"
			oto.set("ana", self)
			oto.set("senaryo", a.substr(6))
			add_child(oto)

## Menü arkasında akan tren (oyun simülasyonu, oyuncusuz bot).
func _vitrin() -> void:
	dunya = Dunya.new(3, 1)
	dunya.oyuncular[0]["x"] = -6.0
	botlar = [Bot.new(0, "vitrin")]
	sahne.kur(dunya)
	arayuz.d = dunya
	arayuz.hud_acik = false

func ana_menu() -> void:
	durum = "menu"
	if botlar.is_empty() or botlar[0].profil != "vitrin":
		_vitrin()
	var alt := "Karlı gecede trenini sürüden koru, yolcuları Son Durak'a taşı."
	if int(kayit["en_iyi_yolcu"]) > 0 or float(kayit["en_uzak"]) > 0.0:
		alt += "\nEn iyi: %d yolcu · en uzak %.1f km" % [kayit["en_iyi_yolcu"], float(kayit["en_uzak"]) / 1000.0]
	var s := [["Tek kişi", "tek"], ["İki kişi (aynı klavye)", "iki"], ["Nasıl oynanır", "yardim"],
		["Ses: " + ("açık" if ayar["ses"] else "kapalı"), "ses"], ["Sarsıntı: " + ("açık" if ayar["sarsinti"] else "kapalı"), "sarsinti"]]
	if not OS.has_feature("web"):
		s.append(["Çıkış", "cikis"])
	arayuz.menu_goster("BUZ HATTI", alt, s)

func yeni_oyun(n: int, tohum: int = -1) -> void:
	oyuncu_sayisi = n
	_tohum = tohum if tohum >= 0 else (_tohum * 7919 + 13) % 100000
	dunya = Dunya.new(_tohum, n)
	botlar = []
	sahne.kur(dunya)
	arayuz.d = dunya
	arayuz.hud_acik = true
	arayuz.menu_gizle()
	durum = "oyun"
	_birikim = 0.0
	_bekleyen.clear()
	arayuz.ipucu_satirlari = [
		"Kabinde (lokomotif arkası) E basılı tut: kürek atınca basınç ve hız artar. Kürek atarken ateş edemezsin.",
		"Sürü yetişirse son vagona vurur, sonra çatıya tırmanır. Fare: nişan, sol tık: ateş, R: doldur.",
		"Fazla vagon treni yavaşlatır. Son vagonu ayırmak treni hafifletir; yolcular öne geçer."]
	if n == 2:
		arayuz.ipucu_satirlari = [
			"1P: A/D, fare + sol tık, E etkileşim, R doldur.   2P: ok tuşları, Enter ateş (otomatik nişan), Sağ Shift etkileşim.",
			"Biri kabinde kürek atsın, öteki vagonları savunsun. Rolleri istasyonda değiştirin.",
			"Fazla vagon treni yavaşlatır. Son vagonu ayırmak treni hafifletir; yolcular öne geçer."]
	arayuz.ipucu_t = 14.0
	arayuz.olay("YOLA ÇIKTIK", "Sıradaki durak: " + S.ISTASYON_ADLARI[0], P.FENER, 2.5)
	ses.cal("duduk", -4.0)

func _secim(ad: String) -> void:
	ses.cal("tus", -6.0)
	if ad.begins_with("satin:"):
		_bekleyen.append({"satin": ad.substr(6)})
		return
	match ad:
		"tek":
			yeni_oyun(1)
		"iki":
			yeni_oyun(2)
		"tekrar":
			yeni_oyun(oyuncu_sayisi)
		"kalkis":
			_bekleyen.append({"kalkis": true})
		"yardim":
			durum = "yardim"
			arayuz.menu_goster("NASIL OYNANIR",
				"Tren durmadan gider; arkasından sürü koşar. Hız basınca bağlı: kabinde kürek atınca basınç artar, kömür azalır. " +
				"Tren sürüden hızlıysa zombiler geride kalır; yavaşsa son vagona yapışıp vurur ve çatıya tırmanır. " +
				"Her vagon ve yolcu treni ağırlaştırır. Son vagonu ayırırsan tren hafifler, yolcular öne geçer; vagon kırılırsa yolcuları kaybolur. " +
				"İstasyonlarda hurdayla tamir, mermi, kömür ve yeni vagon alırsın; yeni yolcular biner. Amaç: Son Durak'a en çok yolcuyla varmak.\n\n" +
				"1P: A/D yürü, fare nişan, sol tık ateş (J: otomatik nişanla ateş), E basılı: kürek/tamir/ayır, R doldur.\n" +
				"2P: sol/sağ ok yürü, Enter ateş (otomatik nişan), Sağ Shift basılı: etkileşim, Nokta doldur.\nİstasyonda 1–7 satın al, Boşluk yola çık. Esc duraklat.",
				[["Geri", "geri"]])
		"geri", "menu":
			ana_menu()
		"devam":
			durum = "oyun"
			arayuz.menu_gizle()
		"ses":
			ayar["ses"] = not ayar["ses"]
			ses.acik = ayar["ses"]
			_kaydet()
			ana_menu()
		"sarsinti":
			ayar["sarsinti"] = not ayar["sarsinti"]
			sahne.sarsinti_acik = ayar["sarsinti"]
			_kaydet()
			ana_menu()
		"cikis":
			get_tree().quit()

func _unhandled_input(e: InputEvent) -> void:
	Girdi.olay(e)
	if e is InputEventMouseMotion:
		fare_aktif = true
	if e is InputEventKey and e.pressed and not e.echo:
		var k: Key = (e as InputEventKey).physical_keycode
		if k == KEY_J:
			fare_aktif = false
		if arayuz.menu_acik():
			if k == KEY_ESCAPE and durum == "duraklat":
				_secim("devam")
			elif k == KEY_ESCAPE and durum == "yardim":
				ana_menu()
			else:
				arayuz.menu_tus(k)
			return
		if durum == "oyun":
			if k == KEY_ESCAPE:
				durum = "duraklat"
				arayuz.menu_goster("DURAKLATILDI", "", [["Devam", "devam"], ["Ana menü", "menu"]])
			elif dunya.durum == "istasyon":
				if k >= KEY_1 and k <= KEY_7:
					_secim("satin:" + arayuz.DUKKAN_SIRA[k - KEY_1])
				elif k == KEY_SPACE:
					_secim("kalkis")

func _process(delta: float) -> void:
	if dunya == null:
		return
	var oyunda := durum == "oyun" or durum == "menu" or durum == "yardim"
	if oyunda:
		_birikim += minf(delta, 0.1) * hizli
		while _birikim >= S.DT:
			_birikim -= S.DT
			_adim()
	sahne.fare_nisan = fare_aktif and botlar.is_empty()
	ses.dongu(dunya.hiz, durum == "oyun")

func _adim() -> void:
	var komutlar: Array = []
	for i in dunya.oyuncular.size():
		if i < botlar.size() and botlar[i] != null:
			komutlar.append(botlar[i].komut(dunya))
		else:
			var o: Dictionary = dunya.oyuncular[i]
			komutlar.append(Girdi.komut(i, dunya, sahne.ekran(float(o["x"]), S.CATI + 1.3), sahne.get_global_mouse_position(), fare_aktif))
	for b in _bekleyen:
		komutlar[0].merge(b, true)
	_bekleyen.clear()
	dunya.adim(S.DT, komutlar)
	# vitrinde tren hiç bitmesin
	if durum != "oyun":
		if dunya.durum != "yol":
			_vitrin()
		return
	for e in dunya.olaylar:
		_olay(e)

func _olay(e: Dictionary) -> void:
	sahne.olay(e)
	match e["tur"]:
		"ates":
			ses.cal("tufek" if int(e["o"]) >= 0 else "taret", -8.0 if int(e["o"]) >= 0 else -14.0, randf_range(0.92, 1.08))
		"isabet":
			ses.cal("isabet", -12.0)
		"oldu":
			ses.cal("oldu", -10.0, randf_range(0.85, 1.15))
		"bos":
			ses.cal("bos", -8.0)
		"dolum":
			ses.cal("dolum", -8.0)
		"kurek":
			ses.cal("kurek", -8.0, randf_range(0.9, 1.1))
		"tamir":
			ses.cal("tamir", -10.0)
		"tirmandi":
			ses.cal("hirilti", -8.0)
			arayuz.olay("", "Çatıya zombi çıktı!", P.KOTU, 1.2)
		"vuruldu":
			ses.cal("vuruldu", -6.0)
		"dustu_oyuncu":
			arayuz.olay("YERE DÜŞTÜN", "arkadaşın Sağ Shift / E ile kaldırabilir" if oyuncu_sayisi > 1 else "", P.KOTU, 2.0)
		"suru":
			ses.cal("suru", -8.0)
			arayuz.olay("SÜRÜ GELİYOR", "%d zombi arkadan koşuyor — basıncı artır" % int(e["n"]), P.KOTU, 2.2)
		"kopma":
			ses.cal("kopma", -4.0)
			var alt := ""
			if int(e["yolcu"]) > 0:
				alt = "%d yolcu kayboldu" % int(e["yolcu"])
			elif not e["kirildi"]:
				alt = "tren hafifledi"
			arayuz.olay("VAGON KIRILDI" if e["kirildi"] else "VAGON AYRILDI", alt, P.KOTU if e["kirildi"] else P.FENER, 2.2)
		"istasyon":
			ses.cal("istasyon", -6.0)
			ses.cal("duduk", -8.0)
			arayuz.olay(String(e["ad"]).to_upper() + " İSTASYONU", "Hurdayı harca, sonra Boşluk ile yola çık", P.FENER, 3.0)
		"yolcu":
			arayuz.olay("", "%d yolcu bindi" % int(e["n"]), P.PENCERE, 1.6)
		"kalkis":
			ses.cal("duduk", -6.0)
			arayuz.olay("YOLA ÇIKTIK", "Sıradaki: " + S.ISTASYON_ADLARI[dunya.ayak], P.FENER, 2.0)
		"satin":
			ses.cal("satin", -8.0)
		"canlandi":
			ses.cal("satin", -8.0, 0.8)
		"zafer", "yenilgi":
			_sonuc(e["tur"] == "zafer")

func _sonuc(zafer: bool) -> void:
	durum = "sonuc"
	ses.cal("zafer" if zafer else "yenilgi", -4.0)
	var yolcu: int = dunya.teslim if zafer else 0
	var yeni := false
	if zafer:
		kayit["zafer"] = int(kayit["zafer"]) + 1
		if yolcu > int(kayit["en_iyi_yolcu"]):
			kayit["en_iyi_yolcu"] = yolcu
			yeni = true
	if dunya.yol > float(kayit["en_uzak"]):
		kayit["en_uzak"] = dunya.yol
		yeni = true
	_kaydet()
	var ist: Dictionary = dunya.istatistik
	var dk := int(dunya.zaman) / 60
	var sn := int(dunya.zaman) % 60
	var alt := ""
	if zafer:
		alt = "Son Durak'a %d yolcuyla vardın." % yolcu
	else:
		var neden := "Lokomotif parçalandı." if dunya.loko_can <= 0.0 else "Herkes yere düştü."
		alt = "%s %.1f / %.1f km gidildi." % [neden, dunya.yol / 1000.0, float(S.ISTASYONLAR[-1]) / 1000.0]
	alt += "\nSüre %d:%02d · öldürülen %d · geride bırakılan %d · kopan vagon %d · kaybedilen yolcu %d" % [
		dk, sn, ist["oldurulen"], ist["geride_kalan"], ist["kopan_vagon"], ist["kaybedilen_yolcu"]]
	if yeni:
		alt += "\nYeni rekor!"
	arayuz.menu_goster("VARDIK!" if zafer else "HAT KESİLDİ", alt, [["Tekrar", "tekrar"], ["Ana menü", "menu"]],
		P.IYI if zafer else P.KOTU)

func _yukle() -> void:
	var c := ConfigFile.new()
	if c.load(KAYIT) != OK:
		return
	for k in kayit.keys():
		var v = c.get_value("kayit", k, kayit[k])
		if typeof(v) == typeof(kayit[k]):
			kayit[k] = v
	for k in ayar.keys():
		var v = c.get_value("ayar", k, ayar[k])
		if typeof(v) == TYPE_BOOL:
			ayar[k] = v

func _kaydet() -> void:
	var c := ConfigFile.new()
	for k in kayit.keys():
		c.set_value("kayit", k, kayit[k])
	for k in ayar.keys():
		c.set_value("ayar", k, ayar[k])
	c.save(KAYIT)
