shader_type spatial;
// Chi corre nel castello, il lanciadardi e le palle (tappa 23): il sole e l'ombra delle mura contati come per la pietra, e ogni materia col suo
// modo di rispondere. `pelle` sono i colori, e nell'alfa quanto è opaco il punto; `trama` quanto pende la superficie lungo u e lungo v (pieghe,
// graffi), quanto cielo vede, e la materia: 0 plastica, mezzo metallo, 1 stoffa. Le fa `pelli_castello.py`.
// Per la camera del sole (l'unica senza prospettiva) disegna solo dov'è e quanto è in alto: è la sua ombra.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/castello/castello.gdshaderinc"

uniform sampler2D pelle : filter_linear_mipmap, repeat_disable;
uniform sampler2D trama : filter_linear_mipmap, repeat_disable;
uniform sampler2D cielo : filter_linear_mipmap, repeat_enable;
#ifdef SQUADRE
uniform vec4 divisa = vec4(0.0); // il colore della squadra, e quanto si schiarisce la stoffa di chi la porta; zero: resta la sua (`Corpo.DIVISA`)
#endif
uniform float chiaro = 0.0; // chi è protetto: un velo chiaro, più forte sul contorno (`Corpo.al_riparo`)
const float PENDE = 0.7; // la pendenza che riempie il canale, come in `pelli_castello.py`
uniform float basso_adesso = 0.0; // per disegnare l'ombra di questo fotogramma; `vivo_basso` e `quadro_vivo` qui sono quelli di un fotogramma fa
uniform vec3 spostato = vec3(0.0); // di quanto si è mosso da allora
varying vec3 mondo;
varying vec3 forma;
varying flat float al_sole; // quanta della terra attorno ai piedi è al sole: da lì viene la luce di sotto
#ifdef RADO
uniform float sparisce = 0.0;
const mat4 TRAMA = mat4(vec4(0.0, 0.5, 0.125, 0.625), vec4(0.75, 0.25, 0.875, 0.375), vec4(0.1875, 0.6875, 0.0625, 0.5625), vec4(0.9375, 0.4375, 0.8125, 0.3125));
#endif

float terra_al_sole(vec3 p) {
	vec3 q = p + SOLE * 0.06;
	vec2 a = clamp((vec2(dot(q, SOLE_X), dot(q, SOLE_Y)) - quadro_vicino.xy) * quadro_vicino.zw, vec2(0.001), vec2(0.999));
	return alto_li(sole_vicino, ivec2(a * vec2(textureSize(sole_vicino, 0))), (dot(q, SOLE) - SOLE_BASSO) / (SOLE_ALTO - SOLE_BASSO));
}

// L'ombra che chi corre si fa addosso, e quella degli altri su di lui. L'altezza è scritta a scatti di nove centimetri: sotto i dieci non conta,
// e il passaggio è morbido.
float addosso(vec3 p) {
#ifdef SENZA_VIVA
	return 1.0;
#endif
	p -= spostato;
	vec2 a = (vec2(dot(p, SOLE_X), dot(p, SOLE_Y)) - quadro_vivo.xy) * quadro_vivo.zw;
	if (any(lessThan(a, vec2(0.0))) || any(greaterThan(a, vec2(1.0)))) {
		return 1.0;
	}
	vec2 k = texture(ombre_vive, vec2(a.x, 1.0 - a.y)).rg;
	return 1.0 - smoothstep(0.25, 0.75, k.r) * smoothstep(0.09, 0.22, vivo_basso + k.g / max(k.r, 0.01) * 24.0 - dot(p, SOLE));
}

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	forma = mat3(MODEL_MATRIX) * NORMAL;
	vec3 qui = MODEL_MATRIX[3].xyz + vec3(0.0, 0.10, 0.0);
	al_sole = 0.25 * (terra_al_sole(qui + vec3(0.55, 0.0, 0.1)) + terra_al_sole(qui + vec3(-0.45, 0.0, 0.35)) + terra_al_sole(qui + vec3(-0.1, 0.0, -0.55)) + terra_al_sole(qui));
}

void fragment() {
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		ALBEDO = COME_SI_VEDE(vec3(1.0, clamp((dot(mondo, SOLE) - basso_adesso) / 24.0, 0.0, 1.0), 0.0));
	} else {
#ifdef RADO
		ivec2 q = ivec2(FRAGCOORD.xy) & ivec2(3);
		if ((length(VERTEX) - sparisce) * 2.0 < TRAMA[q.x][q.y] + 0.03125) {
			discard;
		}
#endif
		vec4 t = texture(pelle, UV);
		vec4 r = texture(trama, UV);
#ifdef SQUADRE
		// Prende il colore la stoffa, e quello che è già colorato; bianchi, neri e metalli restano i suoi.
		float tinto = max(smoothstep(0.6, 0.9, r.a), smoothstep(0.10, 0.25, max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b)))) * step(0.01, divisa.a);
		t.rgb = mix(t.rgb, divisa.rgb * clamp(dot(t.rgb, vec3(0.30, 0.59, 0.11)) * divisa.a, 0.16, 1.15), tinto);
