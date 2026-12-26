class_name SchermataVisiera
extends Control

## **Una schermata della Visiera**: si estende, si aggiungono i bottoni con `posa(bottone, x, y, w, h)` e si scrive
## il resto in `_disegna(p)`, con la penna. Le x sono quelle del disegno, largo 874: se lo schermo è più largo o più
## stretto la colonna resta alla stessa distanza dal bordo destro, e il casco (`casco`) si fa da parte.
##
## Finché è aperta prende i tocchi: quello che c'è sotto non si muove. Nei primi istanti è sorda: il dito che
## stava giocando non deve premere il bottone che gli compare sotto.

const SORDA := 0.35
## Da una schermata all'altra (`vai_a`): il casco scorre dal posto che aveva al suo, la colonna entra da destra e
## quella di prima se ne va; tornando indietro, al contrario. Durate in secondi, distanze in punti.
const SCORRE := 0.28
const ESCE := 0.11
const DA_DESTRA := 90.0
const DA_SINISTRA := -36.0
const FUORI_A_SINISTRA := 400.0

const VELO := Color(0.035, 0.039, 0.055)

## Lo sfondo: il campo che si vede, scurito (`scuro`), o il muro della mappa, se `muro` non è vuoto.
var scuro := 0.0
var muro: Texture2D = null
var casco: CascoVisiera = null
## Di quanto il casco sta più a sinistra del suo posto, in punti.
var casco_a_sinistra := 0.0:
	set(v):
		casco_a_sinistra = v
		if _moto == null:
			_casco_ora = v
var eta := 0.0
var _u := 1.0
var _dietro: Control
var _davanti: Control
## Dove sta il casco adesso, mentre scorre: in punti a sinistra del suo posto, come `casco_a_sinistra`.
var _casco_ora := 0.0
## Quanto è fuori posto la colonna, in punti, e quanto si vede.
var _colonna_dx := 0.0
var _colonna_alfa := 1.0
var _moto: Tween = null
var _esce := false
## Lo sfondo di prima, finché non è coperto da quello nuovo (`_quota_muro` da 0 a 1).
var _muro_prima: Texture2D = null
var _quota_muro := 1.0
var _cambio_muro: Tween = null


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
	if mappa != "":
		casco.mostra(mappa)
	_disponi()


## Il casco e il muro della mappa: lo sfondo di tutti i menù.
func della_mappa(mappa: String, a_sinistra := 0.0) -> void:
	muro = Visiera.della_mappa("stanza", mappa)
	_ferma_il_muro()
	col_casco(mappa, a_sinistra)


## Si cambia mappa con la schermata aperta: il riflesso nuovo entra da destra, casco e muro sfumano.
func cambia_mappa(mappa: String) -> void:
	if casco == null or casco.mappa_mostrata() == mappa:
		return
	_muro_prima = muro
	muro = Visiera.della_mappa("stanza", mappa)
	casco.passa_a(mappa)
	_sfuma_il_muro(CascoVisiera.CAMBIO)


func _sfuma_il_muro(durata: float) -> void:
	if _cambio_muro != null:
		_cambio_muro.kill()
	_quota_muro = 0.0
	_cambio_muro = create_tween()
	_cambio_muro.tween_method(func(t: float) -> void:
		_quota_muro = t
		_dietro.queue_redraw(), 0.0, 1.0, durata)
	_cambio_muro.tween_callback(_ferma_il_muro)


func _ferma_il_muro() -> void:
	if _cambio_muro != null:
		_cambio_muro.kill()
		_cambio_muro = null
	_muro_prima = null
	_quota_muro = 1.0
	_dietro.queue_redraw()


func posa(bottone: BottoneVisiera, x: float, y: float, w: float, h: float) -> BottoneVisiera:
	bottone.posto = Rect2(x, y, w, h)
	if bottone.get_parent() == null:
		add_child(bottone)
		bottone.pressed.connect(Suoni.tocco)
		if bottone.nudo:
			# Il suo segno lo disegna la schermata: si riaccende e si rispegne col dito.
			bottone.button_down.connect(_ridisegna_davanti)
			bottone.button_up.connect(_ridisegna_davanti)
	_disponi()
	return bottone


