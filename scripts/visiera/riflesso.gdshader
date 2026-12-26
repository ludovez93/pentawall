// Il riflesso della mappa dentro la visiera (tappa 20): si somma al casco, che lì è nero, solo dove dice la
// maschera. È il solo shader della Visiera. `scorre`: di quanto è spostato, in parti della larghezza.
// `seconda` e `passaggio` (da 0 a 1): la mappa nuova che entra da destra, dietro a un filo di luce; le due immagini
// scorrono solo un poco, perché attorno al posto hanno il bordo del casco. `scoperto` (da 0 a 1): il caricamento, che
// lo scopre da sinistra. I due tagli pendono allo stesso modo.
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform sampler2D maschera : filter_linear;
uniform sampler2D seconda : filter_linear, repeat_disable;
uniform float scorre = 0.0;
uniform float passaggio = 0.0;
uniform float scoperto = 1.0;
// Il colore della lente: bianco per TU, ambra per TORO.
uniform vec3 tinta = vec3(1.0);

const float SCORRE_NEL_PASSAGGIO = 0.07;

void fragment() {
	// Un poco più grande, tenuto fermo a sinistra: andando e venendo, a destra non deve mai finire l'immagine.
	float x = UV.x * 0.982 + scorre;
	// Il taglio pende di 26 punti su 402: il riquadro del riflesso è alto 191 e comincia a 123.
	float pende = (0.5 - UV.y) * 0.08;
	vec3 luce = texture(TEXTURE, vec2(x + passaggio * SCORRE_NEL_PASSAGGIO, UV.y)).rgb;
	if (passaggio > 0.0) {
		float dal_taglio = UV.x - (1.1 - passaggio * 1.2 + pende);
		vec3 nuova = texture(seconda, vec2(x - (1.0 - passaggio) * SCORRE_NEL_PASSAGGIO, UV.y)).rgb;
		luce = mix(luce, nuova, smoothstep(-0.004, 0.004, dal_taglio)) + (1.0 - smoothstep(0.0, 0.02, abs(dal_taglio))) * 0.5;
	}
	if (scoperto < 1.0) {
		// La parte ancora coperta è la lente spenta: il posto si intravede appena.
		luce = mix(luce, luce * 0.09 + vec3(0.028, 0.030, 0.040), smoothstep(-0.004, 0.004, UV.x - (scoperto * 1.2 - 0.1 + pende)));
	}
	COLOR = vec4(luce * tinta * texture(maschera, UV).r, COLOR.a);
}
