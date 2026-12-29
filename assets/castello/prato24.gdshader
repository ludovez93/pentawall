shader_type spatial;
// **Il castello grande** (tappa 24): come `prato`, ma quanto un ciuffo è al sole sta nell'istanza (la trasparenza del suo colore) invece di nove letture a vertice.
// I fili d'erba e la paglia del castello (tappa 23, E9), sparsi a istanze: tutti i conti nei vertici. Un filo è largo un punto o due e non legge nessuna
// fotografia: rifarli per ogni punto non cambiava niente. Il sole ci passa attraverso.
// Fra `INIZIA` e `FINE` metri il filo piegato scivola nel triangolo solo di quello semplice (`AltoLivelloPrato`): `CUSTOM0` dice di quanto, `CUSTOM1` la
// tinta, `UV` dove sta la punta. `UV2.x` va da 0 alla base a 1 in punta.
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, world_vertex_coords;

#include "res://assets/castello/castello.gdshaderinc"

const float INIZIA = 3.5;
const float FINE = 6.0; // come `AltoLivelloPrato.fine`
uniform vec4 vivi; // dove cade l'ombra di chi corre (`castello_grande`)
varying vec3 esce;

void vertex() {
	vec3 piede = MODEL_MATRIX[3].xyz;
	float k = smoothstep(INIZIA, FINE, distance(CAMERA_POSITION_WORLD, piede));
	vec3 mondo = VERTEX + mat3(MODEL_MATRIX) * CUSTOM0.xyz * k;
	// Fra quattordici e venti metri il ciuffo si ritira nella terra; la paglia (che sta stesa) fra otto e dodici.
	float fin_qui = UV2.y > 0.5 ? smoothstep(8.0, 12.0, distance(CAMERA_POSITION_WORLD, piede)) : smoothstep(14.0, 20.0, distance(CAMERA_POSITION_WORLD, piede));
	mondo = mix(mondo, piede, fin_qui);
	vec3 tinta = COLOR.rgb + CUSTOM1.xyz * k;
	tinta *= tinta * 1.5625;
	vec3 cielo = all_ombra(INSTANCE_CUSTOM.rgb * INSTANCE_CUSTOM.rgb * LUCE_MASSIMA);
	float libero = mix(UV2.x * UV2.x, UV2.x, k);
	float soffio = sin(TIME * 1.7 + piede.x * 0.55 + piede.z * 0.35) + 0.5 * sin(TIME * 4.3 + piede.x * 2.1 + mix(mondo.x - piede.x, dot(vec2(MODEL_MATRIX[0].x, MODEL_MATRIX[2].x), UV), k) * 30.0);
	mondo.xz += vec2(0.030, 0.018) * soffio * libero;
	tinta *= 0.70 + 0.6 * INSTANCE_CUSTOM.a;
	float sole = COLOR.a * 51.0; // nel vertice l'alfa vale cinque
	vec2 da = abs(vec2(dot(mondo, SOLE_X), dot(mondo, SOLE_Y)) - vivi.xy);
	if (da.x < vivi.z && da.y < vivi.w) {
		sole *= vivo_in(mondo);
	}
	vec3 verso = CAMERA_POSITION_WORLD - mondo;
	float lontano = length(verso);
	verso /= lontano;
	vec3 c = smorza(tinta);
	vec3 dal_sole = COLORE_SOLE * forza_sole * sole;
	esce = c * (dal_sole * 0.62 + cielo);
	esce += c * mix(c, vec3(max(c.r, max(c.g, c.b))), 0.2) * 1.5 * dal_sole * 0.55 * pow(max(dot(-verso, SOLE), 0.0), 3.0);
	esce = aria(esce, lontano, -verso);
	VERTEX = mondo;
}

void fragment() {
	ALBEDO = COME_SI_VEDE(pellicola(esce));
}
