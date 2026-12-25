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
var durum := "menu"            # menu | oyun | duraklat | sonuc | yardim | sahne
var _tik_bekle := false        # hikâyeyi geçen basış bırakılana dek ateş sayılmaz (yoksa ateş ipucu atlanıyordu)
var dokun: CanvasLayer        # telefon tuşları
var market: CanvasLayer            # menüde ve sonuçta depodaki hurdayla alışveriş
var ortak: CanvasLayer             # dil, ses seviyesi, paylaşma
var ara: CanvasLayer               # ara sahne bantları ve yazısı
var sahneler
var oyuncu_sayisi := 1
var fare_aktif := true
var botlar: Array = []          # otomatik oynatma için (oto.gd doldurur)
var hizli := 1                  # oto: adım çarpanı
var _birikim := 0.0
var _bekleyen: Array = []       # arayüzden gelen satın alma / kalkış
var _komur_soruldu := -1        # az kömürle kalkışın bir kez sorulduğu istasyon
var _tohum := 1
var kayit := {"en_iyi_yolcu": 0, "en_uzak": 0.0, "zafer": 0, "top_yol": 0.0, "top_oldurulen": 0, "loko": "kizil", "market": {}}
var ayar := {"ses": true, "muzik": true, "sarsinti": true}

func _ready() -> void:
	_yukle()
	sahne = Sahne.new()
	add_child(sahne)
	arayuz = Arayuz.new()
	add_child(arayuz)
	arayuz.sahne = sahne
	arayuz.secim.connect(_secim)
	dokun = preload("res://scripts/oyun/dokunmatik.gd").new()
	dokun.duzen = _dokun_duzen
	dokun.yerler = [Vector2(-104, -96), Vector2(-256, -74), Vector2(-388, -74), Vector2(-520, -74)]   # trenin altında tek sıra
	dokun.durak_yeri = Vector2(0.76, 0.0)
	dokun.cubuk = [KEY_A, KEY_D, 0, 0]
	dokun.fare_gecir = false
	add_child(dokun)
	ortak = preload("res://scripts/oyun/ortak.gd").new()
	ortak.taban = 0.6
	ortak.adres = "https://furkiozknn.github.io/buz-hatti/"
	ortak.kaynak = ["Abstraction · FREE Music Loop Bundle · tallbeard.itch.io · CC0", "Polar_34 · Ambient Sound Effects · polar-34.itch.io · CC0",
		"Work With Sounds (Konrad Gutkowski, Torsten Nilsson) · Wikimedia Commons · CC BY 4.0",
		"Work With Sounds (Technical Museum of Slovenia) · Wikimedia Commons · CC BY 4.0",
		"Dillon Becker · Super Dialogue Audio Pack · dillonbecker.itch.io · CC BY 4.0", "PhlegmLee · Horror Sound Pack · phlegmlee.itch.io · CC0",
		"rubberduck · 25 CC0 bang SFX · opengameart.org · CC0", "Ci · 400 Sounds Pack · ci.itch.io · CC0", "Anthousai, newagesoup · Freesound · CC0"]
	ortak.menude = func() -> bool: return durum in ["menu", "yardim", "duraklat"] and not market.acik
	ortak.alt_ekran = func() -> bool: return durum == "yardim"
	ortak.ana_menude = func() -> bool: return durum == "menu" and not market.acik
	ortak.ara_ver = _duraklat
	ortak.paylas = _paylas_metni
	ortak.kose = Vector2(1, 1)
	add_child(ortak)
	arayuz.parmak_sec(ortak.dokunma)
	_market_kur()
	ara = preload("res://scripts/oyun/ara_sahne.gd").new()
	add_child(ara)
	sahneler = preload("res://scripts/oyun/sahneler.gd").new(self)
	ses = Ses.new()
	add_child(ses)
	ses.acik = ayar["ses"]
	ses.muzik_acik = ayar["muzik"]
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
	dunya = Dunya.new(3, 1, kayit["loko"])
	dunya.boya = market.secili("boya")
	dunya.duman = market.secili("duman")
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
	var lk: Dictionary = S.LOKO[kayit["loko"]]
	if _acik_lokolar().size() > 1:
		alt += "\n%s: %s." % [lk["ad"], lk["bilgi"]]
	var sirada := _siradaki_loko()
	if sirada != "":
		alt += "\n" + _loko_sart(sirada)
	var s := [["Tek kişi", "tek"], ["İki kişi (aynı klavye)", "iki"], ["Nasıl oynanır", "yardim"], ["Hikâye", "hikaye"],
		["Ses: " + ("açık" if ayar["ses"] else "kapalı"), "ses", true], ["Müzik: " + ("açık" if ayar["muzik"] else "kapalı"), "muzik", true], ["Sarsıntı: " + ("açık" if ayar["sarsinti"] else "kapalı"), "sarsinti", true]]
	s.insert(2, ["Market  ·  %d hurda" % market.para(), "market"])
	if _acik_lokolar().size() > 1:
		s.insert(2, ["Lokomotif: %s" % lk["ad"], "loko"])
	if OS.has_feature("android"):      # tek ekranda iki klavye yok; çıkış geri tuşunda
		s.remove_at(1)
	elif not OS.has_feature("web"):
		s.append(["Çıkış", "cikis"])
	arayuz.menu_goster("BUZ HATTI", alt, s)

