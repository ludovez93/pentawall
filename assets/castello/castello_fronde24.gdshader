shader_type spatial;
// **Il castello grande** (tappa 24): come `castello_fronde`, ma il sole su foglie e teli è cotto nel vertice (il quarto byte della luce) e la foglia è un'immagine sola, colore e ritaglio: una lettura al posto di
// quattro o dodici. L'ombra di chi corre sulle foglie non c'è.
// Quello che è sottile e si muove nel vento (tappa 23): foglie (codice 3, col ritaglio nell'alfa di `rilievi`) e stendardi (4). Il sole ci passa
// attraverso. I fili d'erba e la paglia stanno in `prato.gdshader`.
// Il fuoco (2) è fatto di lamine incrociate: `UV` va da 0 a 1 di traverso e da 0 alla base a 1 in punta, `UV2.y` è la fase. Le lingue le disegna
// lo shader con le macchie che scorrono in su; luce non ne prende, ne fa. La tinta lo colora (bianca: fuoco di legna).
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, world_vertex_coords;

#include "res://assets/castello/castello.gdshaderinc"

uniform sampler2DArray materie : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray foglie : filter_linear_mipmap, repeat_enable; // 0 l'edera, 1 le erbacce: colore, e nella trasparenza il ritaglio
uniform sampler2D macchie : filter_linear_mipmap, repeat_enable;
varying vec3 mondo;
varying vec3 forma;
varying vec4 tinta;
varying vec4 cielo; // la luce cotta, e quanto è al sole
varying vec4 velo;
varying vec2 cosa; // strato e codice, uguali sui tre vertici: senza `flat`, che sulla scheda fa passare ogni triangolo da un programma in più

void vertex() {
	float numero = floor(COLOR.a * 255.0 + 0.5);
	cosa = vec2(floor(numero / 8.0), 0.0);
	cosa.y = numero - cosa.x * 8.0;
	mondo = VERTEX;
	forma = NORMAL;
	tinta = vec4(COLOR.rgb * COLOR.rgb * 1.5625, 0.0);
	cielo = cotto(CUSTOM0.xy);
	cielo.rgb = all_ombra(cielo.rgb * cielo.rgb * LUCE_MASSIMA);
	if (cosa.y > 3.5) {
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
		cielo.xyz = vec3(fract(TIME * 0.42 + UV2.y * 0.159), fract(TIME * 0.93 + UV2.y * 0.271), UV2.y * 0.413);
	}
	VERTEX = mondo;
	vec3 verso = CAMERA_POSITION_WORLD - mondo;
	float lontano = length(verso);
	velo.rgb = aria(vec3(0.0), lontano, -verso / lontano);
	velo.a = 1.0 - 0.58 * (1.0 - exp(-max(lontano - 14.0, 0.0) / 330.0)) - 0.40 * (1.0 - exp(-max(lontano - 50.0, 0.0) / 130.0));
}

vec3 curva(vec3 c) {
	return min((c * (3.8052 * c + 2.6738) + 0.07877) / (c * (3.7650 * c + 3.2969) + 1.0), vec3(0.98));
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
		fuoco = mix(fuoco, vec3(1.0, 1.0, 0.74), smoothstep(0.80, 1.05, caldo)); // il cuore non passa l'uno: il bagliore è del dardo, e si accende con lui
		ALBEDO = COME_SI_VEDE(mix(fuoco * sqrt(tinta.rgb), COLORE_ARIA, 0.4 * (1.0 - exp(-max(lontano - 14.0, 0.0) / 330.0))));
	} else {
		float passa = 0.45;
		vec4 foto;
		if (cosa.y < 3.5) {
			foto = texture(foglie, vec3(UV, cosa.x > 20.0 ? 1.0 : 0.0));
			if ((foto.a - 0.45) / max(fwidth(foto.a) * 0.7, 0.01) + 0.5 < puntini(FRAGCOORD.xy)) {
				discard;
			}
			// Addosso alla camera una foglia sparisce intera, una prima e una dopo.
			if (lontano < 2.0 + 2.4 * fract(tinta.g * 57.0 + tinta.r * 31.0)) {
				discard;
			}
		} else {
			foto = texture(materie, vec3(UV, floor(cosa.x + 19.5)));
			passa = 0.40;
		}
		c = smorza(c * foto.rgb * foto.rgb);
		if (dot(n, verso) < 0.0) {
			n = -n;
		}
		float faccia = dot(n, SOLE);
		vec3 dal_sole = COLORE_SOLE * (forza_sole * cielo.a);
		vec3 esce = c * (dal_sole * max(faccia, 0.0) + cielo.rgb);
		// In controluce: il colore si accende, più saturo.
		esce += c * mix(c, vec3(max(c.r, max(c.g, c.b))), 0.2) * 1.5 * dal_sole * passa * max(-faccia, 0.0);
		ALBEDO = COME_SI_VEDE(curva(esce * velo.a + velo.rgb));
	}
}
