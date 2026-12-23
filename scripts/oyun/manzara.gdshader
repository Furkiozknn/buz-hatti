shader_type canvas_item;
// Gök, dağlar, çamlar, kar zemini, ray ve yağan kar: ağlar bir kez kurulur (manzara.gd), kayma ve yağış burada hesaplanır.
// UV.x: parça türü, UV.y: sıra no.
uniform vec2 ekran = vec2(1280.0, 720.0);
uniform float zy = 576.0;          // zemin çizgisi
uniform float ol = 22.0;           // piksel / metre
uniform float kay = 0.0;           // yol
uniform float zaman = 0.0;
uniform float akis = 0.0;          // karın yatay kayması
uniform float yagis = 0.0;
uniform float tipi = 0.0;
uniform float cam = 1.0;
uniform vec4 tunel = vec4(1e6);    // iki tünelin ekran aralığı
uniform float tunel_y = 0.0;
uniform vec4 gok_ust : source_color;
uniform vec4 gok_alt : source_color;
const vec3 DAG = vec3(0.149, 0.200, 0.286);
const vec3 DAG_KAR = vec3(0.561, 0.627, 0.722);
const vec3 CAM = vec3(0.086, 0.137, 0.173);
const vec3 CAM_ACIK = vec3(0.122, 0.200, 0.251);
const vec3 KAR = vec3(0.867, 0.902, 0.933);
const vec3 KAR_GOLGE = vec3(0.624, 0.690, 0.769);
varying flat float tur;
varying vec4 renk;
varying vec4 a;                    // türe göre ara değerler

float karma(float i) { return fract(abs(sin(i * 12.9898) * 43758.5453)); }

float tepe(float u) {
	return sin(u) * 0.55 + sin(u * 1.9 + 1.7) * 0.3 + pow(max(0.0, sin(u * 0.7 + 0.5)), 6.0) * 0.6;
}

void vertex() {
	vec2 v = VERTEX;
	float i = UV.y;
	tur = floor(UV.x + 0.5);
	renk = vec4(1.0);
	a = vec4(v, 0.0, 0.0);
	if (tur < 0.5) {                      // gök
		VERTEX = vec2(-20.0 + v.x * (ekran.x + 40.0), -20.0 + v.y * (zy + 20.0));
		renk = mix(gok_ust, gok_alt, v.y);
	} else if (tur < 1.5) {               // yıldız
		float h = karma(i + 3.0);
		VERTEX = vec2(mod(i * 197.3, ekran.x), mod(i * 83.7, zy * 0.55)) + v * (1.4 + h * 1.3);
		renk.a = 0.25 + h * 0.3 + 0.2 * sin(zaman * 2.0 + i);
	} else if (tur < 2.5) {               // ay
		VERTEX = vec2(ekran.x * 0.36, ekran.y * 0.3) + v * 27.0;
	} else if (tur < 4.5) {               // dağ sırası
		float uzak = step(tur, 3.5);
		float olc = mix(0.014, 0.009, uzak), yuk = mix(120.0, 170.0, uzak), taban = zy - mix(30.0, 110.0, uzak);
		float x = -20.0 + v.x * (ekran.x + 60.0);
		float u = (x + kay * mix(2.2, 0.6, uzak)) * olc;
		float y = taban - (0.45 + 0.5 * tepe(u)) * yuk;
		float egim = (tepe(u + 0.05) - tepe(u - 0.05)) * 10.0;
		float alt = mix(y, zy, v.y);
		VERTEX = vec2(x, alt);
		a = vec4(alt - y, max(0.0, taban - yuk * 0.62 - y) * 0.75, egim, u / olc);
		renk.a = uzak;
	} else if (tur < 6.5) {               // çam: v.x -1..1 yarım genişlik, v.y yükseklik oranı
		float on = step(5.5, tur);
		float ara = mix(26.0, 78.0, on), k = kay * mix(7.0, 28.0, on);
		float no = floor(k / ara) + i;
		float h = karma(no);
		float b = (34.0 + h * 26.0) * mix(0.75, 1.9, on) * cam * step(0.55 * on, h);
		VERTEX = vec2(no * ara - k + h * 10.0 + v.x * b * 0.32, mix(zy - 8.0, ekran.y + 30.0, on) - v.y * b);
		vec3 c = mix(CAM_ACIK, CAM, on);
		renk = vec4(mix(c, c * 1.35, step(v.x, -0.01) * 0.6), mix(1.0, 0.94, on));
		renk.rgb = mix(renk.rgb, mix(DAG_KAR, KAR_GOLGE, on) * mix(0.72, 0.9, on), COLOR.r);
	} else if (tur < 7.5) {               // kar zemini
		VERTEX = vec2(-20.0 + v.x * (ekran.x + 40.0), mix(zy - 6.0, ekran.y + 20.0, v.y));
		a = vec4(VERTEX.x + kay * ol, VERTEX.y - zy, 0.0, 0.0);
	} else if (tur < 8.5) {               // travers
		float ara = 1.3 * ol;
		VERTEX = vec2(i * ara - mod(kay * ol, ara) + v.x * ol * 0.55, zy - 2.0 + v.y * 5.0);
		renk = vec4(mix(vec3(0.29, 0.25, 0.25), vec3(0.18, 0.15, 0.15), v.y), 1.0);
	} else if (tur < 9.5) {               // ray
		VERTEX = vec2(-20.0 + v.x * (ekran.x + 40.0), zy - 4.5 + v.y * 3.0);
		renk = vec4(mix(vec3(0.56, 0.62, 0.70), vec3(0.23, 0.26, 0.31), v.y), 1.0);
	} else if (tur < 10.5) {              // tipi perdesi
		VERTEX = vec2(-20.0) + v * (ekran + 40.0);
		renk = vec4(KAR, 0.16 * tipi);
	} else {                              // kar tanesi
		float z = 0.4 + 0.6 * karma(i * 3.0 + 1.0);
		vec2 g = ekran + vec2(20.0, 10.0);
		vec2 p = vec2(karma(i * 3.0 + 2.0) * g.x - akis * z - zaman * 30.0, karma(i * 3.0 + 3.0) * g.y + yagis * (40.0 + 50.0 * z));
		p.x += sin(zaman * 1.3 + i) * 6.0 * z;
		p = mod(p, g) - vec2(10.0, 5.0);
		bool ic = p.y > tunel_y && ((p.x > tunel.x && p.x < tunel.y) || (p.x > tunel.z && p.x < tunel.w));
		float boy = 2.6 * z + 1.6;
		vec2 n = v * boy;
		if (tipi > 0.5) n = vec2(v.x * 15.0 * z + v.y * 0.6, -v.x * 2.6 * z + v.y * (1.3 + z));
		VERTEX = ic && tipi < 0.5 ? vec2(-100.0) : p + n;
		renk.a = tipi > 0.5 ? 0.55 * z : 0.35 + 0.5 * z;
	}
}

