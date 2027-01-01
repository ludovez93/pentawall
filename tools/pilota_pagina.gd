extends "res://tools/prova_pilotato.gd"

## **Il pilota dentro alla pagina** (tappa 25, 29/12/2026): la stessa partita di `prova_pilotato.gd`, giocata nel browser, che lascia scritto alla pagina
## quando succedono le cose (`window.__g.segno`): il VIA, il primo sparo, il primo colpo preso, la prima palla in mano, il primo rientro, la fine. Chi
## misura da fuori (`tappa25/attrezzi/pilota_pagina.js`) ci mette accanto i programmi compilati e i fotogrammi lunghi.
## `coppie=5` (tappa 26, con `dodici=1`): ogni cinque secondi i due in più escono dal campo o ci rientrano, e un segno dice in quanti si è: dieci e
## dodici si pesano nella stessa partita, a finestre alternate. `piazza`: a ogni finestra tutti nella stessa piazza, davanti a chi gioca (il caso peggiore).
## `mischia` (tappa 26, A SQUADRE): ogni cinque secondi tutti e undici davanti a chi gioca, nella piazza della LIZZA, e si combatte: il momento peggiore. Vale nello SCONTRO in
## dodici e a squadre, per confrontarli.
## `addosso` (tappa 26, la critica): ogni due secondi un compagno davanti alla canna e un avversario a ottanta centimetri dagli occhi: chi si consuma non deve compilare niente.
## `tenuta=10` (tappa 26): fermi nella piazza della LIZZA, coi primi tre avversari davanti che si lasciano colpire, dieci secondi di fuoco tenuto giù a
## raffica, dieci a toccare e ritoccare dall'anca e dieci con «Un colpo alla volta» più in fretta che si può, a giro: un segno dice in quale si è. I fotogrammi si confrontano nella stessa partita.
## `tocchi` (tappa 26): il pilota alza le mani e toglie gli avversari, e le dita sono quelle del browser (`tappa26/attrezzi/tocchi.js`): un segno per ogni dardo, con
## quanto si è in mira, dove si guarda e quanto spinge la leva, e uno quando si entra in mira e se ne esce.
## `conti` (tappa 28): ogni minuto quanti nodi, oggetti e risorse ci sono, e quanti suoni stanno suonando: in dieci minuti non devono crescere.
## `visuale_dopo`: la visuale si cambia dalla pausa dopo dieci secondi, e di nuovo ogni otto (sul PC senza finestra: `-- scontro visuale_dopo`).

const OGNI := 8.0
const LA_PRIMA := 10.0

var _detti := {}
var _era_fuori := false
var _cambia_a := -1.0
var _cambiando := false


## Nella pagina i castelli stanno in un pacchetto a parte: prima arriva quello, poi si gioca.
func _initialize() -> void:
	await process_frame
	print("PAGINA motore di fisica: ", await load("res://tools/prova_motore.gd").adesso(root))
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
	if Mappe.argomenti().has("conti") and int(_tempo / 60.0) != int((_tempo - passo) / 60.0):
		_segno("conti nodi %d oggetti %d risorse %d suoni %d" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT),
				Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), root.find_children("*", "AudioStreamPlayer3D", true, false).filter(func(s: AudioStreamPlayer3D) -> bool: return s.playing).size()
				+ root.find_children("*", "AudioStreamPlayer", true, false).filter(func(s: AudioStreamPlayer) -> bool: return s.playing).size()], true)
	if _comandi.vita_mostrata() >= 0.0 and _comandi.vita_mostrata() <= QuadroVisiera.VITA_BASSA:
		_segno("vita bassa")
	if _comandi.bordo_della_vita().y > 0.5:
		_segno("la vita torna")
	if _solo_le_dita_del_browser() or _tieni_e_ritocca(passo):
		return
	_a_coppie(passo)
	_in_mischia(passo)
	_addosso(passo)
	if _modo == "palla" and not _arena.palle().portate_da(_tu).is_empty():
		_segno("prima palla")
	if _cambiando:
		return
	if _cambia_a > 0.0 and _tempo > _cambia_a and not _arena.fuori():
		_cambia_a = _tempo + OGNI
		_cambia_la_visuale()
		return
	super(passo)


