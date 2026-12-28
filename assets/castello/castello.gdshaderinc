// **Il castello, con la luce contata sul posto** (tappa 23). Nel paese la luce è tutta cotta e la fotografia si moltiplica e basta;
// qui il sole è vero, punto per punto: rilievo e ruvidità vengono da `rilievi`, e l'ombra da una mappa cotta una volta sola,
// vista dal sole (`sole_vicino`, un centimetro a punto; `sole_tutto` per il resto). Di cotto nei vertici c'è la luce del cielo e quella che rimbalza.
// `LIVELLO` lo mette `AltoLivello` davanti al codice: 0 base, 1 alto, 2 massimo.
#ifndef LIVELLO
#define LIVELLO 1
#endif
// Ogni tecnica si può spegnere da sola (`SENZA_…`, che `AltoLivello.varia` mette davanti al codice): serve a pesarla sullo stesso scatto.
#if LIVELLO > 0
#ifndef SENZA_GRANA
#define GRANA
#endif
#ifndef SENZA_LUCIDO
#define LUCIDO
#endif
#ifndef SENZA_POLVERE
#define POLVERE
#endif
#ifndef SENZA_TERRE
#define QUATTRO_TERRE
#endif
#ifndef SENZA_MORBIDA
#define OMBRA_MORBIDA
#endif
#endif
#include "res://assets/disegno.gdshaderinc"

const vec3 SOLE = vec3(0.45485528, 0.65808848, 0.60002185); // verso il sole; `sole.py` è la fonte
const vec3 SOLE_X = vec3(0.79690463, 0.0, -0.60410513);
const vec3 SOLE_Y = vec3(-0.39755463, 0.7529406, -0.52443376);
const float SOLE_BASSO = -70.0;
const float SOLE_ALTO = 90.0;
const vec3 COLORE_SOLE = vec3(1.0, 0.905, 0.765);
const float LUCE_MASSIMA = 2.0;
const vec3 COLORE_ARIA = vec3(0.47, 0.545, 0.64);

uniform sampler2D sole_vicino : filter_nearest, repeat_disable;
uniform sampler2D sole_tutto : filter_nearest, repeat_disable;
#ifdef SOGLIA
// Per ogni due per due punti di `sole_vicino`: quanto i vicini stanno al massimo sopra e sotto (`soglia.py`). Dove le nove letture direbbero tutte la
// stessa cosa ne basta una, e il risultato è lo stesso; le altre otto si fanno solo sull'orlo di un'ombra.
uniform sampler2D sole_soglia : filter_nearest, repeat_disable;
#endif
uniform vec4 quadro_vicino; // l'angolo in basso, e uno diviso la misura
uniform vec4 quadro_tutto;
// L'ombra di chi si muove, ridisegnata a ogni fotogramma dalla camera del sole: rosso quanto è coperto, verde quanto è alto.
uniform sampler2D ombre_vive : filter_linear, repeat_disable;
uniform vec4 quadro_vivo;
uniform float vivo_basso = 0.0;
uniform float forza_sole = 3.05;
uniform float esposizione = 0.52;
uniform float smorzato = 1.16;
uniform float rischiara = 0.42;
uniform float polvere = 1.0;

// La luce cotta di un vertice (rosso, verde, blu) e lo sporco: due byte per numero.
vec4 cotto(vec2 k) {
	vec2 alti = floor(k / 256.0);
	return vec4(alti.x, k.x - alti.x * 256.0, alti.y, k.y - alti.y * 256.0) / 255.0;
}

// **Dove il cielo non arriva** (sotto un tetto, dietro una torre) l'occhio si apre, e un telefono al sole no: si aggiunge luce azzurrina solo lì,
// tanta quanto manca. All'aperto non cambia niente.
vec3 all_ombra(vec3 l) {
	float manca = max(1.0 - max(l.r, max(l.g, l.b)) / 0.80, 0.0);
	return l + rischiara * vec3(0.94, 0.99, 1.10) * manca;
}

float alto_li(sampler2D mappa, ivec2 dove, float qui) {
	vec2 c = texelFetch(mappa, dove, 0).rg;
	return step(c.r * 0.99609375 + c.g * 0.00390625, qui);
}

