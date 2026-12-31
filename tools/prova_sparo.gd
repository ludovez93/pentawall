extends SceneTree

## Collaudo dello **sparo a raffica** (tappa 26, 29/12/2026: «che spari senza mirare, e se tieni premuto si mira e spara allo stesso tempo»).
##
## L'arena vera, il personaggio vero, e i tocchi che passano dal motore come sul telefono (`MotoreWeb` di `prova_comandi`): il tocco corto, quello
## tenuto, quello trascinato, i due pollici, il dito che esce dal bottone, la notifica che se lo riprende. Ogni regola ha la sua controprova, quasi
## sempre lo stesso gesto con «Un colpo alla volta», che deve fare come faceva prima.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_sparo.gd [-- mappa=castellone] [modo=gara|palla]
## Con `modo` fa solo le regole che valgono dappertutto (VIA, tocco, raffica), in quella modalità.

const Dita := preload("res://tools/prova_comandi.gd")
const LEVA := 4
const FUOCO := 17
const ALTRO := 23

var _o := {}
var _arena: Arena
var _tu: Giocatore
var _comandi: Comandi
var _web := Dita.MotoreWeb.new()
var _prove := 0
var _errori := 0
var _in_fondo := 0
## La camera com'è quando si disegna: il braccio la rimette al suo posto a ogni passo della fisica, e chi gioca la porta avanti subito dopo.
var _camera_vista := Vector3.ZERO
var _guarda := Guarda.new()


class Guarda extends Node:
	var fai: Callable
	func _process(_delta: float) -> void:
		fai.call()


## I dardi di chi gioca: `[l'istante, dove parte, dove va, quanto era in mira]`.
var _dardi: Array[Array] = []
var _ora := 0.0
var _qui := []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_lavora()