## La LIZZA, e dove stanno gli undici rispetto a chi gioca: quelli del banco (`BancoScheda._vai`), da cinque a dodici metri.
const PIAZZA := Vector3(-52.0, 0.3, 46.0)
const VERSO := -64.9
const DAVANTI := [Vector2(-1.6, -5.0), Vector2(1.4, -7.0), Vector2(-3.2, -8.5), Vector2(3.0, -10.0), Vector2(0.4, -12.0), Vector2(-2.2, -6.4),
		Vector2(2.3, -5.6), Vector2(-0.6, -9.4), Vector2(1.0, -11.0), Vector2(-1.4, -10.4), Vector2(3.4, -8.0)]
var _ogni_coppia := -1.0
var _finestra := 0
var _manca := 0.0
var _tolti: Array[Dictionary] = []
var _disegni := 0.0
var _giri := 0


func _a_coppie(passo: float) -> void:
	if _ogni_coppia < 0.0:
		_ogni_coppia = 0.0
		for a in Mappe.argomenti():
			if a.begins_with("coppie="):
				_ogni_coppia = float(a.trim_prefix("coppie="))
	if _ogni_coppia == 0.0:
		return
	_manca -= passo
	_disegni += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_giri += 1
	if _manca > 0.0:
		return
	if _finestra > 0:
		_segno("disegni %d" % roundi(_disegni / _giri), true)
	_disegni = 0.0
	_giri = 0
	_manca = _ogni_coppia
	# Dodici, dieci, dieci, dodici: così quello che cambia piano nella partita non va tutto da una parte.
	var in_dieci := _finestra % 4 in [1, 2]
	_finestra += 1
	var righe: Array[Dictionary] = _arena.get("_concorrenti")
	if in_dieci and _tolti.is_empty():
		_tolti = [righe[10], righe[11]]
		righe.resize(10)
	elif not in_dieci and not _tolti.is_empty():
		righe.append_array(_tolti)
		_tolti.clear()
	for riga: Dictionary in _tolti:
		(riga["corpo"] as Node3D).visible = false
		(riga["corpo"] as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
	for bot in _arena.avversari():
		bot.visible = true
		bot.process_mode = Node.PROCESS_MODE_INHERIT
	if Mappe.argomenti().has("piazza"):
		var giro := Basis(Vector3.UP, deg_to_rad(VERSO))
		if not _arena.fuori():
			_tu.global_position = PIAZZA
			_tu.punta(VERSO, -2.0)
		var i := 0
		for bot in _arena.avversari():
			bot.global_position = PIAZZA + giro * Vector3(DAVANTI[i].x, 0.0, DAVANTI[i].y)
			bot.velocity = Vector3.ZERO
			i += 1
	_segno("in %d" % righe.size(), true)


var _fra_mischie := 0.0


func _in_mischia(passo: float) -> void:
	if not Mappe.argomenti().has("mischia"):
		return
	_fra_mischie -= passo
	if _fra_mischie > 0.0 or _arena.fuori():
		return
	_fra_mischie = 5.0
	var giro := Basis(Vector3.UP, deg_to_rad(VERSO))
	_tu.global_position = PIAZZA
	_tu.punta(VERSO, -2.0)
	var i := 0
	for bot in _arena.avversari():
		bot.global_position = PIAZZA + giro * Vector3(DAVANTI[i].x, 0.0, DAVANTI[i].y)
		bot.velocity = Vector3.ZERO
		i += 1
	_segno("mischia", true)


var _fra_addosso := 3.0


## Ogni due secondi uno di chi gioca a due passi davanti alla canna, e un altro (un avversario) che gli finisce addosso agli occhi.
func _addosso(passo: float) -> void:
	if not Mappe.argomenti().has("addosso"):
		return
	_fra_addosso -= passo
	if _fra_addosso > 0.0 or _arena.fuori():
		return
	_fra_addosso = 2.0
	var suoi := _arena.avversari().filter(func(b: Avversario) -> bool: return b.con_te)
	var loro := _arena.avversari().filter(func(b: Avversario) -> bool: return not b.con_te)
	if not suoi.is_empty():
		suoi[0].global_position = _tu.global_position - _tu.global_basis.z * 2.2
	loro[0].global_position = _tu.global_position - _tu.global_basis.z * 0.85
	_segno("addosso", true)


var _dal_browser := false
var _era_in_mira := 0.0


func _solo_le_dita_del_browser() -> bool:
	if not Mappe.argomenti().has("tocchi"):
		return false
	if not _dal_browser:
		_dal_browser = true
		_alza_tutto()
		for chi: Avversario in _arena.avversari():
			chi.process_mode = Node.PROCESS_MODE_DISABLED
			chi.global_position = Vector3(0, -80, 0)
		_tu.sparato.connect(func(_muri: int) -> void:
			_segno("dardo %.2f %.1f %.2f" % [_tu.in_mira(), rad_to_deg(_tu.rotation.y), _comandi.movimento().length()], true))
		_segno("pronto", true)
	var adesso := _tu.in_mira()
	if adesso != _era_in_mira and (adesso == 0.0 or adesso == 1.0):
		_segno("in mira" if adesso == 1.0 else "larghi", true)
	_era_in_mira = adesso
	return true


var _ogni_tenuta := -1.0
var _tenuta_da := 0.0
var _a_lungo := false
var _col_dito := false
var _prossimo_tocco := 0.0
var _ogni_tocco := 0.25
var _quale_finestra := 0


## La raffica tenuta e il colpo solo, a finestre alternate. Rende `true` se si gioca così.
func _tieni_e_ritocca(passo: float) -> bool:
	if _ogni_tenuta < 0.0:
		_ogni_tenuta = 0.0
		for a in Mappe.argomenti():
			if a.begins_with("tenuta="):
				_ogni_tenuta = float(a.trim_prefix("tenuta="))
	if _ogni_tenuta == 0.0:
		return false
	_tenuta_da -= passo
	if _tenuta_da <= 0.0:
		_tenuta_da = _ogni_tenuta
		if _col_dito:
			_tocco(DITO_TASTO, _pulsante("FUOCO").get_global_rect().get_center(), false)
		_col_dito = false
		var quale: String = ["tenuta", "uno alla volta", "anca", "anca", "uno alla volta", "tenuta"][_quale_finestra % 6]
		_a_lungo = quale == "tenuta"
		_ogni_tocco = 0.25 if quale == "anca" else Giocatore.CADENZA + 0.02
		_quale_finestra += 1
		Preferenze.prova("sparo", "uno" if quale == "uno alla volta" else "raffica")
		_segno("%s, a segno finora %d su %d" % [quale, _a_segno, _dardi], true)
	var giro := Basis(Vector3.UP, deg_to_rad(VERSO))
	if _arena.fuori():
		return true
	_conta_i_colpi_a_segno()
	_tu.proteggi(1.0)
	_tu.global_position = PIAZZA
	_tu.punta(VERSO + 14.0 * sin(_tempo * 0.9), -2.0)
	var i := 0
	for bot in _arena.avversari():
		bot.global_position = PIAZZA + giro * Vector3(DAVANTI[i].x, 0.0, DAVANTI[i].y)
		bot.velocity = Vector3.ZERO
		i += 1
	var fuoco := _pulsante("FUOCO")
	if fuoco == null or not fuoco.visible:
		_col_dito = false
		return true
	var dove := fuoco.get_global_rect().get_center()
	if _a_lungo:
		if not _col_dito:
			_tocco(DITO_TASTO, dove, true)
			_col_dito = true
	else:
		_prossimo_tocco -= passo
		if _prossimo_tocco <= 0.0:
			_col_dito = not _col_dito
			_tocco(DITO_TASTO, dove, _col_dito)
			_prossimo_tocco = 0.08 if _col_dito else _ogni_tocco - 0.08
	return true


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
