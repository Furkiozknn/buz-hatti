extends SceneTree
## Simülasyon testleri: godot --headless --script res://tests/test_cekirdek.gd

const Dunya = preload("res://scripts/sim/dunya.gd")
const S = preload("res://scripts/sim/sabit.gd")

var gecen := 0
var kalan := 0

func _init() -> void:
	_t_belirlenimci()
	_t_kurek_basinc()
	_t_kurekte_ates_yok()
	_t_kutle_hiz()
	_t_istasyon()
	_t_dukkan()
	_t_ayirma_yolcu()
	_t_kirilma_yolcu()
	_t_hizlaninca_duser()
	_t_ates_isabet()
	_t_cati_saldiri()
	_t_taret()
	_t_dolum()
	_t_canlandir()
	_t_zafer()
	_t_tekme()
	_t_istasyonda_yenilgi()
	_t_kazan()
	_t_tunel()
	_t_tunel_supurur()
	_t_hat()
	_t_loko()
	_t_market()
	_t_parmak()
	_t_ipucu()
	_t_ilk_yan()
	print("SONUC: %d gecti, %d kaldi" % [gecen, kalan])
	quit(0 if kalan == 0 else 1)

func ok(kosul: bool, ad: String) -> void:
	if kosul:
		gecen += 1
	else:
		kalan += 1
		print("KALDI: ", ad)

func _bos(n := 1) -> Array:
	var a: Array = []
	for i in n:
		a.append({})
	return a

func _t_belirlenimci() -> void:
	var a := Dunya.new(7)
	var b := Dunya.new(7)
	for i in 3000:
		var k := [{"hareket": sin(i * 0.01), "ates": i % 7 == 0, "nisan": Vector2(-1, -0.2), "etkilesim": i % 300 < 100}]
		a.adim(S.DT, k)
		b.adim(S.DT, k.duplicate(true))
	ok(a.yol == b.yol and a.zombiler.size() == b.zombiler.size() and a.hurda == b.hurda, "belirlenimci")

func _t_kurek_basinc() -> void:
	var d := Dunya.new(1)
	d.oyuncular[0]["x"] = -6.0
	var b0 := d.basinc
	var k0 := d.komur
	for i in 90:
		d.adim(S.DT, [{"etkilesim": true}])
	ok(d.komur == k0 - 2 and d.basinc > b0 + 0.15, "kurek basinci artirir, komur harcar")

func _t_kurekte_ates_yok() -> void:
	var d := Dunya.new(1)
	d.oyuncular[0]["x"] = -6.0
	d.adim(S.DT, [{"etkilesim": true, "ates": true}])
	ok(d.istatistik["ates"] == 0, "kurek sallarken ates edilmez")

func _t_kutle_hiz() -> void:
	var d := Dunya.new(1)
	var h1 := d.hedef_hiz()
	d.vagonlar.append({"tur": "zirh", "can": 190.0, "can_max": 190.0, "yolcu": 2})
	ok(d.hedef_hiz() < h1, "vagon eklemek treni yavaslatir")

func _t_istasyon() -> void:
	var d := Dunya.new(2)
	d.yol = S.ISTASYONLAR[0] - 1.0
	d.zombiler.clear()
	d._zombi_ekle("yuruyen", d.arka() - 5.0, "kos", 6.0)
	for i in 120:
		d.adim(S.DT, _bos())
	ok(d.durum == "istasyon", "istasyona varilir")
	ok(d.zombiler.is_empty(), "istasyonda yerdeki zombiler kalir")
	ok(d.yola_cik() and d.ayak == 1 and d.durum == "yol", "yola cikilir")

func _t_dukkan() -> void:
	var d := Dunya.new(3)
	d.durum = "istasyon"
	d.hurda = 30
	var n := d.vagonlar.size()
	ok(d.satin_al("vagon_taret") and d.vagonlar.size() == n + 1 and d.hurda == 8, "vagon satin alinir")
	ok(not d.satin_al("vagon_zirh"), "parasi yetmeyen alinamaz")

