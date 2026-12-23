shader_type canvas_item;
// Tren ağı bir kez kurulur (tren_ag.gd). Tekerlek köşelerinde UV = (100 + dx, dy): merkezden uzaklık, burada döner.
uniform float don = 0.0;
uniform float dy = 0.0;            // gövdenin sallantısı
void vertex() {
	if (UV.x > 50.0) {
		vec2 o = UV - vec2(100.0, 0.0);
		float c = cos(don), s = sin(don);
		VERTEX += vec2(o.x * c - o.y * s, o.x * s + o.y * c) - o;
	} else {
		VERTEX.y -= dy;
	}
}
