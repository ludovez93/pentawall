shader_type spatial;
// Le forme di un posto cotto a ridosso della camera: a puntini, come `DISTANCE_FADE_PIXEL_DITHER` del
// materiale di serie. Scartare pixel sull'iPhone è caro: ci passa solo quello che si tocca (`Posti.Tratti`).
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/giocattolo/cotto.gdshaderinc"

uniform float sfuma_da = 0.0;
uniform float sfuma_a = 0.001;

void fragment() {
	float quanto = smoothstep(sfuma_da, sfuma_a, length(VERTEX));
	if (quanto < 0.001 || quanto < fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) {
		discard;
	}
	ALBEDO = COME_SI_VEDE(colore);
}
