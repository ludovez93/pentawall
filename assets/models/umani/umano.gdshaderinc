// La pelle dei sei umani: una fotografia sola (nell'alfa, quanto è opaco ogni punto) e un riflesso finto.
// Quello che è lucido — visiera del tutto, casco e gemme un po' — vede una fotografia sola, piccola, del cielo e dei
// tetti (`riflesso.png`), sommata. È un'illusione uguale per tutti e in ogni mappa: nessuno specchio vero.

#include "res://assets/disegno.gdshaderinc"

uniform sampler2D pelle : filter_linear_mipmap, repeat_disable;
uniform sampler2D cielo : filter_linear_mipmap, repeat_enable;
uniform float chiaro = 0.0; // chi è protetto: un velo chiaro, più forte sul contorno (`Corpo.al_riparo`)

#ifdef RADO
uniform float sparisce = 0.0;	// fino a questa distanza dalla camera (metri) non si vede; mezzo metro oltre è pieno
const mat4 TRAMA = mat4(vec4(0.0, 0.5, 0.125, 0.625), vec4(0.75, 0.25, 0.875, 0.375), vec4(0.1875, 0.6875, 0.0625, 0.5625), vec4(0.9375, 0.4375, 0.8125, 0.3125));
#endif

void fragment() {
#ifdef RADO
	ivec2 q = ivec2(FRAGCOORD.xy) & ivec2(3);
	if ((length(VERTEX) - sparisce) * 2.0 < TRAMA[q.x][q.y] + 0.03125) {
		discard;
	}
#endif
	vec4 t = texture(pelle, UV);
	ALBEDO = COME_SI_VEDE(t.rgb);
	ROUGHNESS = t.a;
	float lucido = 1.0 - smoothstep(0.04, 0.25, t.a);
	vec3 r = normalize(mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL));
	vec3 fuori = textureLod(cielo, vec2(atan(r.x, -r.z) * 0.1591549 + 0.5, 0.5 - asin(clamp(r.y, -1.0, 1.0)) * 0.3183099), 0.0).rgb;
	float taglio = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	// Di faccia si tinge del colore di sotto, come una visiera a specchio; di taglio è cielo pulito.
	EMISSION = COME_SI_VEDE(fuori * mix(t.rgb * 1.3 + 0.06, vec3(0.75), taglio) * lucido + vec3(0.55, 0.80, 1.0) * chiaro * (0.16 + 0.9 * sqrt(taglio)));
}