func _t_ayirma_yolcu() -> void:
	var d := Dunya.new(4)
	d.zombiler.clear()
	d.vagonlar[0]["yolcu"] = 2
	d.vagonlar[1]["yolcu"] = 3
	d.oyuncular[0]["x"] = d.ayirma_x()
	for i in 70:
		d.adim(S.DT, [{"etkilesim": true}])
	ok(d.vagonlar.size() == 1 and d.vagonlar[0]["yolcu"] == 5, "elle ayirmada yolcular one gecer")
	ok(d.hedef_hiz() > 0.0, "ayirma sonrasi hiz")

func _t_kirilma_yolcu() -> void:
	var d := Dunya.new(5)
	d.vagonlar[1]["yolcu"] = 4
	d._vagon_hasar(1, 999.0)
	ok(d.vagonlar.size() == 1 and d.istatistik["kaybedilen_yolcu"] == 4, "kirilan vagonun yolculari kaybolur")

func _t_hizlaninca_duser() -> void:
	var d := Dunya.new(6)
	d.zombiler.clear()
	d._zombi_ekle("yuruyen", d.arka(), "carp", 6.5)
	d.hiz = 10.0
	d.basinc = 1.0
	d._zombi_adim(S.DT)
	ok(d.zombiler[0]["durum"] == "kos", "hizli tren arkadaki zombiyi dusurur")

func _t_ates_isabet() -> void:
	var d := Dunya.new(8)
	d.zombiler.clear()
	var o: Dictionary = d.oyuncular[0]
	d._zombi_ekle("kosucu", float(o["x"]) - 8.0, "cati", 0.0)
	d.zombiler[0]["y"] = S.CATI
	var h := d.hurda
	d.adim(S.DT, [{"ates": true, "nisan": Vector2(-1, -0.05)}])
	ok(d.istatistik["oldurulen"] == 1 and d.hurda == h + 1, "ates isabet eder, hurda verir")

func _t_cati_saldiri() -> void:
	var d := Dunya.new(9)
	d.zombiler.clear()
	var o: Dictionary = d.oyuncular[0]
	d._zombi_ekle("iri", float(o["x"]) - 0.5, "cati", 0.0)
	d.zombiler[0]["y"] = S.CATI
	for i in 120:
		d._cati_zombileri(S.DT)
	ok(float(o["can"]) < S.OYUNCU_CAN, "catidaki zombi oyuncuya vurur")

func _t_taret() -> void:
	var d := Dunya.new(10)
	d.zombiler.clear()
	d.vagonlar[1]["tur"] = "taret"
	var c := Dunya.vagon_bas(1) - S.VAGON_BOY * 0.5
	d._zombi_ekle("kosucu", c - 5.0, "carp", 99.0)
	d._taretler(S.DT)
	ok(d.zombiler[0].get("olu", false), "taret yakindaki zombiyi vurur")

func _t_dolum() -> void:
	var d := Dunya.new(11)
	d.oyuncular[0]["sarjor"] = 0
	var m := d.mermi
	for i in 100:
		d.adim(S.DT, [{"dolum": i == 0}])
	ok(d.oyuncular[0]["sarjor"] == S.SARJOR and d.mermi == m - S.SARJOR, "sarjor dolar")

func _t_canlandir() -> void:
	var d := Dunya.new(12, 2)
	d.zombiler.clear()
	d.oyuncular[1]["durum"] = "yerde"
	d.oyuncular[1]["x"] = d.oyuncular[0]["x"]
	for i in 130:
		d.adim(S.DT, [{"etkilesim": true}, {}])
	ok(d.oyuncular[1]["durum"] == "ayakta", "arkadas canlandirilir")

func _t_zafer() -> void:
	var d := Dunya.new(13)
	d.ayak = S.ISTASYONLAR.size() - 1
	d.yol = S.ISTASYONLAR[-1] - 0.5
	for i in 60:
		d.adim(S.DT, _bos())
	ok(d.durum == "zafer" and d.teslim == d.yolcu_sayisi(), "son istasyonda zafer")

func _t_tekme() -> void:
	var d := Dunya.new(14)
	d.zombiler.clear()
	d.mermi = 0
	d.oyuncular[0]["sarjor"] = 0
	var o: Dictionary = d.oyuncular[0]
	d._zombi_ekle("yuruyen", float(o["x"]) - 1.0, "cati", 0.0)
	d.zombiler[0]["y"] = S.CATI
	d._oyuncu(0, {"ates": true}, S.DT)
	ok(d.zombiler[0]["durum"] == "kos", "mermisiz tekme zombiyi catidan iter")

