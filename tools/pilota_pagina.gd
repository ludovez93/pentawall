extends "res://tools/prova_pilotato.gd"

## **Il pilota dentro alla pagina** (tappa 25, 29/12/2026): la stessa partita di `prova_pilotato.gd`, giocata nel browser, che lascia scritto alla pagina
## quando succedono le cose (`window.__g.segno`): il VIA, il primo sparo, il primo colpo preso, la prima palla in mano, il primo rientro, la fine. Chi
## misura da fuori (`tappa25/attrezzi/pilota_pagina.js`) ci mette accanto i programmi compilati e i fotogrammi lunghi.
## `visuale_dopo`: la visuale si cambia dalla pausa dopo dieci secondi, e di nuovo ogni otto (sul PC senza finestra: `-- scontro visuale_dopo`).

const OGNI := 8.0
const LA_PRIMA := 10.0

var _detti := {}
var _era_fuori := false
var _cambia_a := -1.0
var _cambiando := false


## Nella pagina i castelli stanno in un pacchetto a parte: prima arriva quello, poi si gioca.
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var mappa := a.trim_prefix("mappa=")
		if a.begins_with("mappa=") and Pacchetto.c_e(mappa) and not Mappe.pronta(mappa):
			while Pacchetto.stato(mappa)[0] == Pacchetto.CERCA:
				await process_frame
			Pacchetto.prendi(mappa)
			while Pacchetto.stato(mappa)[0] in [Pacchetto.ARRIVA, Pacchetto.QUI, Pacchetto.MANCA]:
				await process_frame
			print("PAGINA pacchetto montato: ", Pacchetto.monta(mappa))
	_lavora()


func _segno(nome: String, sempre := false) -> void:
	if not sempre and _detti.has(nome):
		return
	_detti[nome] = true
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__g && window.__g.segno('%s')" % nome)
	print("PAGINA %6.1f s  %s" % [_tempo, nome])


func _process(_passo: float) -> bool:
	if current_scene is Arena:
		_segno("in campo")
	return false


func _un_fotogramma(passo: float) -> void:
	if not _detti.has("via"):
		_segno("via")
		_tu.sparato.connect(func(_muri: int) -> void: _segno("primo sparo"))
		_tu.preso_da.connect(func(_chi: Object, _punti: int, _muri: int) -> void: _segno("primo colpo preso"))
		_tu.saltato.connect(func() -> void: _segno("primo salto"))
		_tu.schivato.connect(func() -> void: _segno("prima schivata"))
		if Mappe.argomenti().has("visuale_dopo"):
			_cambia_a = LA_PRIMA
	if _arena.fuori() != _era_fuori:
		_era_fuori = not _era_fuori
		_segno("fuori" if _era_fuori else "rientro")
	if _modo == "palla" and not _arena.palle().portate_da(_tu).is_empty():
		_segno("prima palla")
	if _cambiando:
		return
	if _cambia_a > 0.0 and _tempo > _cambia_a and not _arena.fuori():
		_cambia_a = _tempo + OGNI
		_cambia_la_visuale()
		return
	super(passo)


## Coi tocchi: PAUSA, «Visuale: …», RIPRENDI.
func _cambia_la_visuale() -> void:
	_cambiando = true
	_lascia_il_tasto()
	_lascia_il_tasto()
	_alza_tutto()
	await _tocca(_comandi.get("_bottone_pausa"))
	await _riposa(40)
	var primi: Array = (_comandi.get("_pausa") as Node).get("_primi")
	await _tocca(primi[3])
	_segno("visuale dalla pausa: " + ("occhi" if _tu.in_prima_persona() else "dietro"), true)
	await _riposa(20)
	await _tocca(primi[2])
	_segno("riprende", true)
	await _riposa(2)
	_appoggia_la_mira()
	_tocco(DITO_LEVA, _punto(LEVA), true)
	_leva_giu = true
	_cambiando = false


func _fine(errore: String, modalita_di_prima: int) -> void:
	_segno("fine")
	super(errore, modalita_di_prima)