## **La freccia «indietro» sta sempre nello stesso punto**, in alto a sinistra, qualunque sia la schermata (tappa 20, passo D:
## stava in tre posti diversi). Non segue né la colonna né il casco, e sopra al casco si legge perché ha il suo tondo scuro.
const INDIETRO := Rect2(48, 21, 44, 44)


func posa_l_indietro() -> BottoneVisiera:
	var b := BottoneVisiera.area("Indietro")
	b.indietro = true
	return posa(b, INDIETRO.position.x, INDIETRO.position.y, INDIETRO.size.x, INDIETRO.size.y)


## Un cursore: `x`, `y` e `w` sono quelli del disegno, da dove comincia il meno a dove finisce il più.
func posa_cursore(cursore: CursoreVisiera, x: float, y: float, w: float) -> CursoreVisiera:
	cursore.posto = Rect2(x - CursoreVisiera.MARGINE, y, w + 2.0 * CursoreVisiera.MARGINE, CursoreVisiera.ALTO)
	add_child(cursore)
	_disponi()
	return cursore


## Un bottone o un cursore che si vede, per nome: è così che lo trovano i collaudi e il pilota.
func bottone(nome: String) -> Control:
	for figlio in get_children():
		if (figlio is BottoneVisiera or figlio is CursoreVisiera) and (figlio as Control).visible \
				and String(figlio.get_meta("nome", "")) == nome:
			return figlio
	return null


func apri() -> void:
	_fermo()
	eta = 0.0
	visible = true
	_sordi(true)
	_disponi()
	ridisegna()


func chiudi() -> void:
	_fermo()
	visible = false


## **Da questa schermata a un'altra.** Le due stanno nello stesso genitore; `indietro` è il verso del ritorno.
func vai_a(altra: SchermataVisiera, indietro := false) -> void:
	# Dove il casco non c'è (i personaggi) se ne va a sinistra, e di là torna.
	var da := _casco_ora if casco != null else FUORI_A_SINISTRA
	altra.apri()
	altra._arriva(da, self, indietro)
	_va_via(indietro, altra.casco == null)


## Se sta andando via per lasciare il posto a un'altra: si vede ancora, ma non è più lei.
func in_uscita() -> bool:
	return _esce


func _arriva(da: float, prima: SchermataVisiera, indietro: bool) -> void:
	if (muro == null) != (prima.muro == null):
		# Da sopra il campo al muro dei menù, o al contrario: lo sfondo non salta.
		_muro_prima = prima.muro
		_sfuma_il_muro(SCORRE)
	var dove := DA_SINISTRA if indietro else DA_DESTRA
	_moto = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_moto.tween_method(func(t: float) -> void:
		_casco_ora = lerpf(da, casco_a_sinistra, t)
		# Si vede quando quella di prima è quasi andata: una sopra l'altra non si leggono.
		_sposta_la_colonna(dove * (1.0 - t), smoothstep(0.45, 1.0, t))
		_disponi()
		_dietro.queue_redraw(), 0.0, 1.0, SCORRE)
	_moto.tween_callback(_fermo)


func _va_via(indietro: bool, col_casco_mio := false) -> void:
	_esce = true
	_sordi(true)
	_dietro.visible = false
	var da := _casco_ora
	if casco != null:
		casco.visible = col_casco_mio
	move_to_front()
	_moto = create_tween()
	_moto.tween_method(func(t: float) -> void:
		if col_casco_mio:
			_casco_ora = lerpf(da, FUORI_A_SINISTRA, t * t)
		# Il casco se ne va più piano della colonna, che intanto deve lasciare il posto alla nuova.
		var via := minf(t * 1.6, 1.0) if col_casco_mio else t
		_sposta_la_colonna(DA_DESTRA * t if indietro else 0.0, (1.0 - via) * (1.0 - via))
		_disponi(), 0.0, 1.0, SCORRE * 0.6 if col_casco_mio else ESCE)
	_moto.tween_callback(chiudi)


## Tutto al suo posto, com'è quando non si muove niente.
func _fermo() -> void:
	if _moto != null:
		_moto.kill()
		_moto = null
	if _esce:
		_esce = false
		_dietro.visible = true
		if casco != null:
			casco.visible = true
	_casco_ora = casco_a_sinistra
	_sposta_la_colonna(0.0, 1.0)
	_disponi()
	_dietro.queue_redraw()


func _sposta_la_colonna(dx: float, alfa: float) -> void:
	_colonna_dx = dx
	_colonna_alfa = alfa


