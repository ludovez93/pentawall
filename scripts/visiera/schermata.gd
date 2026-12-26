class_name SchermataVisiera
extends Control

## **Una schermata della Visiera**: si estende, si aggiungono i bottoni con `posa(bottone, x, y, w, h)` e si scrive
## il resto in `_disegna(p)`, con la penna. Le x sono quelle del disegno, largo 874: se lo schermo è più largo o più
## stretto la colonna resta alla stessa distanza dal bordo destro, e il casco (`casco`) si fa da parte.
##
## Finché è aperta prende i tocchi: quello che c'è sotto non si muove. Nei primi istanti è sorda: il dito che
## stava giocando non deve premere il bottone che gli compare sotto.

const SORDA := 0.35

## Lo sfondo: il campo che si vede, scurito (`scuro`), o il muro della mappa, se `muro` non è vuoto.
var scuro := 0.0
var muro: Texture2D = null
var casco: CascoVisiera = null
## Di quanto il casco sta più a sinistra del suo posto, in punti.
var casco_a_sinistra := 0.0
var eta := 0.0
var _u := 1.0
var _dietro: Control
var _davanti: Control


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_dietro = _tela(_disegna_dietro)
	_davanti = _tela(_disegna_davanti)


func _tela(come: Callable) -> Control:
	var tela := Control.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.draw.connect(come)
	add_child(tela)
	return tela


## Il casco sta fra lo sfondo con le doppie righe e le scritte: le righe gli escono da dietro.
func col_casco(mappa: String, a_sinistra := 0.0) -> void:
	if casco == null:
		casco = CascoVisiera.new()
		casco.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(casco)
		move_child(casco, _davanti.get_index())
	casco_a_sinistra = a_sinistra
	casco.mostra(mappa)
	_disponi()


func posa(bottone: BottoneVisiera, x: float, y: float, w: float, h: float) -> BottoneVisiera:
	bottone.posto = Rect2(x, y, w, h)
	if bottone.get_parent() == null:
		add_child(bottone)
	_disponi()
	return bottone


func apri() -> void:
	eta = 0.0
	visible = true
	_sordi(true)
	_disponi()
	ridisegna()


func chiudi() -> void:
	visible = false


func ridisegna() -> void:
	_dietro.queue_redraw()
	_davanti.queue_redraw()


## Quanto si sposta la colonna perché resti attaccata al bordo destro.
func scarto() -> float:
	return Visiera.largo(size) - Visiera.LARGO


## Una x attaccata al casco e non alla colonna: è da lì che escono le doppie righe. Su uno schermo più largo il
## casco resta al suo posto, e le righe si allungano.
func dal_casco(x: float) -> float:
	return x - maxf(scarto(), 0.0)


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_RESIZED and _dietro != null:
		_disponi()
		ridisegna()


func _disponi() -> void:
	if size.y <= 0.0:
		return
	_u = Visiera.unita(size)
	var via := scarto()
	if casco != null:
		casco.unita(_u)
		casco.spostato = casco_a_sinistra - minf(via, 0.0)
	for figlio in get_children():
		if figlio is BottoneVisiera:
			var b := figlio as BottoneVisiera
			b.metti(Rect2((b.posto.position + Vector2(via, 0.0)) * _u, b.posto.size * _u), _u)


func _process(delta: float) -> void:
	if not visible:
		return
	eta += delta
	_sordi(eta < SORDA)
	_a_ogni_fotogramma(delta)


## Subito, non al prossimo fotogramma: sul telefono lo stesso tocco arriva due volte, come dito e come mouse.
func _sordi(si: bool) -> void:
	for figlio in get_children():
		if figlio is BottoneVisiera:
			(figlio as BottoneVisiera).disabled = si


func _disegna_dietro() -> void:
	if muro != null:
		_dietro.draw_texture_rect(muro, Rect2(Vector2.ZERO, size), false)
	elif scuro > 0.0:
		_dietro.draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.039, 0.055, scuro))
	var p := Penna.new(_dietro, _u, scarto())
	_righe(p)
	p.posa()


func _disegna_davanti() -> void:
	var p := Penna.new(_davanti, _u, scarto())
	_disegna(p)
	p.posa()


## Da riscrivere: quello che passa dietro al casco, cioè le doppie righe che ne escono.
func _righe(_p: Penna) -> void:
	pass


## Da riscrivere: le scritte e tutto il resto.
func _disegna(_p: Penna) -> void:
	pass


## Da riscrivere, se qualcosa si muove.
func _a_ogni_fotogramma(_delta: float) -> void:
	pass
