// Il riflesso della mappa dentro la visiera (tappa 20): si somma al casco, che lì è nero, solo dove dice la
// maschera. È il solo shader della Visiera. `scorre`: di quanto è spostato, in parti della larghezza.
// `seconda` e `passaggio` (da 0 a 1): la mappa nuova che entra da destra. `scoperto` (da 0 a 1): il
// caricamento, che lo scopre da sinistra con un taglio inclinato.
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform sampler2D maschera : filter_linear;
uniform sampler2D seconda : filter_linear;
uniform float scorre = 0.0;
uniform float passaggio = 0.0;
uniform float scoperto = 1.0;
// Il colore della lente: bianco per TU, ambra per TORO.
uniform vec3 tinta = vec3(1.0);

void fragment() {
	float x = UV.x + scorre;
	vec3 luce = texture(TEXTURE, vec2(clamp(x + passaggio, 0.0, 1.0), UV.y)).rgb;
	if (passaggio > 0.0 && x + passaggio > 1.0) {
		luce = texture(seconda, vec2(clamp(x + passaggio - 1.0, 0.0, 1.0), UV.y)).rgb;
	}
	// Il taglio pende di 26 punti su 402: il riquadro del riflesso è alto 191 e comincia a 123.
	float taglio = scoperto * 1.2 - 0.1 + (0.5 - UV.y) * 0.08;
	luce *= scoperto >= 1.0 ? 1.0 : smoothstep(0.004, -0.004, UV.x - taglio);
	COLOR = vec4(luce * tinta * texture(maschera, UV).r, COLOR.a);
}