func _lavora() -> void:
	seed(26)
	Preferenze.usa("user://prova_sparo_%d.cfg" % OS.get_process_id())
	Preferenze.ricomincia()
	Mappe.file = "user://prova_sparo_mappa_%d.cfg" % OS.get_process_id()
	_conta("di serie si spara a raffica", Preferenze.a_raffica())
	var modo: String = _o.get("modo", "scontro")
	Arena.mappa = _o.get("mappa", "palestra")
	Arena.modo_partita = true
	Modalita._scelta = {"scontro": Modalita.SCONTRO, "gara": Modalita.GARA, "palla": Modalita.PALLA}[modo]
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	while not bool(_arena.get("_sfida")):
		await process_frame
	_tu = _arena.giocatore()
	_comandi = _arena.comandi()
	_tu.sparato.connect(func(_muri: int) -> void:
		var d := Proiettile.del_volo(Proiettile._ultimo_volo)
		_dardi.append([_ora, d.global_position, d.verso(), _tu.in_mira(), bool(_tu.get("_in_mira"))]))
	physics_frame.connect(func() -> void: _ora += 1.0 / 60.0)
	_guarda.process_priority = 1000
	_guarda.fai = func() -> void: _camera_vista = _tu.camera().global_position
	root.add_child(_guarda)
	print("LO SPARO, %s, %s" % [Arena.mappa, modo])

	await _fino_al_via()
	_arena.set("_tempo", 100000.0)
	if modo == "scontro":
		await _togli_gli_altri()
		_qui = [_tu.global_position, rad_to_deg(_tu.rotation.y)]
		for prova: Callable in [_il_tocco_corto, _il_tocco_tenuto, _la_mira, _la_sensibilita, _tocca_e_ritocca, _i_due_pollici, _la_notifica, _preso_col_dito_giu,
				_dall_anca, _i_dardi_si_riusano, _un_colpo_alla_volta, _coi_mancini, _col_mouse, _gli_altri_come_prima, _i_suoni]:
			await _in_posizione()
			await prova.call()
			_in_fondo += 1
		_conta("le prove sono arrivate in fondo", _in_fondo == 15, "%d su 15" % _in_fondo)
	else:
		await _il_tocco_corto()
		await _il_tocco_tenuto()
	for file: String in [Preferenze.file, Mappe.file]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("%d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)


# ------------------------------------------------------------------ le regole

## **Fino al VIA non si spara, e il dito già giù comincia lì.**
func _fino_al_via() -> void:
	await _passi(10)
	await _giu(FUOCO, _bottone())
	var larghi := true
	var presto := 0
	while _arena.conto_alla_rovescia() > 0.0:
		larghi = larghi and _tu.in_mira() == 0.0
		presto = _dardi.size()
		await _passi(1)
	_conta("fino al VIA non si spara e non si mira, nemmeno col dito giù", presto == 0 and larghi, "%d dardi" % presto)
	var via := _ora
	await _passi(40)
	_conta("il dito già giù al VIA comincia lì: il primo dardo subito, poi la raffica", _dardi.size() == 4 and _dardi[0][0] - via < 0.05
			and _tu.in_mira() == 1.0, "%s, in mira %.2f" % [_tempi(via), _tu.in_mira()])
	await _su(FUOCO, _bottone())
	await _passi(20)


## **Il dito scende e parte un dardo, uno solo**, dall'anca.
func _il_tocco_corto() -> void:
	_dardi.clear()
	var da := _ora
	await _giu(FUOCO, _bottone())
	_conta("il dito scende: il dardo parte subito", _dardi.size() == 1 and _dardi[0][0] - da < 0.04, _tempi(da))
	await _passi(5)
	await _su(FUOCO, _bottone())
	await _passi(40)
	_conta("alzato presto: un dardo solo, e mai in mira", _dardi.size() == 1 and _dardi[0][3] == 0.0 and _tu.in_mira() == 0.0, _tempi(da))
	# Giù e su fra due letture del gioco: il dardo parte lo stesso.
	_dardi.clear()
	for evento: InputEvent in _web.eventi(Dita.MotoreWeb.GIU, [[FUOCO, _sulla_tela(_bottone())]]) + _web.eventi(Dita.MotoreWeb.SU, [[FUOCO, _sulla_tela(_bottone())]]):
		Input.parse_input_event(evento)
	await _passi(20)
	_conta("anche il tocco più svelto che c'è ne fa partire uno", _dardi.size() == 1, "%d" % _dardi.size())
	# Correndo il dito sul bottone è il secondo, e il motore gliela racconta in un altro ordine (`prova_comandi`, LANCIA).
	await _giu(LEVA, _leva())
	_dardi.clear()
	for i in 3:
		await _giu(FUOCO, _bottone())
		await _passi(4)
		await _su(FUOCO, _bottone())
		await _passi(20)
	await _su(LEVA, _leva())
	_conta("con l'altro pollice sulla leva, tre tocchi sono tre dardi", _dardi.size() == 3, "%d" % _dardi.size())
	await _passi(20)


## **Tenuto: dopo due decimi si mira, e si spara finché si tiene**, cinque al secondo.
func _il_tocco_tenuto() -> void:
	_dardi.clear()
	var da := _ora
	await _giu(FUOCO, _bottone())
	var entrato := -1.0
	var dentro := -1.0
	while _ora - da < 3.0:
		await _passi(1)
		if entrato < 0.0 and _tu.in_mira() > 0.0:
			entrato = _ora - da
		if dentro < 0.0 and _tu.in_mira() >= 1.0:
			dentro = _ora - da
	_conta("dopo due decimi si entra in mira, in un decimo e mezzo", entrato > 0.18 and entrato < 0.28 and dentro - entrato < 0.18, "da %.2f a %.2f s" % [entrato, dentro])
	var attese := range(1, _dardi.size()).map(func(i: int) -> float: return _dardi[i][0] - _dardi[i - 1][0])
	_conta("cinque dardi al secondo, mai più vicini di due decimi", absi(_dardi.size() - 15) <= 1 and attese.min() > 0.182 and attese.max() < 0.235,
			"%d in 3 s, da %.3f a %.3f s l'uno dall'altro" % [_dardi.size(), attese.min(), attese.max()])
	_conta("il primo è dall'anca, tutti gli altri in mira", not _dardi[0][4] and _dardi.slice(1).all(func(d: Array) -> bool: return d[4]))
	var quanti := _dardi.size()
	var fuori := _bottone() + Vector2(-160, -90)
	await _muovi(FUOCO, fuori)
	await _passi(30)
	_conta("il dito che esce dal bottone continua a sparare", _dardi.size() >= quanti + 2 and _tu.in_mira() == 1.0, "%d dardi in più" % (_dardi.size() - quanti))
	await _su(FUOCO, fuori)
	quanti = _dardi.size()
	await _passi(7)
	_conta("alzato: si smette, e in un decimo si è di nuovo larghi", _dardi.size() == quanti and _tu.in_mira() == 0.0, "in mira %.2f" % _tu.in_mira())


## **In mira**: il campo si stringe, la camera viene avanti o il lanciadardi sale, il passo rallenta. E il mirino non si muove di un punto.
func _la_mira() -> void:
	for visuale: String in ["dietro", "occhi"]:
		Preferenze.scrivi("visuale", visuale)
		await _in_posizione()
		_guarda_dritto()
		await _passi(30)
		var c := _tu.camera()
		var largo := tan(deg_to_rad(c.fov) * 0.5)
		var braccio := _camera_vista.distance_to((_tu.get("_testa") as Node3D).global_position)
		var mirato := _sotto_al_mirino()
		var bocca := c.unproject_position(_tu._braccia.bocca()) / root.get_visible_rect().size
		_dardi.clear()
		await _giu(FUOCO, _bottone())
		var storto := 0.0
		var campi := []
		for i in 120:
			await _passi(1)
			storto = maxf(storto, _sotto_al_mirino().distance_to(mirato))
			if i > 40:
				campi.append(tan(deg_to_rad(c.fov) * 0.5))
		_conta("%s: in mira quello che si ha davanti si vede %.1f volte più grande" % [visuale, Giocatore.INGRANDISCE],
				absf(largo / campi.min() - Giocatore.INGRANDISCE) < 0.03, "%.2f" % (largo / campi.min()))
		_conta("%s: il rinculo muove la vista di un filo" % visuale, campi.max() / campi.min() > 1.004 and campi.max() / campi.min() < 1.03, "%.1f %%" % (100.0 * (campi.max() / campi.min() - 1.0)))
		_conta("%s: e il mirino sta fermo sullo stesso punto, entrando in mira e per due secondi di raffica" % visuale, storto < 0.02, "%.3f metri" % storto)
		var versi := _dardi.slice(1).map(func(d: Array) -> float: return rad_to_deg((d[2] as Vector3).angle_to(_dardi[1][2])))
		_conta("%s: a dito fermo i dardi vanno tutti nello stesso posto" % visuale, versi.max() < 0.02, "%.3f gradi, %d dardi" % [versi.max(), versi.size()])
		if visuale == "dietro":
			var adesso := _camera_vista.distance_to((_tu.get("_testa") as Node3D).global_position)
			_conta("dietro: la camera si avvicina alla spalla", adesso < braccio - 0.8, "da %.2f a %.2f metri" % [braccio, adesso])
			_conta("dietro: la linea di mira c'è", _linea_si_vede())
		else:
			var su := c.unproject_position(_tu._braccia.bocca()) / root.get_visible_rect().size
			_conta("occhi: il lanciadardi va in mezzo, subito sotto al mirino e senza coprirlo", absf(su.x - 0.5) < 0.02 and bocca.x > 0.54 and su.y > 0.57 and su.y < 0.625, "da %s a %s" % [bocca.snappedf(0.001), su.snappedf(0.001)])
		await _su(FUOCO, _bottone())
		await _passi(15)
		_conta("%s: dall'anca la linea di mira non c'è" % visuale, not _linea_si_vede())
	Preferenze.scrivi("visuale", "dietro")
	# Il passo.
	var passi := []
	for in_mira: bool in [false, true]:
		await _in_posizione()
		await _giu(LEVA, _leva())
		await _muovi(LEVA, _leva() + Vector2(0, -Comandi.RAGGIO_LEVA))
		if in_mira:
			await _giu(FUOCO, _bottone())
		await _passi(45)
		passi.append(Vector2(_tu.velocity.x, _tu.velocity.z).length())
		if in_mira:
			await _su(FUOCO, _bottone())
		await _su(LEVA, _leva())
	_conta("in mira si cammina più piano, a otto decimi", absf(passi[1] / passi[0] - Giocatore.PASSO_IN_MIRA) < 0.03, "%.2f contro %.2f m/s" % [passi[1], passi[0]])


## **La velocità della visuale l'ha scelta lui**: dall'anca è quella di sempre, e in mira lo stesso trascinamento porta il mirino alla stessa distanza
## sullo schermo. Trascinando lo stesso dito che spara.
func _la_sensibilita() -> void:
	for visuale: String in ["dietro", "occhi"]:
		Preferenze.scrivi("visuale", visuale)
		var spostati := []
		var girati := []
		for in_mira: bool in [false, true]:
			await _in_posizione()
			_guarda_dritto()
			await _passi(20)
			var dito := FUOCO if in_mira else ALTRO
			var da := _bottone() if in_mira else root.get_visible_rect().size * Vector2(0.62, 0.35)
			await _giu(dito, da)
			await _passi(40)
			var punto := _tu.camera().global_position - _tu.camera().global_basis.z * 200.0
			var giro := _tu.rotation.y
			for i in 4:
				await _muovi(dito, da + Vector2(-20, 0) * (i + 1))
			# Il campo a riposo: il rinculo dell'ultimo dardo si deve essere spento.
			await _passi(1)
			girati.append(rad_to_deg(absf(angle_difference(giro, _tu.rotation.y))))
			var c := _tu.camera()
			var qui := c.global_basis.inverse() * (punto - c.global_position)
			var campo := tan(deg_to_rad(Giocatore.CAMPO_TERZA if visuale == "dietro" else Giocatore.CAMPO_PRIMA) * 0.5) / (Giocatore.INGRANDISCE if in_mira else 1.0)
			spostati.append(absf(qui.x / qui.z) / campo * root.get_visible_rect().size.y * 0.5)
			await _su(dito, da + Vector2(-80, 0))
			await _passi(15)
		var voluti := rad_to_deg(80.0 * Comandi.SENSIBILITA * Preferenze.mira())
		_conta("%s: dall'anca la visuale gira quanto ha sempre girato" % visuale, absf(girati[0] - voluti) < 0.05, "%.2f gradi, voluti %.2f" % [girati[0], voluti])
		_conta("%s: in mira lo stesso trascinamento sposta il mirino della stessa distanza sullo schermo" % visuale, absf(spostati[1] / spostati[0] - 1.0) < 0.03,
				"%.1f punti contro %.1f" % [spostati[1], spostati[0]])
		_conta("%s: (controprova: senza la proporzione sarebbero %.1f volte tanti)" % [visuale, Giocatore.INGRANDISCE], girati[0] / girati[1] > 1.3, "%.2f gradi contro %.2f" % [girati[0], girati[1]])
	Preferenze.scrivi("visuale", "dietro")


## **Toccare e ritoccare**: ogni tocco un dardo dall'anca, mai più in fretta della raffica.
func _tocca_e_ritocca() -> void:
	for ogni: int in [15, 6]:          # quattro tocchi al secondo, e dieci
		_dardi.clear()
		for i in 12:
			await _giu(FUOCO, _bottone())
			await _su(FUOCO, _bottone())
			await _passi(ogni - 2)
		await _passi(20)
		var attese := range(1, _dardi.size()).map(func(i: int) -> float: return _dardi[i][0] - _dardi[i - 1][0])
		var larghi := _dardi.all(func(d: Array) -> bool: return not d[4])
		if ogni == 15:
			_conta("quattro tocchi al secondo: dodici tocchi, dodici dardi dall'anca", _dardi.size() == 12 and larghi, "%d" % _dardi.size())
		else:
			_conta("dieci tocchi al secondo: i dardi restano cinque al secondo, e tutti dall'anca", attese.min() > 0.182 and _dardi.size() <= 8 and _dardi.size() >= 6 and larghi,
					"12 tocchi in 1,2 s, %d dardi, mai più vicini di %.3f s" % [_dardi.size(), attese.min()])


## **Due pollici insieme**: correre e sparare; e mirare con uno mentre l'altro tiene il fuoco, che quando il primo si alza prende la visuale da dov'è.
func _i_due_pollici() -> void:
	await _giu(LEVA, _leva())
	await _muovi(LEVA, _leva() + Vector2(0, -Comandi.RAGGIO_LEVA))
	await _passi(20)
	_dardi.clear()
	await _giu(FUOCO, _bottone())
	await _muovi(FUOCO, _bottone() + Vector2(-20, 0))
	await _muovi(LEVA, _leva() + Vector2(40, -Comandi.RAGGIO_LEVA))
	await _passi(56)
	_conta("con l'altro pollice sulla leva si spara a raffica e si corre", absi(_dardi.size() - 5) <= 1 and _comandi.movimento().y < -0.8, "%d dardi, leva %s" % [_dardi.size(), _comandi.movimento()])
	await _su(LEVA, _leva())
	var quanti := _dardi.size()
	await _passi(24)
	_conta("alzata la leva la raffica va avanti", _dardi.size() >= quanti + 2)
	await _su(FUOCO, _bottone())
	await _passi(20)
	var libero := root.get_visible_rect().size * Vector2(0.62, 0.35)
	await _giu(ALTRO, libero)
	await _giu(FUOCO, _bottone())
	await _passi(40)
	var giro := _tu.rotation.y
	await _muovi(FUOCO, _bottone() + Vector2(-60, 0))
	var suo := absf(angle_difference(giro, _tu.rotation.y))
	await _su(ALTRO, libero)
	giro = _tu.rotation.y
	await _muovi(FUOCO, _bottone() + Vector2(-61, 0))
	var salto := absf(angle_difference(giro, _tu.rotation.y))
	await _muovi(FUOCO, _bottone() + Vector2(-121, 0))
	var poi := absf(angle_difference(giro, _tu.rotation.y))
	_conta("se mira un altro dito, quello sul fuoco spara e basta; alzato quello, la visuale passa a lui, senza salto", suo < 0.001 and salto < 0.01 and poi > 0.1,
			"%.3f, %.3f, %.3f radianti" % [suo, salto, poi])
	await _su(FUOCO, _bottone())


## **Il telefono si riprende il tocco** (una notifica), o passa ad altro: si smette e basta.
func _la_notifica() -> void:
	for come: String in ["annullato", "un'altra app", "pausa"]:
		await _giu(FUOCO, _bottone())
		await _passi(45)
		_dardi.clear()
		match come:
			"annullato":
				var e: InputEventScreenTouch = _web.eventi(Dita.MotoreWeb.SU, [[FUOCO, _sulla_tela(_bottone())]])[0]
				e.canceled = true
				Input.parse_input_event(e)
			"un'altra app":
				root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			"pausa":
				_comandi.metti_in_pausa()
				for i in 5:
					await process_frame
				_comandi.riprendi()
		await _passi(40)
		_conta("%s: si smette di sparare, senza un colpo in più, e si torna larghi" % come, _dardi.size() <= 1 and _tu.in_mira() == 0.0 and not _comandi.fuoco_tenuto(), "%d dardi" % _dardi.size())
		await _su(FUOCO, _bottone())
		await _passi(5)
		_dardi.clear()
		await _giu(FUOCO, _bottone())
		await _su(FUOCO, _bottone())
		_conta("%s: (controprova: riappoggiato, il dito spara)" % come, _dardi.size() == 1, "%d" % _dardi.size())
		await _passi(20)


## **Chi viene preso col dito sul fuoco** non si ritrova a sparare al rientro, nemmeno se il dito è rimasto lì.
func _preso_col_dito_giu() -> void:
	await _giu(FUOCO, _bottone())
	await _passi(30)
	_arena.call("_ricompari", _tu, _arena.avversari()[0])
	await _passi(3)
	_conta("(la premessa: è fuori)", _comandi.si_vede_fuori())
	_dardi.clear()
	while _comandi.si_vede_fuori() or float(_arena.get("_fuori")) > 0.0:
		await _passi(1)
	await _passi(60)
	_conta("rientrato col dito ancora giù: nessun dardo, e non si è in mira", _dardi.is_empty() and _tu.in_mira() == 0.0, "%d dardi" % _dardi.size())
	var giro := _tu.rotation.y
	await _muovi(FUOCO, _bottone() + Vector2(-30, 0))
	await _muovi(FUOCO, _bottone() + Vector2(-60, 0))
	_conta("ma la visuale gira ancora con quel dito", absf(angle_difference(giro, _tu.rotation.y)) > 0.05)
	await _su(FUOCO, _bottone())
	await _giu(FUOCO, _bottone())
	await _passi(30)
	_conta("riappoggiato, spara", _dardi.size() >= 2, "%d dardi" % _dardi.size())
	await _su(FUOCO, _bottone())


## **Dall'anca il dardo scarta di poco**: a nove metri un corpo centrato lo prende quasi sempre, a venticinque una volta sì e una no. In mira sempre.
func _dall_anca() -> void:
	var bot: Avversario = _arena.avversari()[0]
	_tu.set_physics_process(false)
	bot.process_mode = Node.PROCESS_MODE_INHERIT
	bot.set_physics_process(false)
	bot.set_process(false)
	# Fermo davvero: chi è stato fermato in corsa si porta dietro la sua velocità, e il dardo va dove sarebbe (`Giocatore.PRESA`).
	bot.velocity = Vector3.ZERO
	var presi := {}
	for metri: float in [9.0, 25.0]:
		_tu.global_position = Vector3(0, 60, 0)
		_tu.punta(0.0, 0.0)
		await _passi(3)
		bot.global_position = _tu.global_position + Vector3(0, 0, -metri)
		var petto := bot.global_position + Vector3(0, 0.95, 0)
		for i in 4:          # girandosi la camera si sposta: ci si arriva in qualche giro
			var verso := petto - _camera_vista
			_tu.punta(rad_to_deg(atan2(-verso.x, -verso.z)), rad_to_deg(asin(verso.normalized().y)))
			await _passi(2)
		for apertura: float in [Giocatore.APERTURA_ANCA, 0.0]:
			var a_segno := 0
			for i in 300:
				_tu.call("_tira", 0.0, apertura)
				var d := Proiettile.del_volo(Proiettile._ultimo_volo)
				var urto := _tu.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(d.global_position, d.global_position + d.verso() * 60.0, Strati.TIRO, [_tu.get_rid()]))
				a_segno += int(not urto.is_empty() and urto["collider"] == bot)
				d.call("_riposa")
			presi["%d %s" % [metri, "anca" if apertura > 0.0 else "mira"]] = a_segno / 300.0
	_conta("dall'anca a nove metri lo si prende quasi sempre", presi["9 anca"] >= 0.95, str(presi))
	_conta("a venticinque una volta sì e una no", presi["25 anca"] > 0.3 and presi["25 anca"] < 0.65)
	_conta("in mira sempre, a nove e a venticinque", presi["9 mira"] == 1.0 and presi["25 mira"] == 1.0)
	bot.process_mode = Node.PROCESS_MODE_DISABLED
	bot.global_position = Vector3(0, -80, 0)
	_tu.set_physics_process(true)
	_dardi.clear()