// Quanto sole arriva in un punto, fra 0 e 1. `n` è la normale della forma, non quella del rilievo.
float sole_in(vec3 p, vec3 n, float lontano) {
#ifdef SENZA_OMBRA
	return 1.0;
#endif
	// Più è lontano, più la forma è semplificata e più ci si stacca: se no si fa ombra da sola.
	vec3 q = p + n * 0.014 + SOLE * (0.024 + 0.0032 * lontano);
	vec2 piano = vec2(dot(q, SOLE_X), dot(q, SOLE_Y));
	float qui = (dot(q, SOLE) - SOLE_BASSO) / (SOLE_ALTO - SOLE_BASSO);
	vec2 a = (piano - quadro_vicino.xy) * quadro_vicino.zw;
	float luce;
	if (all(greaterThan(a, vec2(0.002))) && all(lessThan(a, vec2(0.998)))) {
		vec2 t = a * vec2(textureSize(sole_vicino, 0));
#ifdef OMBRA_MORBIDA
		ivec2 i = ivec2(t);
#ifdef SOGLIA
		float quanto = floor(texelFetch(sole_soglia, i >> 1, 0).r * 255.0 + 0.5);
		float su = floor(quanto / 16.0);
		float giu = quanto - su * 16.0;
		vec2 mezzo = texelFetch(sole_vicino, i, 0).rg;
		float sopra = qui - (mezzo.r * 0.99609375 + mezzo.g * 0.00390625);
		if (su < 14.5 && sopra >= su * su * 0.0000125) {
			return 1.0;
		}
		if (giu < 14.5 && sopra < -giu * giu * 0.0000125) {
			return 0.0;
		}
#endif
		vec2 f = fract(t) - 0.5;
		vec3 wx = vec3(0.5 * (0.5 - f.x) * (0.5 - f.x), 0.75 - f.x * f.x, 0.5 * (0.5 + f.x) * (0.5 + f.x));
		vec3 wy = vec3(0.5 * (0.5 - f.y) * (0.5 - f.y), 0.75 - f.y * f.y, 0.5 * (0.5 + f.y) * (0.5 + f.y));
		luce = 0.0;
		for (int y = 0; y < 3; y++) {
			luce += wy[y] * (wx.x * alto_li(sole_vicino, i + ivec2(-1, y - 1), qui) + wx.y * alto_li(sole_vicino, i + ivec2(0, y - 1), qui)
					+ wx.z * alto_li(sole_vicino, i + ivec2(1, y - 1), qui));
		}
#else
		t -= 0.5;
		ivec2 i = ivec2(t);
		vec2 f = fract(t);
		luce = mix(mix(alto_li(sole_vicino, i, qui), alto_li(sole_vicino, i + ivec2(1, 0), qui), f.x),
				mix(alto_li(sole_vicino, i + ivec2(0, 1), qui), alto_li(sole_vicino, i + ivec2(1, 1), qui), f.x), f.y);
#endif
	} else {
		vec2 t = clamp((piano - quadro_tutto.xy) * quadro_tutto.zw, vec2(0.001), vec2(0.999)) * vec2(textureSize(sole_tutto, 0)) - 0.5;
		ivec2 i = ivec2(t);
		vec2 f = fract(t);
		qui += 0.0006;
		luce = mix(mix(alto_li(sole_tutto, i, qui), alto_li(sole_tutto, i + ivec2(1, 0), qui), f.x),
				mix(alto_li(sole_tutto, i + ivec2(0, 1), qui), alto_li(sole_tutto, i + ivec2(1, 1), qui), f.x), f.y);
	}
	return luce;
}

// L'ombra di chi corre, sopra a quella ferma.
float vivo_in(vec3 p) {
#ifdef SENZA_VIVA
	return 1.0;
#endif
	vec2 a = (vec2(dot(p, SOLE_X), dot(p, SOLE_Y)) - quadro_vivo.xy) * quadro_vivo.zw;
	if (any(lessThan(a, vec2(0.0))) || any(greaterThan(a, vec2(1.0)))) {
		return 1.0;
	}
	vec2 c = texture(ombre_vive, vec2(a.x, 1.0 - a.y)).rg; // la foto di una vista ha la riga zero in alto, nella pagina e nell'app
	return 1.0 - smoothstep(0.25, 0.75, c.r) * step(dot(p, SOLE) + 0.12, vivo_basso + c.g / max(c.r, 0.01) * 24.0);
}

// **I colori della scena sono spenti come in TORDAM, quelli del gioco no**: erba, legno, terra e pietra perdono quasi metà della loro forza; il rosso
// delle porte, il turchese dei pannelli, i blu e i viola restano come sono. Si riconoscono dalla tinta: chi sta fra il giallo e il bruno è scena.
vec3 smorza(vec3 c) {
#ifdef SENZA_SMORZA
	return c;
#endif
	float forte = max(max(c.r, max(c.g, c.b)), 0.001);
	float del_gioco = max(smoothstep(0.02, 0.20, (c.b - c.r) / forte), 1.0 - smoothstep(0.22, 0.45, c.g / max(c.r, 0.001)));
	return mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, mix(smorzato, 1.0, del_gioco));
}

// Quello che c'è fra qui e lì: aria azzurra in fondo, e verso il sole un filo di polvere d'oro.
vec3 aria(vec3 c, float lontano, vec3 guarda) {
#ifdef SENZA_ARIA
	return c;
#endif
	float quanta = 0.58 * (1.0 - exp(-max(lontano - 14.0, 0.0) / 330.0)) + 0.40 * (1.0 - exp(-max(lontano - 50.0, 0.0) / 130.0));
	c = mix(c, COLORE_ARIA, quanta);
#ifdef POLVERE
	float contro = max(dot(guarda, SOLE), 0.0);
	c += COLORE_SOLE * polvere * (0.010 + 0.10 * contro * contro * contro) * (1.0 - exp(-lontano / 45.0));
#endif
	return c;
}

// La curva di una pellicola (ACES, l'approssimazione di Narkowicz): neri fondi, luci che si spengono piano. È quella che si misura in TORDAM.
vec3 pellicola(vec3 c) {
#ifdef SENZA_CURVA
	return min(c, vec3(0.98));
#endif
	c = c * esposizione + 0.0095; // il piede della curva schiaccia: senza, l'ombra di una stanza era nera
#ifdef SENZA_PELLICOLA
	return min(pow(max(c * 0.9, vec3(0.0)), vec3(0.4545)), vec3(0.98));
#endif
	c = (c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14);
	// Sotto l'uno: sopra ci va solo il dardo, che fa bagliore.
	return min(pow(max(c, vec3(0.0)), vec3(0.4545)), vec3(0.98));
}
