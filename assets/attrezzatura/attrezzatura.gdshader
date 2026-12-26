shader_type spatial;
// L'attrezzatura della gara (tappa 19): bersagli, sfere dei potenziamenti, capsule del bottino. Uno shader solo per vetro,
// metallo, gomma e vinile imbottito, senza luci della scena: sono cose che si devono riconoscere anche nel vicolo.
// Il foglio porta il bersaglio già illuminato (Blender), i simboli e una palla a specchio, che fa da riflesso.
//
// L'alfa del colore dice di che cosa è fatto il pezzo: 1 dipinto (il foglio per il colore), 0,75 metallo, 0,5 gomma,
// 0,25 palla di vetro col simbolo dentro, 0 vetro della capsula (il simbolo sta lungo l'asse: `UV2.y`).
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/disegno.gdshaderinc"

uniform sampler2D foglio : filter_linear_mipmap, repeat_disable;

const vec3 SOLE = vec3(-0.45, 0.80, 0.40);
varying flat vec4 pezzo;
varying vec3 al_sole;

void vertex() {
	pezzo = COLOR;
	al_sole = (MODEL_NORMAL_MATRIX * NORMAL);
}

// Il riflesso della palla a specchio, vista da chi guarda: `p` da -1 a 1.
vec3 specchio(vec2 p) {
	vec2 q = p * 0.96;
	q /= max(length(q) / 0.97, 1.0);
	return textureLod(foglio, vec2(640.0 + 128.0 + q.x * 128.0, 384.0 + 128.0 - q.y * 128.0) / 1024.0, 2.0).rgb;
}

// Il simbolo: la cella sta in `UV` (l'angolo in alto a sinistra).
float simbolo(vec2 cella, vec2 p) {
	vec2 q = clamp(p * 0.5 + 0.5, 0.01, 0.99);
	return texture(foglio, cella + vec2(q.x, 1.0 - q.y) * 0.1875).r;
}

void fragment() {
	vec3 colore = pezzo.rgb;
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(-VERTEX);
	vec3 destra = normalize(cross(vec3(0.0, 1.0, 0.0), v));
	vec2 p = vec2(dot(n, destra), dot(n, cross(v, destra)));
	float bordo = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	float luce = dot(normalize(al_sole), SOLE);
	vec3 c;
	if (pezzo.a > 0.9) {
		c = texture(foglio, UV).rgb * colore;
	} else if (pezzo.a > 0.62) {
		c = colore * (0.25 + 1.15 * specchio(p));
	} else if (pezzo.a > 0.38) {
		c = colore * (0.72 + 0.34 * luce) + specchio(p) * (0.04 + 0.25 * bordo * bordo);
	} else {
		bool palla = pezzo.a > 0.12;
		vec2 dentro = palla ? p : vec2(p.x, UV2.y);
		// Il vetro colorato è scuro in alto, dove entra la luce, e acceso in basso dall'altra parte, dove la raccoglie.
		float raccolta = smoothstep(-0.95, 0.85, 0.45 * p.x - p.y);
		float orlo = smoothstep(0.55, 1.0, palla ? length(p) : abs(p.x));
		c = colore * mix(0.62, 1.12, raccolta) * (1.0 - 0.42 * orlo) + 0.10 * raccolta * (1.0 - orlo);
		// Il simbolo sta nel mezzo, ingrandito dal vetro, con la sua ombra dietro.
		vec2 q = dentro * (palla ? 1.38 : 1.30);
		float segno = simbolo(UV, q);
		float ombra = simbolo(UV, q + vec2(0.10, 0.14));
		bool chiaro = dot(colore, vec3(0.30, 0.59, 0.11)) > 0.72;
		c = mix(c, colore * (chiaro ? 0.86 : 0.38), ombra * 0.55);
		c = mix(c, chiaro ? vec3(0.07, 0.10, 0.28) : vec3(0.98), segno);
		vec3 fuori = specchio(p);
		c += fuori * fuori * (0.10 + 0.85 * pow(bordo, 2.5)) + 0.75 * smoothstep(0.90, 1.0, fuori.r);
	}
	// Sotto l'uno: sopra ci va solo il dardo, che fa bagliore.
	ALBEDO = COME_SI_VEDE(clamp(c, 0.0, 0.98));
}