func _t_istasyonda_yenilgi() -> void:
	var d := Dunya.new(15)
	d.durum = "istasyon"
	d.oyuncular[0]["durum"] = "yerde"
	d.adim(S.DT, _bos())
	ok(d.durum == "yenilgi", "istasyonda herkes duserse yenilgi")

func _tunel_dunya(n: int) -> Dunya:
	var d := Dunya.new(n)
	d.zombiler.clear()
	d.tuneller = [{"bas": d.yol + 4.0, "son": d.yol + 24.0, "haber": false, "supuren": 0, "bitti": false}]
	return d

func _t_tunel() -> void:
	var d := _tunel_dunya(20)
	var e := _tunel_dunya(20)
	var kur := _tunel_dunya(20)
	d.oyuncular[0]["x"] = -12.0
	e.oyuncular[0]["x"] = -12.0
	kur.oyuncular[0]["x"] = -6.0
	var haber := false
	for i in 240:
		d.adim(S.DT, _bos())
		for o in d.olaylar:
			haber = haber or o["tur"] == "tunel"
		e.adim(S.DT, [{"egil": true, "ates": true}])
		kur.adim(S.DT, [{"etkilesim": true}])
	ok(haber, "tunel onceden haber verir")
	ok(float(d.oyuncular[0]["can"]) <= S.OYUNCU_CAN - S.TUNEL_HASAR, "ayakta duran tavana carpar")
	ok(float(e.oyuncular[0]["can"]) == S.OYUNCU_CAN and e.istatistik["ates"] == 0, "egilen carpmaz, egikken ates edemez")
	ok(float(kur.oyuncular[0]["can"]) == S.OYUNCU_CAN, "kabinde kurek atan carpmaz")

func _t_tunel_supurur() -> void:
	var d := _tunel_dunya(21)
	d.oyuncular[0]["x"] = -6.0
	for k in 3:
		d._zombi_ekle("iri" if k == 0 else "yuruyen", -20.0 - k, "cati", 0.0)
		d.zombiler[-1]["y"] = S.CATI
	d._zombi_ekle("yuruyen", d.arka(), "carp", 99.0)
	for i in 200:
		d.adim(S.DT, [{"egil": true}])
	ok(d.istatistik["tunel"] == 2, "tunel cati zombilerini supurur")
	var iri_can := -1.0
	for z in d.zombiler:
		if z["tur"] == "iri" and z["durum"] == "cati":
			iri_can = z["can"]
	ok(iri_can == 3.0, "iri tunelden bir kez hasar alir")

func _t_hat() -> void:
	var d := Dunya.new(22)
	ok(d.tuneller.size() == 1, "ilk yolda ogretici tunel")
	d.yol = S.ISTASYONLAR[0] - 1.0
	for i in 120:
		d.adim(S.DT, _bos())
	ok(d.hat_secenek.size() == 2 and d.hat_secenek[0] != d.hat_secenek[1], "istasyon iki farkli hat sunar")
	d.hat_secenek = ["ova", "dag"]
	d.adim(S.DT, [{"hat": 1}])
	d.zombiler.clear()
	d.adim(S.DT, [{"kalkis": true}])
	ok(d.hat == "dag" and d.tuneller.size() == 4, "secilen hat uygulanir")
	var iyi := true
	for t in d.tuneller:
		iyi = iyi and float(t["bas"]) > S.ISTASYONLAR[0] + 150.0 and float(t["son"]) < S.ISTASYONLAR[1] - 60.0
	ok(iyi, "tuneller istasyondan uzak")
	var h := d.hurda
	d.yol = S.ISTASYONLAR[1] - 0.5
	d.zombiler.clear()
	for i in 60:
		d.adim(S.DT, _bos())
	ok(d.durum == "istasyon" and d.hurda >= h + 14, "zor hattin odulu gelir")

