shader_type spatial;
// Il pavimento con le ombre cotte (tappa 16, blocco B). Il sole e l'arena stanno fermi, e una
// faccia orizzontale prende luce uguale dappertutto: non serve calcolarla a ogni pixel. Nel
// PARCO GONFIABILE prende il posto dello shader standard con la trama, che lì era solo dei
// pavimenti: uno esce e uno entra.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/disegno.gdshaderinc"

uniform sampler2D tappeto : filter_linear_mipmap, repeat_enable;
// Rosso: i piani a terra e il catino. Verde: i piani alti (`tools/cuoci_ombre.gd`).
uniform sampler2D ombre : hint_default_white, filter_linear, repeat_disable;
uniform float metri = 82.0;
uniform vec3 tinta = vec3(1.0);
uniform vec3 in_ombra = vec3(0.27, 0.30, 0.52);
uniform vec3 al_sole = vec3(1.10, 1.11, 1.12);
uniform float alto = 0.0;
varying vec2 posto;
varying float su;

void vertex() {
	posto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz / metri + 0.5;
	su = clamp(NORMAL.y, 0.0, 1.0);
}

void fragment() {
	vec2 o = texture(ombre, posto).rg;
	float luce = mix(o.r, o.g, alto) * mix(0.35, 1.0, su);
	ALBEDO = COME_SI_VEDE(texture(tappeto, UV).rgb * tinta * mix(in_ombra, al_sole, luce));
}