# --- market ---
func _market_kur() -> void:
	market = preload("res://scripts/oyun/market.gd").new()
	market.urunler = S.MARKET
	market.depo = kayit["market"]
	market.para_adi = "hurda"
	market.esikler = S.MARKET_ESIK
	market.puan = func() -> int: return int(float(kayit["top_yol"]) / S.PUAN_YOL) + int(kayit["top_oldurulen"]) / S.PUAN_ZOMBI + int(kayit["zafer"]) * S.PUAN_ZAFER
	market.basari = _basari
	market.para_yolu = "Kalan hurdanın onda biri, her istasyon 4, her yolcu 1 hurda getirir."
	market.puan_yolu = "Her 100 metre 1, her 5 zombi 1, Son Durak'a varış 40 puan. Seviye yükseldikçe yeni ürün açılır."
	market.kaydet = _kaydet
	market.yazi = arayuz.yazi_tipi
	market.renk = {"zemin": Color("#101828"), "kart": Color("#1a2438"), "kenar": Color("#3d4c69"), "yazi": P.YAZI, "soluk": Color("#b4c0d1"), "vurgu": P.FENER, "uyari": Color("#ff8a7a")}
	market.ses = func(ad: String) -> void: ses.cal({"al": "satin", "olmaz": "bos", "tus": "tus"}[ad], -7.0)
	market.simge = arayuz.urun_ciz
	market.kapaninca = func() -> void:
		arayuz.visible = true
		if durum == "menu":
			_vitrin()
			ana_menu()
	add_child(market)

## Efsane ürünün başarısı tamam mı.
func _basari(id: String) -> bool:
	return int(kayit[S.EFSANE[id][0]]) >= int(S.EFSANE[id][1])

func _efsaneler() -> Array:
	return S.MARKET.filter(func(u: Dictionary) -> bool: return u.get("kd", "") == "e" and _basari(u["id"])).map(func(u: Dictionary) -> String: return u["ad"])

## Sefere götürülenler: tek seferlikler çantadan çıkar. Otomatik turlar kayda dokunmaz.
func _getirilen() -> Dictionary:
	var c := {}
	if has_node("Oto"):
		return c
	for u: Dictionary in S.MARKET:
		var n: int = market.kullan(u["id"]) if u.get("tek", false) else market.adet(u["id"])
		if n > 0:
			c[u["id"]] = n
	_kaydet()
	return c

func _loko_acik(ad: String) -> bool:
	var sart: Array = S.LOKO[ad]["sart"]
	return sart.is_empty() or float(kayit[sart[0]]) >= float(sart[1])

func _acik_lokolar() -> Array:
	return S.LOKO_SIRA.filter(_loko_acik)

