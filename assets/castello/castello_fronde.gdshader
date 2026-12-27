shader_type spatial;
// Quello che è sottile e si muove nel vento (tappa 23): foglie (codice 3, col ritaglio nell'alfa di `rilievi`), gli stendardi (4), i fili d'erba
// e la paglia (5, sparsi a istanze). Il sole ci passa attraverso.
// Il fuoco (2) è fatto di lamine incrociate: `UV` va da 0 a 1 di traverso e da 0 alla base a 1 in punta, `UV2.y` è la fase. Le lingue le disegna
// lo shader con le macchie che scorrono in su; luce non ne prende, ne fa. La tinta lo colora (bianca: fuoco di legna).
// **`SOLO_ERBA`** (passo E6): i ciuffi non hanno ritaglio, e un programma che può buttare via un punto toglie alla scheda dell'iPhone il modo di saltare
// quelli coperti. Così l'erba ha il suo, senza `discard`; l'immagine è la stessa.
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, world_vertex_coords;

#include "res://assets/castello/castello.gdshaderinc"

uniform sampler2DArray colori : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray rilievi : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macchie : filter_linear_mipmap, repeat_enable;
varying vec3 mondo;
varying vec3 forma;
varying vec4 tinta;
varying vec3 cielo;
varying flat vec2 cosa;
varying float sole_li; // per i fili d'erba il sole si conta una volta per vertice

void vertex() {
	float numero = floor(COLOR.a * 255.0 + 0.5);
	cosa = vec2(floor(numero / 8.0), 0.0);
	cosa.y = numero - cosa.x * 8.0;
	mondo = VERTEX;
	forma = NORMAL;
	tinta = vec4(COLOR.rgb * COLOR.rgb * 1.5625, 0.0);
	cielo = cotto(CUSTOM0.xy).rgb;
	cielo = all_ombra(cielo * cielo * LUCE_MASSIMA);
	sole_li = 1.0;
	if (cosa.y > 4.5) {
		cielo = all_ombra(INSTANCE_CUSTOM.rgb * INSTANCE_CUSTOM.rgb * LUCE_MASSIMA);
		vec3 piede = MODEL_MATRIX[3].xyz;
		mondo = piede + (mondo - piede) * cresce(piede, CAMERA_POSITION_WORLD, 1.0);
		float libero = UV2.x * UV2.x;
		float soffio = sin(TIME * 1.7 + piede.x * 0.55 + piede.z * 0.35) + 0.5 * sin(TIME * 4.3 + piede.x * 2.1 + (mondo.x - piede.x) * 30.0);
		mondo.xz += vec2(0.030, 0.018) * soffio * libero;
		tinta.rgb *= 0.70 + 0.6 * INSTANCE_CUSTOM.a;
		sole_li = sole_in(mondo + vec3(0.0, 0.05, 0.0), vec3(0.0, 1.0, 0.0), 8.0) * vivo_in(mondo);
		forma = normalize(forma);
	} else if (cosa.y > 3.5) {
		// Il telo: fermo in alto, dove è appeso, e in basso va. La pendenza dell'onda piega anche la luce.
		float giu = UV2.x;
		vec3 fuori = normalize(forma);
		float k = mondo.y * 1.1 + UV2.y;
		float onda = sin(k + TIME * 2.1) * 0.10 + sin(k * 2.3 + TIME * 3.4 + UV.x * 3.0) * 0.035;
		float pendenza = cos(k + TIME * 2.1) * 0.11 + cos(k * 2.3 + TIME * 3.4 + UV.x * 3.0) * 0.088;
		mondo += fuori * onda * giu;
		forma = normalize(fuori - vec3(0.0, 1.0, 0.0) * pendenza * giu * 1.6);
	} else if (cosa.y > 2.5) {
		mondo += vec3(0.012, 0.004, 0.009) * sin(TIME * 2.2 + mondo.x * 3.0 + mondo.y * 4.0);
	} else {
		// Il fuoco: la base sta ferma sulla brace, la punta sbanda. In `cielo` viaggiano le due corse in su delle macchie, e la fase.
		float libero = UV.y * UV.y;
		mondo.xz += vec2(0.055, 0.040) * libero * (sin(TIME * 3.1 + UV2.y) + 0.6 * sin(TIME * 7.3 + UV2.y * 2.7));
		cielo = vec3(fract(TIME * 0.42 + UV2.y * 0.159), fract(TIME * 0.93 + UV2.y * 0.271), UV2.y * 0.413);
	}
	VERTEX = mondo;
}