void fragment() {
	vec4 c = renk;
	if (tur < 1.5) {
	} else if (tur < 2.5) {
		float r = length(a.xy) * 27.0;
		float leke = smoothstep(6.5, 4.0, length(a.xy * 27.0 - vec2(-7.0, 5.0))) + smoothstep(4.8, 2.6, length(a.xy * 27.0 - vec2(8.0, -6.0))) + smoothstep(3.6, 2.0, length(a.xy * 27.0 - vec2(3.0, 13.0)));
		c = vec4(vec3(0.910, 0.933, 0.965) * (1.0 - 0.10 * leke - 0.12 * smoothstep(0.1, 0.9, a.x * 0.6 + a.y * 0.6)), smoothstep(24.6, 23.2, r));
	} else if (tur < 4.5) {
		float uzak = renk.a;
		float isik = clamp(0.5 - a.z * 0.55, 0.0, 1.0);          // ay solda: sola bakan yamaç aydınlık
		float cizgi = a.y + a.y * 0.35 * sin(a.w * 0.16) * sin(a.w * 0.047 + 1.0);
		vec3 kaya = mix(DAG * (0.86 + 0.3 * isik), gok_alt.rgb, clamp(a.x / 190.0, 0.0, 1.0) * mix(0.35, 0.5, uzak));
		vec3 kar = DAG_KAR * (0.74 + 0.42 * isik);
		vec3 s = mix(kar, kaya, smoothstep(-2.0, 2.0, a.x - cizgi));
		c = vec4(mix(s, gok_alt.rgb, uzak * 0.42), 1.0);
	} else if (tur > 6.5 && tur < 7.5) {
		float d = a.y;
		float dalga = sin(a.x * 0.011) * 5.0 + sin(a.x * 0.027 + 2.0) * 2.5;
		vec3 s = mix(KAR_GOLGE * 0.92, KAR, smoothstep(0.1 * ol, 0.75 * ol, d + dalga * 0.4));
		s *= 1.0 - 0.09 * smoothstep(8.0, 0.0, abs(d - ol * 1.9 - dalga * 1.6)) * step(0.0, d - ol * 1.9 - dalga * 1.6);
		s = mix(s, s * vec3(0.80, 0.86, 0.95), smoothstep(ol * 1.5, ol * 7.0, d));
		c = vec4(mix(s, s * (0.75 + gok_alt.rgb * 0.6), 0.35), 1.0);
	} else if (tur > 10.5) {
		c.a *= tipi > 0.5 ? 1.0 - abs(a.x) : smoothstep(1.0, 0.35, length(a.xy));
	}
	COLOR = c;
}
