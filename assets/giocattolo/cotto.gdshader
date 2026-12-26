shader_type spatial;
// Le forme di un posto cotto (tappa 18, `Vestito`): niente luce da calcolare, niente immagini da leggere.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/giocattolo/cotto.gdshaderinc"

void fragment() {
	ALBEDO = COME_SI_VEDE(colore);
}