// A puntini, un disegno che l'occhio non raccoglie: chi è mezzo trasparente non ha bisogno di essere messo in fila.
float puntini(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

void fragment() {
	vec3 verso = CAMERA_POSITION_WORLD - mondo;
	float lontano = length(verso);
	verso /= lontano;
	vec3 n = normalize(forma);
	vec3 c = tinta.rgb;
#ifndef SOLO_ERBA
	if (cosa.y < 2.5) {
		float su = UV.y;
		float lingue = texture(macchie, vec2(UV.x * 0.34 + cielo.z, su * 0.24 - cielo.x)).g - 0.5;
		float guizzi = texture(macchie, vec2(UV.x * 0.70 - cielo.z, su * 0.50 - cielo.y)).b - 0.5;
		float x = (UV.x * 2.0 - 1.0) + (lingue * 2.0 + guizzi * 0.9) * su;
		float larga = 0.92 * sqrt(max(1.0 - su, 0.0)) * smoothstep(-0.35, 0.20, su);
		// Le lingue si staccano in alto: la punta si mangia dove le macchie sono scure.
		float pieno = 1.0 - abs(x) / max(larga, 0.02) - su * (0.10 + 1.5 * max(guizzi + 0.12, 0.0)) + lingue * 0.9 * su;
		// Di taglio la lamina sparisce: se no è una riga accesa.
		// I puntini stanno solo sull'orlo, larghi un dito: dentro la fiamma è piena.
		float orlo = clamp(fwidth(pieno) * 2.5, 0.03, 0.14);
		float quanto = smoothstep(0.0, orlo, pieno) * smoothstep(0.10, 0.30, abs(dot(n, verso))) * smoothstep(-0.02, 0.05, su);
		if (quanto < puntini(FRAGCOORD.xy) * 0.9 + 0.05) {
			discard;
		}
		// I colori sono già quelli dello schermo: dalla pellicola il fuoco esce giallo limone.
		float caldo = clamp(pieno * 1.15 + (0.30 - su) * 0.40 + guizzi * 0.5, 0.0, 1.0);
		vec3 fuoco = mix(vec3(0.80, 0.19, 0.03), vec3(1.0, 0.47, 0.08), smoothstep(0.02, 0.40, caldo));
		fuoco = mix(fuoco, vec3(1.0, 0.77, 0.31), smoothstep(0.38, 0.78, caldo));
		fuoco = mix(fuoco, vec3(1.16, 1.06, 0.74), smoothstep(0.80, 1.05, caldo)); // il cuore passa l'uno di poco, e fa un filo d'alone
		ALBEDO = COME_SI_VEDE(mix(fuoco * sqrt(tinta.rgb), COLORE_ARIA, 0.4 * (1.0 - exp(-max(lontano - 14.0, 0.0) / 330.0))));
	} else
#endif
	{
		float passa = 0.55;
		float sole = sole_li;
#ifndef SOLO_ERBA
		if (cosa.y < 4.5) {
			vec3 dove = vec3(UV, cosa.x);
			vec4 r = texture(rilievi, dove);
			if (cosa.y < 3.5) {
				if ((r.a - 0.45) / max(fwidth(r.a) * 0.7, 0.01) + 0.5 < puntini(FRAGCOORD.xy)) {
					discard;
				}
				// Addosso alla camera una foglia sparisce intera, una prima e una dopo.
				if (lontano < 2.0 + 2.4 * fract(tinta.g * 57.0 + tinta.r * 31.0)) {
					discard;
				}
				passa = 0.45;
			} else {
				vec2 xy = r.xy * 2.0 - 1.0;
				n = normalize(n + vec3(-SOLE_X.z, 0.0, SOLE_X.x) * 0.0 + vec3(xy.y, xy.x, xy.y) * 0.35);
				passa = 0.40;
			}
			vec3 foto = texture(colori, dove).rgb;
			c *= foto * foto;
			// Il telo si muove e la sua ombra cotta no: si stacca di più, o si macchia da solo.
			sole = sole_in(mondo + SOLE * (cosa.y > 3.5 ? 0.30 : 0.05), vec3(0.0), lontano) * vivo_in(mondo);
		}
#endif
		c = smorza(c);
		if (dot(n, verso) < 0.0 && cosa.y < 4.5) {
			n = -n;
		}
		float faccia = dot(n, SOLE);
		vec3 dal_sole = COLORE_SOLE * forza_sole * sole;
		vec3 esce = c * (dal_sole * (cosa.y > 4.5 ? 0.62 : max(faccia, 0.0)) + cielo);
		// In controluce: il colore si accende, più saturo.
		esce += c * mix(c, vec3(max(c.r, max(c.g, c.b))), 0.2) * 1.5 * dal_sole * passa * (cosa.y > 4.5 ? pow(max(dot(-verso, SOLE), 0.0), 3.0) : max(-faccia, 0.0));
		ALBEDO = COME_SI_VEDE(pellicola(aria(esce, lontano, -verso)));
	}
}
