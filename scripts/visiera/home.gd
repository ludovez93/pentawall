class_name VisieraHome
extends SchermataVisiera

## **La Home** (tappa 20, passo C2): la modalità, la mappa, GIOCA, i quattro menù e le impostazioni; nella visiera, il
## posto dove si va a giocare. Qui si disegna e si toccano le cose; che cosa succede lo decide `Ingresso`.

signal gioca
signal mappa
signal impostazioni
signal modo_scelto(quale: int)
## Uno dei quattro menù, per nome.
signal menu(quale: String)

const X := 440.0
const X1 := 812.0
const MENU: Array[String] = ["Sfide", "Personaggi", "Classifica", "Novità"]

var _fila: FilaVisiera
var _foglio_fila: Control
var _parole: Array[BottoneVisiera] = []
var _menu: Array[BottoneVisiera] = []
var _x_menu: Array[float] = []
var _bottone_mappa: BottoneVisiera
var _visiera: BottoneVisiera
var _bottone_regola: BottoneVisiera
var _mappa := ""
## Due parole accanto al nome della mappa: quanto c'è da scaricare, o a che punto è (`Pacchetto.parola`).
var _nota := ""
## Fin dove può arrivare, a destra: poi c'è «Cambia».
const FIN_QUI := 730.0


func _init() -> void:
	super()
	# Con tre parole erano 43 e 21: la quarta, «A squadre», a quella misura finiva sopra alle altre (30/12/2026).
	_fila = FilaVisiera.new(Modalita.parole(), Modalita.scelta(), X, X1, 130, 34, 17)
	_foglio_fila = foglio(func(p: Penna) -> void:
		_fila.disegna(p, func(i: int) -> Color: return _parole[i].tinta(Visiera.SPENTA)))
	for i in Modalita.NOMI.size():
		_parole.append(posa(BottoneVisiera.area(Modalita.parole()[i]), X, 96, 0, 0))
		_parole[i].pressed.connect(func() -> void: modo_scelto.emit(i))
	_bottone_regola = posa(BottoneVisiera.area("Impostazioni"), 779, 20, 44, 44)
	_bottone_regola.pressed.connect(func() -> void: impostazioni.emit())
	_bottone_mappa = posa(BottoneVisiera.area("Mappa"), X, 177, X1 - X, 46)
	_bottone_mappa.pressed.connect(func() -> void: mappa.emit())
	_visiera = BottoneVisiera.area("Visiera")
	_visiera.sul_casco = true
	var r := CascoVisiera.RIFLESSO
	posa(_visiera, r.position.x, r.position.y, r.size.x, r.size.y).pressed.connect(func() -> void: mappa.emit())
	for i in MENU.size():
		_menu.append(posa(BottoneVisiera.area(MENU[i]), X, 231, 0, 0))
		_menu[i].pressed.connect(func() -> void: menu.emit(MENU[i]))
	posa(BottoneVisiera.oro("GIOCA"), X, 299, X1 - X, 82).pressed.connect(func() -> void: gioca.emit())


## La mappa e la modalità di adesso. Se la Home è già aperta si vede cambiare.
func mostra(quale: String) -> void:
	_fila.scegli(Modalita.scelta(), not visible)
	if casco == null or not visible:
		della_mappa(quale)
	else:
		cambia_mappa(quale)
	_mappa = quale
	_nota = Pacchetto.parola(quale)
	# Dove la mappa è una sola (GARA e PALLA) non c'è niente da cambiare: apriva un elenco con tre mappe spente su quattro.
	for b: BottoneVisiera in [_bottone_mappa, _visiera]:
		b.visible = Mappe.da_scegliere(Modalita.scelta())
	_disponi()
	ridisegna()


func nota(testo: String) -> void:
	if testo != _nota:
		_nota = testo
		ridisegna()


func mappa_mostrata() -> String:
	return _mappa


## Le aree delle modalità e dei menù seguono le parole, che cambiano posto con la scelta.
func _disponi() -> void:
	if _menu.size() == MENU.size() and _si_dispone():
		var p := Penna.new(_davanti, Visiera.unita(size))
		var aree := _fila.aree(p)
		for i in _parole.size():
			_parole[i].posto = aree[i]
		var larghe: Array[float] = []
		var tutte := 0.0
		for n in MENU:
			larghe.append(p.larga(n, 13.5, Visiera.S_PICCOLA))
			tutte += larghe[-1]
		_x_menu.clear()
		var x := X
		for i in MENU.size():
			_x_menu.append(x)
			_menu[i].posto = Rect2(x + larghe[i] * 0.5 - 42.5, 231, 85, 50)
			x += larghe[i] + (X1 - X - tutte) / 3.0
	super()


func _righe(p: Penna) -> void:
	_fila.righe(p, dal_casco(360))
	# Dal riflesso al nome della mappa: il posto è quello lì dentro.
	p.righe(dal_casco(360), 428, 188.5, Color("d8d6d0"), 1.5)


func _disegna(p: Penna) -> void:
	SegniVisiera.marchio(p, X, 52, 30)
	SegniVisiera.regola(p, 779, 20, _bottone_regola.tinta())
	var livello := Preferenze.livello(Preferenze.profilo("esperienza"))
	p.scritta("Livello %d" % int(livello["livello"]), 764, 41, 13.5, Visiera.S_PICCOLA, Visiera.BIANCO, Penna.DESTRA)
	p.riempita(696, 46.5, 68, 7, float(livello["quota"]))
	p.scritta(Modalita.RIGHE[Modalita.scelta()], X, 168, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	if _mappa != "":
		var dati := Mappe.dati(_mappa)
		p.scritta(String(dati["nome"]), X, 199, 20, Visiera.S_NOME)
		# Accanto a un nome lungo la nota finirebbe sotto «Cambia»: allora prende il posto della riga.
		var qui := X + p.larga(String(dati["nome"]), 20, Visiera.S_NOME) + 12.0
		var sotto := _nota != "" and qui + p.larga(_nota, 13.5, Visiera.S_DESCRIZIONE) > FIN_QUI
		if _nota != "" and not sotto:
			p.scritta(_nota, qui, 199, 13.5, Visiera.S_DESCRIZIONE, Visiera.TESTO)
		p.scritta(_nota if sotto else Mappe.riga(_mappa, Modalita.scelta()), X, 216, 13.5, Visiera.S_DESCRIZIONE, Visiera.TESTO if sotto else Visiera.SPENTA)
	var tinta := _bottone_mappa.tinta()
	if _bottone_mappa.visible:
		p.scritta("Cambia", 794, 204.5, 13.5, Visiera.S_PICCOLA, tinta, Penna.DESTRA)
		SegniVisiera.avanti(p, 798, 205, tinta)
	for i in _x_menu.size():
		tinta = _menu[i].tinta()
		SegniVisiera.menu(p, MENU[i], _x_menu[i], 235, tinta)
		p.scritta(MENU[i], _x_menu[i], 274, 13.5, Visiera.S_PICCOLA, tinta)
		if MENU[i] == "Novità" and VisieraNovita.da_leggere():
			p.tondo(_x_menu[i] + 26.0, 239, 5.5, Visiera.GOMMA)
			p.tondo(_x_menu[i] + 26.0, 239, 4.0, Visiera.ORO)


func _a_ogni_fotogramma(delta: float) -> void:
	if _fila.avanza(delta):
		_foglio_fila.queue_redraw()
		_dietro.queue_redraw()