func _siradaki_loko() -> String:
	for ad in S.LOKO_SIRA:
		if not _loko_acik(ad):
			return ad
	return ""

## Kilitli lokomotifin nasıl açılacağı ve şimdiki ilerleme.
func _loko_sart(ad: String) -> String:
	var l: Dictionary = S.LOKO[ad]
	match l["sart"][0]:
		"top_yol":
			return "Sıradaki lokomotif %s: toplam %d km git (%.1f km oldu)" % [l["ad"], int(l["sart"][1] / 1000.0), float(kayit["top_yol"]) / 1000.0]
		"top_oldurulen":
			return "Sıradaki lokomotif %s: toplam %d zombi öldür (%d oldu)" % [l["ad"], int(l["sart"][1]), int(kayit["top_oldurulen"])]
	return "Sıradaki lokomotif %s: bir kez Son Durak'a var" % l["ad"]

func yeni_oyun(n: int, tohum: int = -1) -> void:
	_tik_bekle = true
	oyuncu_sayisi = n
	_tohum = tohum if tohum >= 0 else (_tohum * 7919 + 13) % 100000
	dunya = Dunya.new(_tohum, n, kayit["loko"], _getirilen())
	dunya.boya = market.secili("boya")
	dunya.duman = market.secili("duman")
	botlar = []
	sahne.kur(dunya)
	arayuz.d = dunya
	arayuz.hud_acik = true
	arayuz.menu_gizle()
	durum = "oyun"
	_birikim = 0.0
	_bekleyen.clear()
	_komur_soruldu = -1
	# [ipucu, onu bitiren olay]: her seferinde tek satır görünür
	var ipucu: Array = []
	if n == 2:
		ipucu = [["1P: A/D yürü, sol tık ateş, E kürek.   2P: oklar yürü, Enter ateş, Sağ Shift kürek.", ""],
			["Biri kabinde kürek atsın, öteki vagonları savunsun.", ""],
			["Tünelde eğilin: 1P S, 2P aşağı ok. Alçak tavan çatıyı süpürür.", "tunel_cikis"]]
	elif float(kayit["top_yol"]) < S.IPUCU_YOL:
		ipucu = [["E'yi basılı tut, kürek at: tren hızlanır. O sırada ateş edemezsin.", "kurek"],
			["Sürü yetişirse son vagona yürü: fareyle nişan al, sol tıkla ateş et.", "ates"],
			["Tünelde S'yi basılı tut, eğil: alçak tavan çatıdaki zombileri süpürür.", "tunel_cikis"]]
	arayuz.ipucu_ver(ipucu)
	arayuz.olay("YOLA ÇIKTIK", "Sıradaki durak: " + S.ISTASYON_ADLARI[0], P.FENER, 2.5)
	ses.cal("duduk", -4.0)