func _t_loko() -> void:
	for ad in S.LOKO_SIRA:
		var d := Dunya.new(5, 1, ad)
		ok(d.loko_can == S.LOKO[ad]["can"] and d.vagonlar[1]["tur"] == S.LOKO[ad]["ikinci"], "lokomotif kurulur: " + ad)
		d.durum = "istasyon"
		d.hurda = 50
		d.loko_can = 10.0
		d.satin_al("tamir")
		ok(d.loko_can == S.LOKO[ad]["can"], "tamir kendi canina doldurur: " + ad)
	ok(Dunya.new(5, 1, "ruzgar").kutle() < Dunya.new(5).kutle() and Dunya.new(5, 1, "kale").kutle() > Dunya.new(5).kutle(), "agirliklar farkli")
	ok(Dunya.new(5, 1, "yok").loko == "kizil", "bilinmeyen lokomotif varsayilana doner")

func _t_market() -> void:
	var m = preload("res://scripts/oyun/market.gd").new()
	var puan := [0]
	m.urunler = S.MARKET
	m.esikler = S.MARKET_ESIK
	m.puan = func() -> int: return puan[0]
	var kimlik := {}
	for u in S.MARKET:
		kimlik[u["id"]] = true
		if u["fiyat"] is Array:
			ok(u["fiyat"].size() == u["sinir"] and u["sev"].size() == u["sinir"], "kademeler tam " + u["id"])
	ok(kimlik.size() == S.MARKET.size(), "ürün kimlikleri tek")
	m.depo = {"para": 13}
	ok(m.al("sandik") and m.al("sandik") and m.para() == 1 and not m.al("sandik"), "elde en çok iki sandık")
	ok(m.engel(m.urun("kazan")) == "para", "hurda yetmezse alınmaz")
	m.para_ekle(500)
	ok(m.engel(m.urun("duduk")) == "sev" and not m.al("duduk"), "seviye kilidi")
	puan[0] = S.MARKET_ESIK[0]
	ok(m.al("kemer") and m.engel(m.urun("kemer")) == "sev" and m.al("boya_gece") and m.secili("boya") == "boya_gece", "kademe ve boya")
	# efsane ürün parayla değil başarıyla açılır
	var kyt := {"zafer": 0, "en_iyi_yolcu": 0}
	m.basari = func(id: String) -> bool: return kyt[S.EFSANE[id][0]] >= S.EFSANE[id][1]
	var once: int = m.para()
	ok(m.engel(m.urun("boya_kutup")) == "kosul" and not m.al("boya_kutup"), "efsane ürün parayla alınmaz")
	kyt["zafer"] = 1
	kyt["en_iyi_yolcu"] = 14
	ok(m.al("boya_kutup") and m.para() == once and m.secili("boya") == "boya_kutup" and not m.al("duman_kutup"), "varınca boya parasız gelir")
	kyt["en_iyi_yolcu"] = 15
	ok(m.al("duman_kutup") and m.secili("duman") == "duman_kutup", "15 yolcuyla duman gelir")
	ok(S.MARKET.all(func(u: Dictionary) -> bool: return m.KD.has(u.get("kd", "")) and (u.get("kd", "") == "e") == u.has("kosul") and u.has("kd") == u.get("ozel", false) and (u.get("kd", "") == "e") == S.EFSANE.has(u["id"])), "kademeler geçerli")
	ok(m.kullan("sandik") == 2 and m.adet("sandik") == 0 and m.adet("kemer") == 1, "tek seferlik harcanır")
	m.free()
	# etkiler
	var a := Dunya.new(3)
	var b := Dunya.new(3, 1, "kizil", {"sandik": 2, "kemer": 1, "kazan": 1, "erken": 1, "kiralik": 1, "sarjor": 2, "yelek": 1, "sac": 2, "sargi": 1, "kurek": 1})
	ok(b.mermi == a.mermi + 110 and b.basinc == 1.0 and b.yolcu_sayisi() == 6 and b.vagonlar.size() == 3 and b.vagonlar[2]["tur"] == "taret", "sefer başı ürünleri")
	ok(b.oyuncular[0]["sarjor"] == 14 and b.can_max == 120.0 and b.loko_can == a.loko_can + 80.0, "şarjör, yelek, sac")
	ok(a.mermi == 150 and a.can_max == S.OYUNCU_CAN and a.sarjor_max == S.SARJOR and a.vagonlar.size() == 2, "market boşsa oyun aynı")
	b.oyuncular[0]["can"] = 0.0
	b._yere_dus(b.oyuncular[0], 0)
	ok(b.oyuncular[0]["durum"] == "ayakta" and b.oyuncular[0]["can"] == S.SARGI_CAN, "sargı bir kez kaldırır")
	b._yere_dus(b.oyuncular[0], 0)
	ok(b.oyuncular[0]["durum"] == "yerde", "sargı bitince düşer")
	for d in [a, Dunya.new(3, 1, "kizil", {"kurek": 1})]:
		d.oyuncular[0]["x"] = -6.0
		var b0: float = d.basinc
		while d.istatistik["kurek"] < 1:
			b0 = d.basinc
			d.adim(S.DT, [{"etkilesim": true}])
		ok(absf(d.basinc - b0 - S.KUREK_BASINC * (1.25 if d.guc("kurek") > 0 else 1.0)) < 0.002, "kürek gücü")
	var c := Dunya.new(3, 1, "kizil", {"far": 1, "diken": 1})
	c.hat = "tipi"
	a.hat = "tipi"
	ok(c.menzil_carpan() == 1.0 and is_equal_approx(a.menzil_carpan(), 0.7), "sis farı")
	c.zombiler.clear()
	c._zombi_ekle("kosucu", c.arka(), "carp", 30.0)
	for i in 150:
		c._zombi_adim(S.DT)
	ok(c.istatistik["oldurulen"] == 1, "dikenli tampon")
	a.hurda = 57
	a.ayak = 2
	a.durum = "yenilgi"
	ok(a.depo_kazanci() == 5 + 8, "yarım kalan seferin deposu")
	a.durum = "zafer"
	a.ayak = 4
	a.teslim = 12
	ok(a.depo_kazanci() == 5 + 20 + 12, "varan seferin deposu")
	var bos := Dunya.new(1, 1)
	bos.hurda += 6
	ok(bos.depo_kazanci() == 0, "ilk istasyondan once beklemek hurda getirmez")
	bos.hurda += 20
	ok(bos.depo_kazanci() == 2, "ilk istasyondan once kazanilan hurda sayilir")
	ok(not bos.oynandi(), "beklemek oynamak sayilmaz")
	bos.istatistik["kurek"] = 1
	bos.istatistik["oldurulen"] = 1
	ok(bos.oynandi(), "kurek atip zombi olduren oynamis sayilir")
	var ucuz := 999
	for u: Dictionary in S.MARKET:
		if int(u["sev"][0] if u["sev"] is Array else u["sev"]) == 1 and not u.has("kosul"):
			ucuz = mini(ucuz, int(u["fiyat"][0] if u["fiyat"] is Array else u["fiyat"]))
	ok(ucuz == S.ILK_SEFER, "ilk sefer en ucuz urune yeter")

