shader_type spatial;
// Le foglie, i fiori e l'erba, che si vedono da tutte e due le parti e hanno il taglio netto; e quello che sta a ridosso della
// camera, che si dirada a puntini come in `cotto_rado.gdshader`. Uno shader solo per le due cose: scartare pixel costa, e ci
// passa solo questo.
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

#include "res://assets/paese/paese.gdshaderinc"

uniform float sfuma_da = 0.0;
uniform float sfuma_a = 0.001;

void fragment() {
	vec4 qui = texture(luce, altro.xy);
	vec3 altra = foto(seconda);
	bool foglia = mod(floor(COLOR.a * 255.0 + 0.5), 8.0) == 3.0;
	float quanto = smoothstep(sfuma_da, sfuma_a, length(VERTEX));
	if ((foglia && altra.g < 0.45) || quanto < 0.001 || quanto < fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) {
		discard;
	}
	ALBEDO = curva(mix(foto(prima), altra, foglia ? 0.0 : macchia(qui.a)) * COLOR.rgb * qui.rgb * FORTE);
}
