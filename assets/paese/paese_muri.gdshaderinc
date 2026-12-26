// I muri, i tetti, i pavimenti e le cose: la fotografia, le macchie, la luce. Lo stesso conto per i pieni e per i diradati.
#include "res://assets/paese/paese.gdshaderinc"

// Per terra (strati 0, 1 e 2) il filtro per lo sguardo di striscio non c'è, e non c'è mai stato: era scritto qui, ma in
// Compatibility il filtro sta sull'immagine e non su chi la legge, e di due letture dello stesso blocco vince l'ultima (4.7.2,
// `bind_uniforms_generic`). Nell'app funzionerebbe, e il pavimento sarebbe un altro: più nitido, e più caro.
uniform sampler2DArray superfici : filter_linear_mipmap, repeat_enable;
// Lo stesso blocco per tutto il resto, un filo più nitido (`muro`).
uniform sampler2DArray superfici_dritte : filter_linear_mipmap, repeat_enable;
uniform sampler2D luce : filter_linear, repeat_disable;
// Il colore medio degli strati che si mescolano a macchie (1 l'erba fra le pietre, 4 l'intonaco scrostato): da lontano basta.
const vec3 ERBA = vec3(0.526, 0.500, 0.387);
const vec3 SCROSTATO = vec3(0.713, 0.634, 0.532);
varying vec3 prima;
varying vec2 posto; // nell'immagine della luce
varying vec2 seconda;
varying flat vec4 sotto; // che strato si mescola a macchie (meno di zero: nessuno), e il suo colore medio, che da lontano basta
varying float vicino;

void vertex() {
	float numero = floor(COLOR.a * 255.0 + 0.5);
	float strato = floor(numero / 8.0);
	float codice = numero - strato * 8.0;
	// L'acqua del FIUME (strato 20) scorre verso il mulino, e la sua seconda fotografia un po' più piano: i riflessi si spezzano.
	vec4 corre = strato == 20.0 ? fract(TIME * vec4(0.14, 0.015, 0.08, -0.03)) : vec4(0.0);
	prima = vec3(UV + corre.xy, strato);
	posto = UV2;
	seconda = codice < 0.5 ? UV + vec2(0.43, 0.29) + corre.zw : codice < 1.5 ? vec2(UV.y, -UV.x) * 0.97 + vec2(0.37, 0.61) : UV;
	sotto = vec4(-1.0);
	if (codice < 2.5) {
		sotto.a = codice < 1.5 ? strato : strato + 1.0;
		sotto.rgb = sotto.a < 1.5 ? ERBA : SCROSTATO;
	}
	float lontano = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	// Rompere la ripetizione serve vicino; di un'altra materia a macchie, più in là, resta il colore.
	vicino = codice < 1.5 ? 1.0 - smoothstep(9.0, 14.0, lontano) : 1.0 - smoothstep(13.0, 19.0, lontano);
	aria = da_qui(lontano);
}

vec3 muro(vec3 tinta) {
	vec4 qui = texture(luce, posto);
	float strato = floor(prima.z + 0.5);
	vec3 c = strato < 2.5 ? texture(superfici, vec3(prima.xy, strato)).rgb : texture(superfici_dritte, vec3(prima.xy, strato), -0.5).rgb;
	if (sotto.a >= 0.0) {
		// La macchia sta al contrario e mai sotto un quinto: dove la trasparenza è zero, la compressione butta i colori.
		float quanto = (1.0 - qui.a) * 1.25;
		if (vicino > 0.0) {
			c = mix(c, mix(sotto.a == strato ? c : sotto.rgb, texture(superfici_dritte, vec3(seconda, sotto.a)).rgb, vicino), quanto);
		} else if (sotto.a != strato) {
			c = mix(c, sotto.rgb, quanto);
		}
	}
	return curva(c * tinta * qui.rgb * FORTE);
}
