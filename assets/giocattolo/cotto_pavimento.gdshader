shader_type spatial;
// I pavimenti di un posto cotto (tappa 18, `Vestito`): il tappeto a incastro in coordinate del mondo, il
// colore dal vertice (l'alfa dice quanto si vede il tappeto) e la luce del posto, cotta in un'immagine: ombre,
// cielo e rimbalzo di colore. `FORTE` è quanta luce sta nel bianco dell'immagine (`cuoci_posto.py`,
// `LUCE_PIENA` = 1,5) nei colori come si vedono: 1,5 alla 1/2,2.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/disegno.gdshaderinc"

const float FORTE = 1.2024;
uniform sampler2D tappeto : filter_linear_mipmap, repeat_enable;
uniform sampler2D luce : filter_linear, repeat_disable;
varying vec2 a_terra;

void vertex() {
	a_terra = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 0.25;
}

void fragment() {
	vec3 trama = mix(vec3(1.0), texture(tappeto, a_terra).rgb, COLOR.a);
	ALBEDO = COME_SI_VEDE(min(trama * COLOR.rgb * texture(luce, UV).rgb * FORTE, vec3(0.98)));
}
