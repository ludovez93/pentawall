// Quello che le case di un paese vero hanno in comune (tappa 19): una superficie presa da un'immagine a strati, uno strato
// per materia (mattoni, intonaco, legno, tegole, foglie…), e la luce già nel colore del vertice, cotta sul PC come negli
// altri vestiti. Il numero dello strato sta nell'alfa del colore: `cuoci_paese.py` lo scrive come (strato × 8 + 4) / 255.
// `FORTE` è quanta luce sta nel bianco del colore: una volta e mezza quella del foglio, nei colori come si vedono.
#include "res://assets/disegno.gdshaderinc"

const float FORTE = 1.2024;
uniform sampler2DArray superfici : filter_linear_mipmap, repeat_enable;
varying vec3 dove;

void vertex() {
	dove = vec3(UV, floor(COLOR.a * 255.0 / 8.0));
}
