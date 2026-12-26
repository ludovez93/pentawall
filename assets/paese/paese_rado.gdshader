shader_type spatial;
// Le cose a ridosso della camera — travi, lampioni, botti —, che si diradano a puntini come in `cotto_rado.gdshader`.
// Scartare un punto costa, e ci passa solo quello che è vicino (`Posti.Tratti`).
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/paese/paese_muri.gdshaderinc"

uniform float sfuma_da = 0.0;
uniform float sfuma_a = 0.001;

void fragment() {
	float quanto = smoothstep(sfuma_da, sfuma_a, length(VERTEX));
	if (quanto < 0.001 || quanto < fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) {
		discard;
	}
	ALBEDO = COME_SI_VEDE(muro(COLOR.rgb));
}
