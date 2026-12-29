// **Il castello grande** (tappa 24, modo 3): quello che i muri e le cose hanno in comune. Il sole è fermo e quasi tutto quello che fa è già nelle immagini.
// **Per la scheda qui costano i vertici, non i punti** (misurato il 29/12/2026: due terzi del costo della pietra restano anche coi triangoli ridotti a niente). Quindi pochi numeri da un vertice
// ai punti, e mai `NORMAL`, `TANGENT` o `BINORMAL`: basta nominarli e il motore li decodifica e ne passa altri nove. Tutto quello che un vertice
// sa, oltre a dov'è e al posto nella fotografia, sta in un canale solo di quattro numeri (`CUSTOM0`), anche il colore: ogni canale in più è una lettura in più a vertice.
#include "res://assets/castello/castello.gdshaderinc"

uniform vec4 vivi; // il rettangolo, visto dal sole, dove cade l'ombra di chi corre: fuori non si legge niente

// Tre byte in un numero.
vec3 tre(float k) {
	float r = floor(k / 65536.0);
	float g = floor((k - r * 65536.0) / 256.0);
	return vec3(r, g, k - r * 65536.0 - g * 256.0) / 255.0;
}

// Quanto resta di quello che c'è dietro l'aria, e quanta polvere d'oro.
vec2 aria_nel_vertice(vec3 mondo, vec3 occhio) {
	vec2 v;
	vec3 verso = mondo - occhio;
	float lontano = length(verso);
	v.x = (1.0 - 0.58 * (1.0 - exp(-max(lontano - 14.0, 0.0) / 330.0))) * (1.0 - 0.40 * (1.0 - exp(-max(lontano - 50.0, 0.0) / 130.0)));
	float contro = max(dot(verso, SOLE) / lontano, 0.0);
	v.y = polvere * (0.010 + 0.10 * contro * contro * contro) * (1.0 - exp(-lontano / 45.0));
	return v;
}

// Il motore prende ogni colore, lo fa lineare e lo rimette com'era: una potenza a punto per niente. Nella pagina quel giro si toglie a questi shader (`web/pagina.html`, che qui scrive zero); nell'app e sul PC resta.
const float ANDATA_E_RITORNO = 1.0;

// L'aria, e la curva di `pellicola` uguale entro mezzo livello su 255 ma senza potenze (`tappa24/attrezzi/ricerca/curva_senza_potenze.py`).
vec3 si_vede(vec3 c, vec2 velo) {
	c = c * velo.x + COLORE_ARIA * (1.0 - velo.x) + COLORE_SOLE * velo.y;
	if (ANDATA_E_RITORNO > 0.5) {
		return min((c * (3.8052 * c + 2.6738) + 0.07877) / (c * (3.7650 * c + 3.2969) + 1.0), vec3(0.98));
	}
	// La stessa, coi neri come li lascia il giro che la pagina ha tolto.
	return min((c * (3.9909 * c + 4.64) + 0.1075) / (c * (3.9650 * c + 5.1643) + 1.6212), vec3(0.98));
}

// `li`: il punto visto dal sole, contato nei vertici.
float vivo(vec3 p, vec2 li) {
#ifdef SENZA_VIVO
	return 1.0;
#endif
	li = abs(li - vivi.xy);
	if (li.x > vivi.z || li.y > vivi.w) {
		return 1.0;
	}
	// `vivo_in`, con la lettura che non spiana i rami.
	vec2 a = (vec2(dot(p, SOLE_X), dot(p, SOLE_Y)) - quadro_vivo.xy) * quadro_vivo.zw;
	vec2 c = textureLod(ombre_vive, vec2(a.x, 1.0 - a.y), 0.0).rg;
	return 1.0 - smoothstep(0.25, 0.75, c.r) * step(dot(p, SOLE) + 0.12, vivo_basso + c.g / max(c.r, 0.01) * 24.0);
}

// L'ombra ferma sulle cose: come `sole_in`, ma dove l'orlo c'è davvero bastano quattro letture invece di nove; altrove una sola.
float sole_svelto(vec3 p, vec3 n, float lontano) {
	vec3 q = p + n * 0.014 + SOLE * (0.024 + 0.0032 * lontano);
	vec2 piano = vec2(dot(q, SOLE_X), dot(q, SOLE_Y));
	float qui = (dot(q, SOLE) - SOLE_BASSO) / (SOLE_ALTO - SOLE_BASSO);
	vec2 a = (piano - quadro_vicino.xy) * quadro_vicino.zw;
	if (any(lessThan(a, vec2(0.002))) || any(greaterThan(a, vec2(0.998)))) {
		vec2 t = clamp((piano - quadro_tutto.xy) * quadro_tutto.zw, vec2(0.001), vec2(0.999)) * vec2(textureSize(sole_tutto, 0));
		return alto_li(sole_tutto, ivec2(t), qui + 0.0006);
	}
	vec2 t = a * vec2(textureSize(sole_vicino, 0));
	ivec2 i = ivec2(t);
	float quanto = floor(texelFetch(sole_soglia, i >> 1, 0).r * 255.0 + 0.5);
	float su = floor(quanto / 16.0);
	float giu = quanto - su * 16.0;
	vec2 li = texelFetch(sole_vicino, i, 0).rg;
	float sopra = qui - (li.r * 0.99609375 + li.g * 0.00390625);
	if (su < 14.5 && sopra >= su * su * 0.0000125) {
		return 1.0;
	}
	if (giu < 14.5 && sopra < -giu * giu * 0.0000125) {
		return 0.0;
	}
	t -= 0.5;
	i = ivec2(t);
	vec2 f = fract(t);
	return mix(mix(alto_li(sole_vicino, i, qui), alto_li(sole_vicino, i + ivec2(1, 0), qui), f.x),
			mix(alto_li(sole_vicino, i + ivec2(0, 1), qui), alto_li(sole_vicino, i + ivec2(1, 1), qui), f.x), f.y);
}