func _secim(ad: String) -> void:
	ses.cal("tus", -6.0)
	if ad.begins_with("satin:"):
		_bekleyen.append({"satin": ad.substr(6)})
		return
	if ad.begins_with("hat:"):
		_bekleyen.append({"hat": int(ad.substr(4))})
		return
	match ad:
		"tek", "iki":
			var n := 2 if ad == "iki" else 1
			if ara.ilk("giris"):
				sahneler.giris(yeni_oyun.bind(n))
			else:
				yeni_oyun(n)
		"hikaye":
			sahneler.giris(func() -> void:
				botlar = []
				ana_menu())
		"loko":
			var acik := _acik_lokolar()
			kayit["loko"] = acik[(acik.find(kayit["loko"]) + 1) % acik.size()]
			_kaydet()
			_vitrin()
			ana_menu()
			arayuz.menu_sec(1 if OS.has_feature("android") else 2)
		"market":
			arayuz.visible = false
			market.buyuk = arayuz.genis_telefon()
			market.ac()
		"tekrar":
			yeni_oyun(oyuncu_sayisi)
		"kalkis":
			if dunya.komur < dunya.gereken_komur() and dunya.hurda >= int(S.DUKKAN["komur"]["fiyat"]) and dunya.cati_temiz() and _komur_soruldu != dunya.ayak:
				_komur_soruldu = dunya.ayak
				ses.cal("bos", -4.0)
				arayuz.olay("KÖMÜR YETMEZ", "Yaklaşık %d gerekir, sende %d var. Yine de çıkmak için bir daha bas" % [dunya.gereken_komur(), dunya.komur], P.KOTU, 5.0)
			else:
				_bekleyen.append({"kalkis": true})
		"yardim":
			durum = "yardim"
			arayuz.menu_goster("NASIL OYNANIR",
				"Tren durmadan gider; arkasından sürü koşar. Hız basınca bağlı: kabinde kürek atınca basınç artar, kömür azalır. " +
				"Tren sürüden hızlıysa zombiler geride kalır; yavaşsa son vagona yapışıp vurur ve çatıya tırmanır. " +
				"Her vagon ve yolcu treni ağırlaştırır. Son vagonu ayırırsan tren hafifler, yolcular öne geçer; vagon kırılırsa yolcuları kaybolur. " +
				"İstasyonlarda hurdayla tamir, mermi, kömür ve yeni vagon alırsın; yeni yolcular biner. Amaç: Son Durak'a en çok yolcuyla varmak.\n" +
				"Tünel: alçak tavan çatıdaki zombileri süpürür; sen eğil ya da kabinde kürek at. İstasyonda sıradaki hattı seçersin; zor hattın ödülü olur.\n\n" +
				"1P: A/D yürü, fare nişan, sol tık ateş (J: otomatik nişanla ateş), E basılı: kürek/tamir/ayır, R doldur, S eğil.\n" +
				"2P: sol/sağ ok yürü, Enter ateş (otomatik nişan), Sağ Shift basılı: etkileşim, Nokta doldur, aşağı ok eğil.\n" +
				"Oyun kolu: sol çubuk yürü, sağ çubuk nişan, RT ateş, A etkileşim, B eğil, Y doldur.\nİstasyonda 1–7 satın al, Q hat değiştir, Boşluk yola çık. Esc duraklat.",
				[["Geri", "geri"]])
		"geri", "menu":
			if durum == "duraklat" and not has_node("Oto"):
				_kazanci_yaz()
			ana_menu()
		"devam":
			durum = "oyun"
			arayuz.menu_gizle()
		"ses":
			ayar["ses"] = not ayar["ses"]
			ses.acik = ayar["ses"]
			_kaydet()
			ana_menu()
		"muzik":
			ayar["muzik"] = not ayar["muzik"]
			ses.muzik_acik = ayar["muzik"]
			_kaydet()
			ana_menu()
		"sarsinti":
			ayar["sarsinti"] = not ayar["sarsinti"]
			sahne.sarsinti_acik = ayar["sarsinti"]
			_kaydet()
			ana_menu()
		"cikis":
			get_tree().quit()

## Oyun sonunda paylaşılacak cümle.
func _paylas_metni() -> String:
	if durum != "sonuc" or has_node("Oto"):
		return ""
	if dunya.teslim > 0:
		return "Buz Hattı'nda Son Durak'a %d yolcu ulaştırdım. Sen kaç kişi kurtarırsın?" % dunya.teslim
	return "Buz Hattı'nda sürüden %.1f km kaçabildim. Sen ne kadar gidersin?" % (dunya.yol / 1000.0)

## Telefonda ekranda görünecek tuşlar. İstasyonda dükkân dokunarak kullanılır, tuşlar kalkar; çatıda zombi varsa dövüş bitene dek kalır.
func _dokun_duzen() -> Array:
	if durum != "oyun" or arayuz.menu_acik() or (dunya.durum == "istasyon" and not arayuz.parmak_savas()) or has_node("Oto"):
		return []
	fare_aktif = false             # ateş otomatik nişanla
	return [{"ad": "Ateş", "tus": KEY_J}, {"ad": "Kürek", "tus": KEY_E}, {"ad": "Eğil", "tus": KEY_S}, {"ad": "Doldur", "tus": KEY_R}]