#endif
		vec3 verso = CAMERA_POSITION_WORLD - mondo;
		float lontano = length(verso);
		verso /= lontano;
		vec3 g = normalize(forma);
		vec3 n = g;
#if LIVELLO > 0
		// La pelle si piega con le ossa: i due versi dell'immagine si leggono da come cambia fra un punto dello schermo e quello accanto.
		vec3 p1 = dFdx(mondo);
		vec3 p2 = dFdy(mondo);
		vec2 u1 = dFdx(UV);
		vec2 u2 = dFdy(UV);
		float segno = u1.x * u2.y - u1.y * u2.x < 0.0 ? -1.0 : 1.0;
		vec3 lungo_u = (p1 * u2.y - p2 * u1.y) * segno;
		vec3 lungo_v = (p2 * u1.x - p1 * u2.x) * segno;
		vec2 pende = (r.xy * 2.0 - 1.0) * PENDE * 1.25;
		n = normalize(g - lungo_u * (pende.x / max(length(lungo_u), 1e-12)) - lungo_v * (pende.y / max(length(lungo_v), 1e-12)));
#endif
		vec3 c = t.rgb * t.rgb * 0.97 + 0.026; // nemmeno la stoffa nera è nera del tutto
		float ruvido = max(t.a, 0.16);
		float stoffa = smoothstep(0.6, 0.9, r.a);
		float metallo = 1.0 - smoothstep(0.08, 0.30, abs(r.a - 0.5));
		float specchio = 1.0 - smoothstep(0.04, 0.14, t.a); // la visiera
		float faccia = max(dot(n, SOLE), 0.0);
		// La stoffa prende luce anche un po' oltre il taglio: le fibre stanno in piedi.
		faccia = mix(faccia, clamp((dot(n, SOLE) + 0.18) / 1.18, 0.0, 1.0), stoffa);
		float sole = dot(g, SOLE) > -0.15 ? sole_in(mondo, g, 1.0) * addosso(mondo) : 0.0;
		vec3 dal_sole = COLORE_SOLE * forza_sole * sole * faccia;
		// Sopra il cielo, sotto la terra che rimbalza, calda se è al sole. Nelle fessure e fra una gamba e l'altra ne arriva poca.
		float chiuso = r.b * r.b * 0.85 + 0.15;
		vec3 di_sotto = vec3(0.44, 0.33, 0.225) * (0.48 + 0.80 * al_sole);
		vec3 di_sopra = vec3(0.60, 0.70, 0.90) * (0.82 + 0.16 * al_sole);
		vec3 dal_cielo = mix(di_sotto, di_sopra, smoothstep(-0.9, 0.9, n.y)) * chiuso;
		vec3 lucido = mix(vec3(0.04), c, metallo);
		vec3 esce = c * (1.0 - metallo) * (dal_sole + dal_cielo);
		float nv = clamp(dot(n, verso), 0.0, 1.0);
		float obliquo = 1.0 - nv;
		float orlo = obliquo * obliquo * obliquo;
		float taglio = orlo * obliquo * obliquo;
		vec3 mezzo = normalize(SOLE + verso);
		float a2 = ruvido * ruvido * ruvido * ruvido + 0.002;
		float d = dot(n, mezzo) * dot(n, mezzo) * (a2 - 1.0) + 1.0;
		esce += dal_sole * (lucido + (1.0 - lucido) * taglio * 0.5) * a2 / (d * d) * 0.25 * (1.0 - 0.8 * stoffa);
		// Quello che è duro riflette il cielo e le mura, più sfocati quanto più è opaco; la visiera è uno specchio.
		vec3 v = reflect(-verso, n);
		vec3 fuori = textureLod(cielo, vec2(atan(v.x, -v.z) * 0.1591549 + 0.5, 0.5 - asin(clamp(v.y, -1.0, 1.0)) * 0.3183099), ruvido * 5.0 * (1.0 - specchio)).rgb;
		fuori *= fuori;
		esce += fuori * chiuso * (lucido + (vec3(1.0 - ruvido) - lucido * 0.5) * taglio) * (1.0 - stoffa) * (1.0 - specchio) * 1.3 * (1.0 - 0.5 * ruvido);
		esce += fuori * mix(t.rgb * 1.3 + 0.06, vec3(0.75), taglio) * specchio;
		// All'ombra il cielo ricalca la sagoma: chi è nero si stacca lo stesso dal muro dietro.
		esce += dal_cielo * (orlo * (0.16 - 0.10 * sole));
		// La peluria della stoffa, in controluce.
		esce += c * (stoffa * orlo) * (dal_cielo * 0.5 + COLORE_SOLE * forza_sole * sole * 0.10 * chiuso);
		esce += vec3(0.55, 0.80, 1.0) * chiaro * (0.16 + 0.9 * obliquo * obliquo);
		ALBEDO = COME_SI_VEDE(pellicola(aria(esce, lontano, -verso)));
	}
}
