shader_type spatial;
// Le foglie, i fiori e l'erba, che si vedono da tutte e due le parti. La luce sta già nel colore, una per foglia; quello che
// decide se una foglia c'è lo contano i vertici, e chi guarda paga due letture sole: il ritaglio, poi la fotografia.
// - **Il bordo** è sgranato su un pixel e mezzo, non un taglio secco: alla nitidezza del telefono è un bordo morbido
//   (`alpha_to_coverage` in Compatibility non fa niente, provato il 26/12/2026).
// - **Di taglio** una foglia sarebbe una striscia, e non si disegna: il suo verso sta in `UV2`, che alle foglie non serve.
// - **Vicino alla camera** non si dirada a puntini: sparisce intera, una prima e una dopo (il caso lo dà il suo colore).
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

#include "res://assets/paese/paese.gdshaderinc"

uniform sampler2DArray superfici : source_color, filter_linear_mipmap, repeat_enable;
uniform float sfuma_da = 0.0;
uniform float sfuma_a = 0.001;
varying vec3 prima;
varying float resta;

void vertex() {
	prima = vec3(UV, floor(floor(COLOR.a * 255.0 + 0.5) / 8.0));
	vec3 qui = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lontano = length(qui);
	vec2 piega = UV2 * 2.0 - 1.0;
	vec3 verso = vec3(piega, 1.0 - abs(piega.x) - abs(piega.y));
	if (verso.z < 0.0) {
		verso.xy = (1.0 - abs(verso.yx)) * vec2(verso.x < 0.0 ? -1.0 : 1.0, verso.y < 0.0 ? -1.0 : 1.0);
	}
	float di_faccia = abs(dot(normalize(MODELVIEW_NORMAL_MATRIX * verso), qui / lontano));
	float caso = fract(dot(floor(COLOR.rgb * 255.0 + 0.5), vec3(0.6180, 0.7549, 0.5698)));
	resta = min(lontano - mix(sfuma_da, sfuma_a, caso), (di_faccia - 0.18) * 8.0);
	aria = da_qui(lontano);
}

void fragment() {
	if (resta < 0.0) {
		discard;
	}
	float strato = floor(prima.z + 0.5);
	float foglia = texture(superfici, vec3(prima.xy, strato + 1.0)).g;
	float grana = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if ((foglia - 0.45) / max(fwidth(foglia) * 1.5, 0.02) + 0.49 < grana) {
		discard;
	}
	ALBEDO = curva(texture(superfici, vec3(prima.xy, strato)).rgb * COLOR.rgb * FORTE);
}