func _unhandled_input(e: InputEvent) -> void:
	if market.acik:
		return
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
			elif k == KEY_ESCAPE and durum in ["yardim", "sonuc"]:
				ana_menu()
			else:
				arayuz.menu_tus(k)
			return
		if durum == "oyun":
			if k == KEY_ESCAPE:
				_duraklat()
			elif dunya.durum == "istasyon":
				if k >= KEY_1 and k <= KEY_7:
					_secim("satin:" + arayuz.DUKKAN_SIRA[k - KEY_1])
				elif k == KEY_Q:
					_secim("hat:%d" % (dunya.hat_secili + 1))
				elif k == KEY_SPACE:
					_secim("kalkis")
	if e is InputEventJoypadButton and e.pressed:
		_kol_dugme((e as InputEventJoypadButton).button_index)

func _duraklat() -> void:
	if durum == "oyun" and not arayuz.menu_acik():
		durum = "duraklat"
		arayuz.menu_goster("DURAKLATILDI", "Ana menüye dönersen sefer biter, depoya %d hurda gider." % _depoya(), [["Devam", "devam"], ["Ana menü", "menu"]])

## Oyun koluyla menü ve istasyon: yön tuşları gezer, A seçer, Y hat değiştirir, Start duraklatır.
func _kol_dugme(b: JoyButton) -> void:
	fare_aktif = false
	if arayuz.menu_acik():
		match b:
			JOY_BUTTON_DPAD_UP:
				arayuz.menu_tus(KEY_UP)
			JOY_BUTTON_DPAD_DOWN:
				arayuz.menu_tus(KEY_DOWN)
			JOY_BUTTON_A:
				arayuz.menu_tus(KEY_ENTER)
			JOY_BUTTON_B, JOY_BUTTON_START:
				if durum == "duraklat":
					_secim("devam")
				elif durum in ["yardim", "sonuc"]:
					ana_menu()
		return
	if durum != "oyun":
		return
	if b == JOY_BUTTON_START:
		_duraklat()
	elif dunya.durum == "istasyon":
		match b:
			JOY_BUTTON_DPAD_UP:
				arayuz.dukkan_gez(-1)
			JOY_BUTTON_DPAD_DOWN:
				arayuz.dukkan_gez(1)
			JOY_BUTTON_A:
				_secim(arayuz.dukkan_secimi())
			JOY_BUTTON_Y:
				_secim("hat:%d" % (dunya.hat_secili + 1))

func _process(delta: float) -> void:
	arayuz.dokunmatik = dokun.aktif
	if arayuz.parmak != ortak.dokunma and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):      # basılan düğme parmağın altında yenilenmesin
		arayuz.parmak_sec(ortak.dokunma)
	if dunya == null:
		return
	if durum == "sahne":           # dünyayı sahnenin karesi oynatır
		ses.dongu(dunya.hiz, true)
		ses.muzik(true, 0.25, delta)
		return
	var oyunda := durum == "oyun" or durum == "menu" or durum == "yardim"
	if oyunda:
		_birikim += minf(delta, 0.1) * hizli
		while _birikim >= S.DT and durum != "sahne":
			_birikim -= S.DT
			_adim()
	sahne.fare_nisan = fare_aktif and botlar.is_empty()
	ses.dongu(dunya.hiz, durum == "oyun")
	var yakin := 0
	for z in dunya.zombiler:
		if z["durum"] == "cati" or z["durum"] == "carp" or z["durum"] == "tirman":
			yakin += 1
	ses.muzik(durum == "oyun", yakin / 6.0, delta)

