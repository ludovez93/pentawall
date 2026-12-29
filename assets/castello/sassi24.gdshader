shader_type spatial;
// **Il castello grande: i ciottoli per terra e le schegge dei colpi** (tappa 24). Grandi un pollice: niente fotografia, un colore per vertice. La luce del cielo sta nell'istanza, e quanto è al sole nella trasparenza del suo colore.
// Un ciottolo resta intero, e fra quattro metri e mezzo e sette si ritira nella terra.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/castello/castello24.gdshaderinc"

varying vec3 esce;

void vertex() {
	vec3 dove = MODEL_MATRIX[3].xyz;
	float lontano = distance(CAMERA_POSITION_WORLD, dove);
	VERTEX *= 1.0 - smoothstep(4.5, 7.0, lontano);
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 c = smorza(COLOR.rgb * COLOR.rgb * vec3(0.60, 0.53, 0.43));
	vec3 cielo = all_ombra(INSTANCE_CUSTOM.rgb * INSTANCE_CUSTOM.rgb * LUCE_MASSIMA);
	float sole = COLOR.a > 0.5 ? 1.0 : clamp(COLOR.a * 51.0, 0.0, 1.0);
	esce = c * (cielo * (0.65 + 0.35 * n.y) + COLORE_SOLE * (forza_sole * sole * max(dot(n, SOLE), 0.0)));
	esce = si_vede(esce, vec2(1.0, 0.0));
}

void fragment() {
	ALBEDO = COME_SI_VEDE(esce);
}
