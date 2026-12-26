// Quello che le case di un paese vero hanno in comune (tappa 19, simil-reale): fotografie vere in un blocco solo a strati
// (`Superfici`), la luce cotta sul PC in un'immagine sola per tutta la mappa, e la curva dei colori del bozzetto.
//
// **Ogni punto costa** (26/12/2026): sull'iPhone la nitidezza scende per la scheda, non per i pezzi. Quindi una fotografia e la
// luce per punto, la seconda fotografia solo dove serve e da vicino, e quello che si può si conta nei vertici.
//
// L'alfa del colore è un numero: strato × 8 + codice. Il codice dice che cosa si mescola a macchie, dove lo dice la trasparenza
// dell'immagine della luce: 0 la stessa fotografia spostata, 1 girata (rompono la ripetizione), 2 lo strato dopo (l'erba fra le
// pietre, l'intonaco scrostato), 3 niente macchie, e lo strato dopo è il ritaglio delle foglie, 4 niente.
// Il colore del vertice porta la tinta; dei pezzi piccoli, che nell'immagine non stanno, anche la luce.
//
// Colori come si vedono (sRGB): il prodotto di fotografia, tinta e luce si fa così, e in lineare ci passa solo la curva.
// `FORTE` la stampa `componi_s1.py`: quanta luce sta nel bianco dell'immagine (3) per quanta tinta sta nel bianco del vertice.
#include "res://assets/disegno.gdshaderinc"

const float FORTE = 1.8948;
const vec3 ARIA = vec3(0.50, 0.62, 0.80);
varying float aria; // quanta ce n'è in mezzo

float da_qui(float lontano) {
	return 0.80 * (1.0 - exp(-max(lontano - 22.0, 0.0) / 420.0));
}

// Khronos PBR Neutral, la curva con cui è fatto il bozzetto: tiene i colori vivi e schiaccia solo le luci alte. Qui è senza
// potenze (il quadrato e la radice al posto di 2,2) coi numeri rifatti perché esca uguale: un centesimo di differenza in media.
vec3 curva(vec3 c) {
	c = mix(c * c, ARIA, aria);
	float basso = min(c.r, min(c.g, c.b));
	c -= basso < 0.059 ? basso - 6.4445 * basso * basso : 0.0407;
	float alto = max(c.r, max(c.g, c.b));
	if (alto > 0.862) {
		c *= (1.0 - 0.0142 / (alto - 0.7867)) / alto;
	}
	// Sotto l'uno: sopra ci va solo il dardo, che fa bagliore.
	return min(sqrt(max(c, vec3(0.0))), vec3(0.98));
}