func _adim() -> void:
	var komutlar: Array = []
	for i in dunya.oyuncular.size():
		if i < botlar.size() and botlar[i] != null:
			komutlar.append(botlar[i].komut(dunya))
		else:
			var o: Dictionary = dunya.oyuncular[i]
			komutlar.append(Girdi.komut(i, dunya, sahne.ekran(float(o["x"]), S.CATI + 1.3), sahne.get_global_mouse_position(), fare_aktif))
			if i == 0 and _tik_bekle:
				# parmakta ekran tuşu (J) ateş eder; fare emülasyonu orada kapanınca sol tık basılı kalmış görünür
				_tik_bekle = fare_aktif and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
				if _tik_bekle:
					komutlar[0]["ates"] = false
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
	if oyuncu_sayisi == 1 and not has_node("Oto"):
		for e in dunya.olaylar:
			if e["tur"] == "istasyon" and dunya.ayak == 0 and ara.ilk("istasyon"):
				sahneler.istasyon(Callable(self, "_sahne_bitti"))
			elif e["tur"] == "kalkis" and dunya.ayak == S.ISTASYONLAR.size() - 1 and ara.ilk("safak"):
				sahneler.safak(Callable(self, "_sahne_bitti"))

func _olay(e: Dictionary) -> void:
	sahne.olay(e)
	if e["tur"] != "ates" or int(e["o"]) >= 0:      # taretin atışı oyuncuyu saymaz
		arayuz.ipucu_oldu(e["tur"])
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
		"sargi":
			ses.cal("satin", -6.0, 0.8)
			arayuz.olay("AYAĞA KALKTIN", "Sargı çantası işe yaradı", P.IYI, 2.0)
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
			arayuz.olay(String(e["ad"]).to_upper() + " İSTASYONU",
				"Önce çatıdaki zombileri temizle" if arayuz.parmak_savas() else "Hurdayı harca, sonra Boşluk ile yola çık", P.FENER, 3.0)
		"yolcu":
			arayuz.olay("", "%d yolcu bindi" % int(e["n"]), P.PENCERE, 1.6)
		"tunel":
			ses.cal("duduk", -7.0, 1.25)
			arayuz.olay("TÜNEL!", "Eğil (S)" if oyuncu_sayisi < 2 else "Eğilin (1P: S, 2P: aşağı ok)", P.FENER, 2.6)
		"tunel_carpti":
			ses.cal("vuruldu", -3.0, 0.7)
			arayuz.olay("", "Tünel tavanı çarptı! S ile eğil" if int(e["o"]) == 0 else "Tünel tavanı 2P'ye çarptı! Aşağı ok ile eğil", P.KOTU, 1.6)
		"tunel_cikis":
			if int(e["n"]) > 0:
				ses.cal("satin", -6.0, 0.9)
				arayuz.olay("", "Tünel çatıyı süpürdü: %d zombi" % int(e["n"]), P.IYI, 2.0)
		"kalkis":
			ses.cal("duduk", -6.0)
			arayuz.olay("YOLA ÇIKTIK", "%s · sıradaki: %s" % [S.HAT[dunya.hat]["ad"], S.ISTASYON_ADLARI[dunya.ayak]], P.FENER, 2.4)
		"satin":
			ses.cal("satin", -8.0)
		"canlandi":
			ses.cal("satin", -8.0, 0.8)
		"zafer", "yenilgi":
			var zafer: bool = e["tur"] == "zafer"
			if not has_node("Oto") and (zafer or ara.ilk("yenilgi")):
				sahneler.son(zafer, _sonuc.bind(zafer))
			else:
				_sonuc(zafer)

func _sahne_bitti() -> void:
	_tik_bekle = true
	_birikim = 0.0

## Depoya gidecek hurda. Oynanmış ilk sefer marketin en ucuz ürününe yetecek kadarını getirir (bir kez).
func _depoya() -> int:
	var n: int = dunya.depo_kazanci()
	return maxi(n, S.ILK_SEFER - market.para()) if dunya.oynandi() and not market.depo.has("ilk") else n

## Seferin hurdasını, yolunu ve zombilerini kayda geçirir; yeni açılan lokomotifleri verir. Yarıda bırakılan sefer de sayılır.
func _kazanci_yaz(zafer := false) -> Array:
	var onceki_acik := _acik_lokolar()
	market.para_ekle(_depoya())
	if dunya.oynandi():
		market.depo["ilk"] = 1
	kayit["en_uzak"] = maxf(float(kayit["en_uzak"]), dunya.yol)
	kayit["top_yol"] = float(kayit["top_yol"]) + dunya.yol
	kayit["top_oldurulen"] = int(kayit["top_oldurulen"]) + int(dunya.istatistik["oldurulen"])
	if zafer and int(kayit["zafer"]) == 1:
		onceki_acik.erase("simsek")
	var yeni_loko: Array = _acik_lokolar().filter(func(a): return not a in onceki_acik)
	if not yeni_loko.is_empty():
		kayit["loko"] = yeni_loko[-1]
	_kaydet()
	return yeni_loko

