class_name Disegno
extends RefCounted

## **In quale dei due disegni di Godot si gira** (tappa 22). La pagina web usa Compatibility, l'app dell'iPhone Mobile, e i
## conti sui colori sono diversi: Compatibility mescola i colori come si vedono (sRGB), Mobile li mescola lineari e li
## converte alla fine. Per gli shader nostri ci pensa `assets/disegno.gdshaderinc`; qui sta quello che serve ai materiali di
## serie. In Compatibility ogni funzione restituisce quello che riceve: la pagina non cambia di un pixel.


static func lineare() -> bool:
	return RenderingServer.get_current_rendering_method() in ["mobile", "forward_plus"]


## **Una trasparenza che si veda uguale.** Mescolato lineare, un velo scuro sparisce e uno chiaro si mangia quello che ha
## dietro. L'opacità si ricalcola perché il risultato sia lo stesso sopra un fondo chiaro come un pavimento (`dietro`): non può essere uguale
## su ogni fondo, ma su quelli dell'arena la differenza non si vede.
static func velo(colore: Color, dietro := 0.7) -> Color:
	if not lineare() or colore.a <= 0.0 or colore.a >= 1.0:
		return colore
	var fondo := Color(dietro, dietro, dietro).srgb_to_linear()
	var pieno := colore.srgb_to_linear()
	var voluto := Color(dietro, dietro, dietro).lerp(Color(colore, 1.0), colore.a).srgb_to_linear()
	var sopra := 0.0
	var sotto := 0.0
	for i in 3:
		sopra += (voluto[i] - fondo[i]) * (pieno[i] - fondo[i])
		sotto += (pieno[i] - fondo[i]) * (pieno[i] - fondo[i])
	return Color(colore, clampf(sopra / sotto, 0.0, 1.0)) if sotto > 0.0001 else colore
