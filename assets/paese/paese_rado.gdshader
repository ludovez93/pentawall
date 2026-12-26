shader_type spatial;
// Le foglie, i fiori e l'erba, che si vedono da tutte e due le parti; e quello che sta a ridosso della camera. Uno shader
// solo per le due cose: scartare pixel costa, e ci passa solo questo.
// **Il bordo delle foglie** è sgranato su un pixel e mezzo, non un taglio secco: alla nitidezza del telefono è un bordo
// morbido (`alpha_to_coverage` in Compatibility non fa niente, provato il 26/12/2026). Una foglia vista di taglio, che
// sarebbe una striscia, non si disegna. **Vicino alla camera** una foglia non si dirada a puntini: sparisce intera, una prima
// e una dopo (il caso lo dà il suo colore, che è uno per foglia). Le altre cose — travi, lampioni, botti — si diradano come
// in `cotto_rado.gdshader`.
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

#include "res://assets/paese/paese.gdshaderinc"

uniform float sfuma_da = 0.0;
uniform float sfuma_a = 0.001;

void fragment() {
	vec4 qui = texture(luce, altro.xy);
	vec3 altra = foto(seconda);
	bool foglia = mod(floor(COLOR.a * 255.0 + 0.5), 8.0) == 3.0;
	float quanto = smoothstep(sfuma_da, sfuma_a, length(VERTEX));
	float grana = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float soglia = grana;
	float copre = 1.0;
	if (foglia) {
		copre = (altra.g - 0.45) / max(fwidth(altra.g) * 1.5, 0.02) + 0.5;
		copre *= smoothstep(0.10, 0.28, abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), normalize(VERTEX))));
		soglia = fract(dot(floor(COLOR.rgb * 255.0 + 0.5), vec3(0.6180, 0.7549, 0.5698)));
	}
	if (quanto < 0.001 || quanto < soglia || copre < grana + 0.01) {
		discard;
	}
	ALBEDO = curva(mix(foto(prima), altra, foglia ? 0.0 : macchia(qui.a)) * COLOR.rgb * qui.rgb * FORTE);
}