func _t_kazan() -> void:
	# kazan doluyken kömür yanmaz, yer açılınca yanar
	var kz := Dunya.new(1, 1)
	kz.basinc = 1.0
	kz.oyuncular[0]["x"] = (S.KABIN.x + S.KABIN.y) * 0.5
	var k0: int = kz.komur
	for i in 180:
		kz.adim(S.DT, [{"etkilesim": true}])
	ok(kz.komur == k0 and kz.oyuncular[0]["kurek"], "dolu kazan komur yakmaz")
	for i in 900:
		kz.zombiler.clear()
		kz.adim(S.DT, [{"etkilesim": true}])
	ok(kz.komur < k0 and k0 - kz.komur <= 4 and kz.basinc > 0.85, "yer acilinca kurek atilir (%d komur, basinc %.2f)" % [k0 - kz.komur, kz.basinc])
	# istasyonda kömür hesabı: 10 kömür yetmez, tipi hattı daha çok ister
	kz.durum = "istasyon"
	kz.hat_secenek = ["ova", "tipi"]
	kz.komur = 10
	kz.hat_secili = 0
	var gk: int = kz.gereken_komur()
	kz.hat_secili = 1
	print("kazan: 18 sn'de %d komur; sonraki yol %d, tipide %d" % [kz.istatistik["kurek"], gk, kz.gereken_komur()])
	ok(gk > 14 and gk <= 30 and kz.gereken_komur() > gk, "yol icin gereken komur (%d, tipide %d)" % [gk, kz.gereken_komur()])

