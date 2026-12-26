shader_type spatial;
// I muri, i tetti, i pavimenti e le cose di legno e di pietra: opachi e basta (tappa 19, `Vestito`).
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/paese/paese.gdshaderinc"

void fragment() {
	vec4 qui = texture(luce, altro.xy);
	ALBEDO = curva(mix(foto(prima), foto(seconda), macchia(qui.a)) * COLOR.rgb * qui.rgb * FORTE);
}
