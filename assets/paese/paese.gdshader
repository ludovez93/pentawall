shader_type spatial;
// I muri, i tetti, le scale e le cose di legno e di pietra: opachi e basta (tappa 19, `Vestito`).
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/paese/paese.gdshaderinc"

void fragment() {
	// Sotto l'uno: sopra ci va solo il dardo, che fa bagliore.
	ALBEDO = COME_SI_VEDE(min(texture(superfici, vec3(dove.xy, floor(dove.z + 0.5))).rgb * COLOR.rgb * FORTE, vec3(0.98)));
}