func ridisegna() -> void:
	_dietro.queue_redraw()
	_ridisegna_davanti()


func _ridisegna_davanti() -> void:
	_davanti.queue_redraw()
	for foglio_ in _davanti.get_children():
		(foglio_ as Control).queue_redraw()


## Un foglio sopra alla colonna, che si ridisegna da solo: ci va quello che si muove spesso, così il resto (che sul PC
## costa tre millesimi di secondo) resta com'è.
func foglio(come: Callable) -> Control:
	var tela := Control.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.draw.connect(func() -> void:
		var p := Penna.new(tela, _u, scarto())
		come.call(p)
		p.posa())
	_davanti.add_child(tela)
	return tela


## Quanto si sposta la colonna perché resti attaccata al bordo destro.
func scarto() -> float:
	return Visiera.largo(size) - Visiera.LARGO


## Una x attaccata al casco e non alla colonna: è da lì che escono le doppie righe. Su uno schermo più largo il
## casco resta al suo posto, e le righe si allungano; mentre scorre, lo seguono.
func dal_casco(x: float) -> float:
	return x - maxf(scarto(), 0.0) + casco_a_sinistra - _casco_ora


func _notification(cosa: int) -> void:
	# In piedi non si dispone: sopra c'è «Gira il telefono», e a quella misura le lettere verrebbero enormi.
	if cosa == NOTIFICATION_RESIZED and _dietro != null and not GiraTelefono.in_piedi(size):
		_disponi()
		ridisegna()


## Se c'è uno schermo su cui disporre: col telefono in piedi no.
func _si_dispone() -> bool:
	return is_inside_tree() and size.y > 0.0 and not GiraTelefono.in_piedi(size)


func _disponi() -> void:
	if not _si_dispone():
		return
	_u = Visiera.unita(size)
	var via := scarto()
	if casco != null:
		casco.unita(_u)
		casco.spostato = _casco_ora - minf(via, 0.0)
	_davanti.position.x = _colonna_dx * _u
	_davanti.modulate.a = _colonna_alfa
	for figlio in get_children():
		if figlio is BottoneVisiera or figlio is CursoreVisiera:
			var dove: Rect2 = figlio.posto
			var x := minf(via, 0.0) - _casco_ora if figlio is BottoneVisiera and figlio.sul_casco else via + _colonna_dx
			if figlio is BottoneVisiera and figlio.indietro:
				x = 0.0
			var riquadro := Rect2((dove.position + Vector2(x, 0.0)) * _u, dove.size * _u)
			(figlio as Control).modulate.a = _colonna_alfa
			if (figlio as Control).size.is_equal_approx(riquadro.size):
				# Si sposta e basta: non serve ridisegnarlo.
				(figlio as Control).position = riquadro.position
			else:
				figlio.metti(riquadro, _u)


func _process(delta: float) -> void:
	if not visible:
		return
	eta += delta
	_sordi(sorda() or _esce)
	_a_ogni_fotogramma(delta)


## Se i suoi bottoni non sentono ancora. Chi compare sotto le dita di chi gioca aspetta di più (`VisieraFine`).
func sorda() -> bool:
	return eta < SORDA


## Subito, non al prossimo fotogramma: sul telefono lo stesso tocco arriva due volte, come dito e come mouse.
func _sordi(si: bool) -> void:
	for figlio in get_children():
		if figlio is BottoneVisiera:
			(figlio as BottoneVisiera).disabled = si
		elif figlio is CursoreVisiera:
			(figlio as CursoreVisiera).sordo = si


func _disegna_dietro() -> void:
	var tutto := Rect2(Vector2.ZERO, size)
	if muro != null:
		if _quota_muro < 1.0:
			if _muro_prima != null:
				_dietro.draw_texture_rect(_muro_prima, tutto, false)
			else:
				_dietro.draw_rect(tutto, Color(VELO, 0.8))
		_dietro.draw_texture_rect(muro, tutto, false, Color(1, 1, 1, _quota_muro))
	else:
		if scuro > 0.0:
			_dietro.draw_rect(tutto, Color(VELO, scuro))
		if _muro_prima != null:
			_dietro.draw_texture_rect(_muro_prima, tutto, false, Color(1, 1, 1, 1.0 - _quota_muro))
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