## **Niente nasce e niente muore**: trenta secondi di raffica, girandosi, e i nodi in scena sono gli stessi.
func _i_dardi_si_riusano() -> void:
	await _giu(FUOCO, _bottone())
	await _passi(60)
	var prima := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var cose := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var in_volo := 0
	var piu := 0
	_dardi.clear()
	for i in 1800:
		_tu.gira(0.01, 0.0)
		await _passi(1)
		in_volo = maxi(in_volo, get_nodes_in_group(Proiettile.GRUPPO).size())
		piu = maxi(piu, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	_conta("trenta secondi di raffica: i nodi in scena non cambiano", _dardi.size() > 140 and piu == prima, "%d dardi, nodi da %d a %d, al massimo %d in volo su %d pronti" % [_dardi.size(), prima, piu, in_volo, Proiettile.PRONTI])
	_conta("e gli oggetti nemmeno", absi(int(Performance.get_monitor(Performance.OBJECT_COUNT)) - cose) < 60, "da %d a %d" % [cose, int(Performance.get_monitor(Performance.OBJECT_COUNT))])
	await _su(FUOCO, _bottone())


## **«Un colpo alla volta» è com'era**: niente quando il dito scende, un dardo quando si alza, mai in mira, la cadenza e la linea di prima.
func _un_colpo_alla_volta() -> void:
	Preferenze.scrivi("sparo", "uno")
	await _passi(5)
	_dardi.clear()
	var campo := _tu.camera().fov
	await _giu(FUOCO, _bottone())
	await _passi(120)
	_conta("un colpo alla volta: tenendo premuto non parte niente e non si entra in mira", _dardi.is_empty() and _tu.in_mira() == 0.0 and absf(_tu.camera().fov - campo) < 0.01)
	_conta("un colpo alla volta: la linea c'è, e si accende", _linea_si_vede() and (_tu.get("_linea") as LineaMira).accesa() == 1.0)
	await _su(FUOCO, _bottone())
	await _passi(4)
	_conta("un colpo alla volta: alzando il dito ne parte uno", _dardi.size() == 1, "%d" % _dardi.size())
	_dardi.clear()
	for i in 20:
		await _giu(FUOCO, _bottone())
		await _su(FUOCO, _bottone())
		await _passi(4)
	var attese := range(1, _dardi.size()).map(func(i: int) -> float: return _dardi[i][0] - _dardi[i - 1][0])
	_conta("un colpo alla volta: fra l'uno e l'altro passa il tempo di prima", attese.min() >= Giocatore.CADENZA - 0.02, "%.2f s" % attese.min())
	Preferenze.scrivi("sparo", "raffica")
	await _passi(5)


func _coi_mancini() -> void:
	Preferenze.scrivi("mano", "sinistra")
	await _passi(5)
	var schermo := root.get_visible_rect().size
	_conta("(la premessa: il fuoco sta a sinistra)", _bottone().x < schermo.x * 0.5)
	_dardi.clear()
	var giro := _tu.rotation.y
	await _giu(FUOCO, _bottone())
	await _passi(20)
	await _muovi(FUOCO, _bottone() + Vector2(60, 0))
	await _passi(38)
	_conta("coi comandi a sinistra: tenuto e trascinato spara a raffica, mira e gira", absi(_dardi.size() - 5) <= 1 and _tu.in_mira() == 1.0 and absf(angle_difference(giro, _tu.rotation.y)) > 0.1, "%d dardi" % _dardi.size())
	await _su(FUOCO, _bottone())
	Preferenze.scrivi("mano", "destra")
	await _passi(5)


## Sul PC: il tasto sinistro tenuto è la raffica, un clic un dardo; il destro non fa niente, come prima. E il mouse sul bottone d'oro.
func _col_mouse() -> void:
	var clic := func(tasto: int, giu: bool, dove: Vector2) -> void:
		var e := InputEventMouseButton.new()
		e.button_index = tasto
		e.position = _sulla_tela(dove)
		e.global_position = e.position
		e.pressed = giu
		Input.parse_input_event(e)
	_dardi.clear()
	clic.call(MOUSE_BUTTON_LEFT, true, _bottone())
	await _passi(62)
	clic.call(MOUSE_BUTTON_LEFT, false, _bottone())
	var tenuto := _dardi.size()
	await _passi(30)
	_conta("col mouse tenuto sul bottone d'oro si spara a raffica, e lasciandolo si smette", absi(tenuto - 5) <= 1 and _dardi.size() == tenuto and _tu.in_mira() == 0.0, "%d dardi" % tenuto)
	_dardi.clear()
	clic.call(MOUSE_BUTTON_LEFT, true, _bottone())
	await _passi(3)
	clic.call(MOUSE_BUTTON_LEFT, false, _bottone())
	await _passi(20)
	_conta("un clic, un dardo", _dardi.size() == 1, "%d" % _dardi.size())
	# Col mouse preso (senza schermo il motore non lo prende: si chiama chi gli risponde).
	_dardi.clear()
	_tu.set("_topo_giu", true)
	_tu.set("_topo_ha_cliccato", true)
	await _passi(60)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	_tu._unhandled_input(e)
	tenuto = _dardi.size()
	await _passi(30)
	_conta("col mouse preso il tasto tenuto è la raffica, e lasciato si smette", absi(tenuto - 5) <= 1 and _dardi.size() == tenuto, "%d dardi" % tenuto)


## **Gli avversari non sparano come te** (tappa 26, la vita): in GARA e nella PALLA un dardo alla volta coi tempi di sempre; le raffiche corte dello SCONTRO
## le prova `prova_vita`.
func _gli_altri_come_prima() -> void:
	var bot: Avversario = _arena.avversari()[0]
	bot.set("_vita", -1.0)
	var tirati := []
	for livello in 3:
		bot.imposta_livello(livello)
		bot.set("bonus", null)
		tirati.append(bot._fra_quanto())
	_conta("fuori dallo SCONTRO sparano ancora ogni 1,26, 0,55 e 0,42 secondi", absf(tirati[0] - 1.26) < 0.001 and absf(tirati[1] - 0.546) < 0.001 and absf(tirati[2] - 0.42) < 0.001, str(tirati))
	_conta("e lì chi è colpito ha ancora la sua pace", bot.IMMUNITA == 0.8)


## **Cinque al secondo non sono un trapano**: tre voci a turno, più piano del colpo solo, e mai due uguali di fila.
func _i_suoni() -> void:
	var voci: Array = Suoni.attivo.get("_raffica")
	var toni := []
	_dardi.clear()
	await _giu(FUOCO, _bottone())
	var ultima := int(Suoni.attivo.get("_prossima_raffica"))
	for i in 150:
		await _passi(1)
		var adesso := int(Suoni.attivo.get("_prossima_raffica"))
		if adesso != ultima:
			toni.append(Vector2(voci[ultima].pitch_scale, voci[ultima].volume_db))
			ultima = adesso
	await _su(FUOCO, _bottone())
	var uguali := range(1, toni.size()).filter(func(i: int) -> bool: return absf(toni[i].x - toni[i - 1].x) < Suoni.TONI_DIVERSI - 0.001).size()
	_conta("la raffica ha tre voci a turno, e il tono cambia sempre", voci.size() == 3 and toni.size() >= 10 and uguali == 0, "%d colpi, %d uguali a quello prima" % [toni.size(), uguali])
	_conta("ed è più piano del colpo solo", toni.all(func(t: Vector2) -> bool: return t.y < -6.0 and t.y > -10.0))


# ------------------------------------------------------------------ gli attrezzi

func _bottone() -> Vector2:
	return (_comandi.get("_tasto_fuoco") as Control).get_global_rect().get_center()


func _leva() -> Vector2:
	return root.get_visible_rect().size * Vector2(0.15, 0.72)


func _sulla_tela(punto: Vector2) -> Vector2:
	return punto * Vector2(root.size) / root.get_visible_rect().size


func _evento(tipo: int, dito: int, punto: Vector2) -> void:
	for e: InputEvent in _web.eventi(tipo, [[dito, _sulla_tela(punto)]]):
		Input.parse_input_event(e)
	await _passi(1)


func _giu(dito: int, punto: Vector2) -> void: await _evento(Dita.MotoreWeb.GIU, dito, punto)
func _su(dito: int, punto: Vector2) -> void: await _evento(Dita.MotoreWeb.SU, dito, punto)
func _muovi(dito: int, punto: Vector2) -> void: await _evento(Dita.MotoreWeb.MUOVE, dito, punto)


## Fotogrammi interi: la fisica e il disegno, uno e uno (`--fixed-fps 60`).
func _passi(quanti: int) -> void:
	for i in quanti:
		await physics_frame
		await process_frame


func _togli_gli_altri() -> void:
	for b in _arena.avversari():
		b.process_mode = Node.PROCESS_MODE_DISABLED
		b.global_position = Vector3(0, -80, 0)
	await _passi(5)


## Fermo al suo posto, le mani libere, e nessun dardo in giro.
func _in_posizione() -> void:
	_tu.global_position = _qui[0]
	_tu.ferma()
	_tu.punta(_qui[1], 0.0)
	_tu.set("_immunita", 0.0)
	_tu.set("_ricarica", 0.0)
	await _passi(25)
	_dardi.clear()


## Dove c'è un muro lontano, un po' in su: il punto sotto al mirino sia sempre su qualcosa.
func _guarda_dritto() -> void:
	_tu.punta(_qui[1], 3.0)


## Il punto che sta sotto al mirino: dove la linea di vista incontra il piano a dieci metri davanti a chi gioca.
func _sotto_al_mirino() -> Vector3:
	var c := _tu.camera()
	var avanti := -c.global_basis.z
	var piano := Plane(Basis(Vector3.UP, deg_to_rad(_qui[1])).z, _tu.global_position - Basis(Vector3.UP, deg_to_rad(_qui[1])).z * 10.0)
	var dove: Variant = piano.intersects_ray(_camera_vista, avanti)
	return dove if dove != null else Vector3.INF


func _linea_si_vede() -> bool:
	var linea: LineaMira = _tu.get("_linea")
	return float(linea.get("_velata")) > 0.0 and (linea.get("_segmenti") as Array).any(func(s: Node3D) -> bool: return s.visible)


func _tempi(da: float) -> String:
	return "%d dardi: %s" % [_dardi.size(), ", ".join(_dardi.map(func(d: Array) -> String: return "%.2f" % (d[0] - da)))]


func _conta(cosa: String, bene: bool, quanto := "") -> void:
	_prove += 1
	_errori += int(not bene)
	print("  %s  %s%s" % ["ok" if bene else "NO", cosa, "" if quanto == "" else "  →  " + quanto])
