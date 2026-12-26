shader_type spatial;
// La pelle degli umani (`umano.gdshaderinc`).
// Dove c'è un corpo resta un segno: il contorno si disegna solo fuori da lì (`Corpo.pelle_contorno`).
stencil_mode write, compare_always, 1;
#include "umano.gdshaderinc"
