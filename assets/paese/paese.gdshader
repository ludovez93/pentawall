shader_type spatial;
// I muri, i tetti, i pavimenti e le cose di legno e di pietra: opachi e basta (tappa 19, `Vestito`).
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/paese/paese_muri.gdshaderinc"

void fragment() {
	ALBEDO = COME_SI_VEDE(muro(COLOR.rgb));
}