func _t_parmak() -> void:
	# istasyon satırları: klavyeyle numaralı ve dar, parmakla büyük ve klavye işaretsiz
	var a = preload("res://scripts/oyun/arayuz.gd").new()
	a._ready()
	a.d = Dunya.new(3)
	a.d.durum = "istasyon"
	a.d.hat_secenek = ["ova", "tipi"]
	for p: bool in [false, true, false]:
		a.parmak_sec(p)
		a._dukkan_guncelle()
		var satir: Array = a._dukkan_dugme.values() + a._hat_dugme
		var isaretli: int = satir.filter(func(b: Button) -> bool: return b.text.begins_with("Q  [") or b.text.left(1).is_valid_int()).size()
		var boy: float = satir.map(func(b: Button) -> float: return b.custom_minimum_size.y).min()
		ok(isaretli == (0 if p else satir.size()) and (boy >= 60.0) == p, "istasyon satirlari, parmak %s: %d isaretli, boy %d" % [p, isaretli, boy])
		# panel yeni açıldı: parmakla ilk saniye dokunuş yutulur, klavye ve fareyle beklenmez
		a.d.durum = "yol"
		a._dukkan_guncelle()
		a.d.durum = "istasyon"
		a._dukkan_guncelle()
		var yeni: bool = a._dukkan_kapak.visible
		a._dukkan_ms -= 1100
		a._dukkan_guncelle()
		ok(yeni == p and not a._dukkan_kapak.visible, "istasyon kapagi, parmak %s" % p)
		# çatıda zombi varken parmakla dövüşülebilmeli: ekran tuşları durur, geniş panel çatı temizlenince açılır
		var ana = preload("res://scripts/ana.gd").new()
		ana.arayuz = a
		ana.dunya = a.d
		ana.durum = "oyun"
		a.d._zombi_ekle("yuruyen", -8.0, "cati", 0.0)
		a._dukkan_guncelle()
		var tuslar: Array = ana._dokun_duzen().map(func(t: Dictionary) -> int: return t["tus"])
		ok((KEY_J in tuslar) == p and a._dukkan.visible == not p, "catida zombi, parmak %s: %d tus, panel %s" % [p, tuslar.size(), a._dukkan.visible])
		a.d.zombiler.clear()
		a._dukkan_guncelle()
		ok(ana._dokun_duzen().is_empty() and a._dukkan.visible and a._dukkan_kapak.visible == p, "cati temiz, parmak %s: tuslar kalkar, panel acilir" % p)
		ana.free()
	a.free()

func _t_ipucu() -> void:
	# açılış ipuçları tek tek görünür: yapılan iş ipucunu kapatır, önceden yapılanınki hiç gösterilmez
	var a = preload("res://scripts/oyun/arayuz.gd").new()
	a._ready()
	a.ipucu_ver([["bir", "kurek"], ["iki", "ates"], ["uc", "tunel_cikis"]])
	a.ipucu_oldu("ates")
	ok(a._ipucu_i == 0 and a.ipucu_t > 8.0, "baska is ilk ipucunu kapatmaz")
	a.ipucu_oldu("kurek")
	ok(a._ipucu_i == 0 and a.ipucu_t > 0.0 and a.ipucu_t < 1.0, "yapilan is ipucunu kapatir")
	a._ipucu_ilerle()
	ok(a._ipucu_i == 2 and a.ipucu_t > 8.0, "onceden yapilan isin ipucu atlanir")
	a._ipucu_ilerle()
	ok(a.ipucu_t == 0.0, "ipuclari biter")
	a.ipucu_ver([])
	a.ipucu_oldu("kurek")
	ok(a.ipucu_t == 0.0, "deneyimli oyuncuda ipucu yok")
	a.free()

func _t_ilk_yan() -> void:
	var d := Dunya.new(5)
	var ilk := -1.0
	for i in 1200:
		d.adim(S.DT, _bos())
		if ilk < 0.0 and d.zombiler.any(func(z: Dictionary) -> bool: return z["durum"] == "yan"):
			ilk = i * S.DT
	ok(ilk > S.ILK_YAN - 0.1 and ilk < S.ILK_YAN + 12.0, "ilk yan zombi %.1f sn" % ilk)
