// Quello che le case di un paese vero hanno in comune (tappa 19, simil-reale): fotografie vere in un blocco solo a strati
// (`Superfici`), la luce cotta sul PC in un'immagine sola per tutta la mappa, e la curva dei colori del bozzetto.
//
// L'alfa del colore è un numero: strato × 8 + codice. Il codice dice che cosa si mescola a macchie, dove lo dice la trasparenza
// dell'immagine della luce: 0 la stessa fotografia spostata, 1 girata (rompono la ripetizione), 2 lo strato dopo (l'erba fra le
// pietre, l'intonaco scrostato), 3 niente macchie, e lo strato dopo è il ritaglio delle foglie, 4 niente.
// Il colore del vertice porta la tinta; dei pezzi piccoli, che nell'immagine non stanno, anche la luce.
//
// Colori come si vedono (sRGB): il prodotto di fotografia, tinta e luce si fa così, e in lineare ci passa solo la curva.
// `FORTE` la stampa `componi_s1.py`: quanta luce sta nel bianco dell'immagine (3) per quanta tinta sta nel bianco del vertice.
const float FORTE = 1.8948;
const vec3 ARIA = vec3(0.50, 0.62, 0.80);

// Anisotropo: il selciato e i muri del vicolo si guardano quasi sempre di striscio.
uniform sampler2DArray superfici : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D luce : filter_linear, repeat_disable;
varying vec3 prima;
varying vec3 seconda;
varying vec3 altro; // il posto nell'immagine della luce, e quanta aria c'è in mezzo

void vertex() {
	float numero = floor(COLOR.a * 255.0 + 0.5);
	float strato = floor(numero / 8.0);
	float codice = numero - strato * 8.0;
	prima = vec3(UV, strato);
	if (codice < 0.5) {
		seconda = vec3(UV + vec2(0.43, 0.29), strato);
	} else if (codice < 1.5) {
		seconda = vec3(vec2(UV.y, -UV.x) * 0.97 + vec2(0.37, 0.61), strato);
	} else if (codice < 3.5) {
		seconda = vec3(UV, strato + 1.0);
	} else {
		seconda = prima;
	}
	float lontano = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	altro = vec3(UV2, 0.80 * (1.0 - exp(-max(lontano - 22.0, 0.0) / 420.0)));
}

vec3 foto(vec3 dove) {
	return texture(superfici, vec3(dove.xy, floor(dove.z + 0.5))).rgb;
}

// La macchia sta al contrario e mai sotto un quinto: dove la trasparenza è zero, la compressione dell'immagine butta i colori.
float macchia(float trasparenza) {
	return (1.0 - trasparenza) * 1.25;
}

// Khronos PBR Neutral, la stessa con cui è fatto il bozzetto: tiene i colori vivi e schiaccia solo le luci alte.
vec3 curva(vec3 c) {
	c = mix(pow(c, vec3(2.2)), ARIA, altro.z);
	float basso = min(c.r, min(c.g, c.b));
	c -= basso < 0.08 ? basso - 6.25 * basso * basso : 0.04;
	float alto = max(c.r, max(c.g, c.b));
	if (alto > 0.76) {
		float nuovo = 1.0 - 0.0576 / (alto - 0.52);
		c *= nuovo / alto;
		c = mix(c, vec3(nuovo), 1.0 - 1.0 / (0.15 * (alto - nuovo) + 1.0));
	}
	// Sotto l'uno: sopra ci va solo il dardo, che fa bagliore.
	return min(pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)), vec3(0.98));
}
