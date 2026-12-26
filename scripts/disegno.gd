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


# ------------------------------------------------------------------ il lavoro di un giro

static var _prima_del_disegno := 0


## **Nell'app la fine del disegno arriva quando lo schermo ha preso il fotogramma**, e dentro c'è anche l'attesa della scheda: contando
## fin lì il lavoro è sempre quasi tutto il giro (misurato: 5,5 ms su 6,2 con la scheda libera, e di lavoro vero erano 2). La
## nitidezza non sarebbe mai scesa (`Resa`), e `lavoro=` nella sonda non avrebbe voluto dire niente. Va chiamata prima di `lavoro`.
static func ascolta(vista: Viewport) -> void:
	if not lineare():
		return
	RenderingServer.viewport_set_measure_render_time(vista.get_viewport_rid(), true)
	if not RenderingServer.frame_pre_draw.is_connected(_comincia_il_disegno):
		RenderingServer.frame_pre_draw.connect(_comincia_il_disegno)


static func _comincia_il_disegno() -> void:
	_prima_del_disegno = Time.get_ticks_usec()


## Quanti millesimi ha lavorato il gioco da `inizio`, a disegno finito. Nella pagina è il tempo passato, come sempre; nell'app sono gli
## script, fino a dove comincia il disegno, più il tempo che il disegno prende al processore.
static func lavoro(inizio: int, vista: Viewport) -> float:
	if not lineare():
		return float(Time.get_ticks_usec() - inizio) / 1000.0
	return float(maxi(_prima_del_disegno - inizio, 0)) / 1000.0 + RenderingServer.get_frame_setup_time_cpu() \
			+ RenderingServer.viewport_get_measured_render_time_cpu(vista.get_viewport_rid())