func _sonuc(zafer: bool) -> void:
	durum = "sonuc"
	ses.cal("zafer" if zafer else "yenilgi", -4.0)
	var yolcu: int = dunya.teslim if zafer else 0
	var yeni := false
	var eski_puan: int = market.puan.call()
	var eski_efsane := _efsaneler()
	if zafer:
		kayit["zafer"] = int(kayit["zafer"]) + 1
		if yolcu > int(kayit["en_iyi_yolcu"]):
			kayit["en_iyi_yolcu"] = yolcu
			yeni = true
	if dunya.yol > float(kayit["en_uzak"]):
		kayit["en_uzak"] = dunya.yol
		yeni = true
	var ist: Dictionary = dunya.istatistik
	var depoya := _depoya()
	var yeni_loko := _kazanci_yaz(zafer)
	var dk := int(dunya.zaman) / 60
	var sn := int(dunya.zaman) % 60
	var alt := ""
	if zafer:
		alt = "Son Durak'a %d yolcuyla vardın." % yolcu
	else:
		var neden := "Lokomotif parçalandı." if dunya.loko_can <= 0.0 else "Herkes yere düştü."
		alt = "%s %.1f / %.1f km gidildi." % [neden, dunya.yol / 1000.0, float(S.ISTASYONLAR[-1]) / 1000.0]
	alt += "\nSüre %d:%02d · öldürülen %d (tünelde %d) · geride bırakılan %d · kopan vagon %d · kaybedilen yolcu %d" % [
		dk, sn, ist["oldurulen"], ist["tunel"], ist["geride_kalan"], ist["kopan_vagon"], ist["kaybedilen_yolcu"]]
	if yeni:
		alt += "\nYeni rekor!"
	alt += "\nDepoya %d hurda · Seviye %d" % [depoya, market.sev()]
	var acilan: Array = _efsaneler().filter(func(a: String) -> bool: return a not in eski_efsane) + market.acilanlar(eski_puan, market.puan.call())
	if not acilan.is_empty():
		alt += "\nMarkette yeni: %s" % ", ".join(acilan.slice(0, 3).map(func(a: String) -> String: return tr(a)))
	for a in yeni_loko:
		alt += "\nYENİ LOKOMOTİF: %s (%s)" % [S.LOKO[a]["ad"], S.LOKO[a]["bilgi"]]
	if yeni_loko.is_empty() and _siradaki_loko() != "":
		alt += "\n" + _loko_sart(_siradaki_loko())
	arayuz.menu_goster("VARDIK!" if zafer else "HAT KESİLDİ", alt, [["Tekrar", "tekrar"], ["Market", "market"], ["Ana menü", "menu"]],
		P.IYI if zafer else P.KOTU)

func _yukle() -> void:
	var c := ConfigFile.new()
	if c.load(KAYIT) != OK:
		return
	for k in kayit.keys():
		var v = c.get_value("kayit", k, kayit[k])
		if typeof(v) == typeof(kayit[k]):
			kayit[k] = v
	if not S.LOKO.has(kayit["loko"]) or not _loko_acik(kayit["loko"]):
		kayit["loko"] = "kizil"
	for k in ayar.keys():
		var v = c.get_value("ayar", k, ayar[k])
		if typeof(v) == TYPE_BOOL:
			ayar[k] = v

func _kaydet() -> void:
	if has_node("Oto"):
		return
	var c := ConfigFile.new()
	for k in kayit.keys():
		c.set_value("kayit", k, kayit[k])
	for k in ayar.keys():
		c.set_value("ayar", k, ayar[k])
	c.save(KAYIT)
