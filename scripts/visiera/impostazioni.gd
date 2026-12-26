class_name VisieraImpostazioni
extends SchermataVisiera

## **Le impostazioni** (tappa 20, passo C2). Si aprono dalla Home e dalla pausa. Qui non si tiene niente: si legge e si
## scrive in `Preferenze`, che salva sul telefono e fa valere subito; chi gioca se le ritrova tornando in partita.

signal chiusa
## I banchi di prova, dietro i cinque tocchi sulla versione: la scena da aprire.
signal attrezzo(scena: String)

const X := 250.0
const DESTRA := 547.0
const X1 := 812.0
const LARGO := 265.0
const SEZIONI: Array[String] = ["Comandi", "Audio", "Grafica", "Lingua", "Informazioni"]
const S_TITOLETTO := {"peso": 740, "largo": 112, "lettere": -0.01, "parole": 0.03}
const S_SCRITTA := {"peso": 640, "largo": 100, "lettere": 0.0, "parole": 0.0}
const S_SCRITTA_FORTE := {"peso": 740, "largo": 100, "lettere": 0.0, "parole": 0.0}
const FONDO_SPENTO := Color(0, 0, 0, 0.22)

## Grandezza dei bottoni: la voce di `Preferenze`, la parola, il centro del disegno e il suo raggio.
const MISURE := [["piccoli", "Piccoli", 24.0, 17.0], ["normali", "Normali", 128.0, 21.0], ["grandi", "Grandi", 236.0, 25.0]]
const VOLUMI := [["musica", "Musica", "Quella del menù e quella della partita."],
		["effetti", "Effetti", "Dardi, colpi e pubblico."], ["voce", "Voce", "Quella che annuncia la partita."]]

const TOCCHI_PER_APRIRE := 5
const ATTREZZI := [["Arena libera", "res://scenes/arena.tscn", 547.0, 266.0], ["Poligono", "res://scenes/poligono.tscn", 684.0, 266.0],
		["Angolo", "res://scenes/angolo.tscn", 547.0, 322.0]]

static var _pubblicazione := ""

var _fila: FilaVisiera
var _foglio_fila: Control
var _parole: Array[BottoneVisiera] = []
var _indietro: BottoneVisiera
## Le cose da toccare di ogni sezione: si accendono con lei.
var _di: Array[Array] = [[], [], [], [], []]
var _mira: CursoreVisiera
var _volumi: Array[CursoreVisiera] = []
var _tocchi := 0
var _attrezzi: Array[BottoneVisiera] = []


func _init() -> void:
	super()
	# Dalla pausa il gioco è fermo, e lei no.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fila = FilaVisiera.new(SEZIONI, 0, X, X1, 112, 33, 18)
	_foglio_fila = foglio(func(p: Penna) -> void:
		_fila.disegna(p, func(i: int) -> Color: return _parole[i].tinta(Visiera.SPENTA)))
	for i in SEZIONI.size():
		_parole.append(posa(BottoneVisiera.area(SEZIONI[i]), X, 78, 0, 0))
		_parole[i].pressed.connect(func() -> void: apri_sezione(i))
	_indietro = posa(BottoneVisiera.area("Indietro"), 236, 21, 44, 44)
	_indietro.pressed.connect(func() -> void: chiusa.emit())
	_fai_i_comandi()
	_fai_l_audio()
	_fai_le_informazioni()
	apri_sezione(0)


## `mappa`: quella del riflesso, la stessa da cui si viene.
func prepara(mappa: String) -> void:
	della_mappa(mappa, 187.0)
	_mira.valore = Preferenze.cursore_dalla_mira(Preferenze.mira())
	for i in VOLUMI.size():
		_volumi[i].valore = float(Preferenze.leggi(VOLUMI[i][0]))
	_tocchi = 0
	_fila.scegli(0, true)
	apri_sezione(0)
	_leggi_la_pubblicazione()


func sezione() -> int:
	return _fila.scelta


func apri_sezione(quale: int) -> void:
	_fila.scegli(quale)
	for i in _di.size():
		for cosa: Control in _di[i]:
			cosa.visible = i == quale
	for b in _attrezzi:
		b.visible = quale == 4 and _tocchi >= TOCCHI_PER_APRIRE
	_disponi()
	ridisegna()


func _disponi() -> void:
	if _parole.size() == SEZIONI.size() and is_inside_tree() and size.y > 0.0:
		var aree := _fila.aree(Penna.new(_davanti, Visiera.unita(size)))
		for i in _parole.size():
			_parole[i].posto = aree[i]
	super()


# ------------------------------------------------------------------ le cose da toccare

func _scelta(sezione_: int, nome: String, x: float, y: float, w: float, h: float, fai: Callable) -> BottoneVisiera:
	var b := posa(BottoneVisiera.area(nome), x, y, w, h)
	b.pressed.connect(func() -> void:
		fai.call()
		_davanti.queue_redraw())
	_di[sezione_].append(b)
	return b


func _fai_i_comandi() -> void:
	_mira = posa_cursore(CursoreVisiera.nuovo("Mira", 0.5, SegniVisiera.mirino), X, 190, LARGO)
	_mira.tacca = Preferenze.MIRA_A_META
	_mira.cambia.connect(func(v: float) -> void: Preferenze.prova("mira", Preferenze.mira_dal_cursore(v)))
	_mira.lasciato.connect(func(v: float) -> void: Preferenze.scrivi("mira", Preferenze.mira_dal_cursore(v)))
	_di[0].append(_mira)
	_scelta(0, "Sinistra", DESTRA, 190, 128, 48, func() -> void: Preferenze.scrivi("mano", "sinistra"))
	_scelta(0, "Destra", DESTRA + 137, 190, 128, 48, func() -> void: Preferenze.scrivi("mano", "destra"))
	for m: Array in MISURE:
		_scelta(0, m[1], X + float(m[2]) - 44, 310, 88, 71, func() -> void: Preferenze.scrivi("bottoni", m[0]))
	_scelta(0, "Spenta", DESTRA, 313, 132, 54, func() -> void: _vibrazione(false))
	_scelta(0, "Accesa", DESTRA + 133, 313, 132, 54, func() -> void: _vibrazione(true))


func _vibrazione(accesa: bool) -> void:
	if Preferenze.si_puo_vibrare():
		Preferenze.scrivi("vibrazione", accesa)
		# Accendendola, si sente subito che cosa si è acceso.
		Preferenze.vibra(40)


func _fai_l_audio() -> void:
	var segni: Array[Callable] = [SegniVisiera.nota, SegniVisiera.colpo, SegniVisiera.voce]
	for i in VOLUMI.size():
		var voce: String = VOLUMI[i][0]
		var c := posa_cursore(CursoreVisiera.nuovo(VOLUMI[i][1], 1.0, segni[i]), DESTRA, 157 + 78 * i, LARGO)
		c.cambia.connect(func(v: float) -> void: Preferenze.prova(voce, v))
		c.lasciato.connect(func(v: float) -> void:
			Preferenze.scrivi(voce, v)
			Suoni.assaggio(voce))
		_volumi.append(c)
		_di[1].append(c)


func _fai_le_informazioni() -> void:
	_scelta(4, "Versione", X, 138, 240, 100, _tocco_sulla_versione)
	for a: Array in ATTREZZI:
		var b := posa(BottoneVisiera.contorno(a[0], 13.5), a[2], a[3], 128, 48)
		b.pressed.connect(func() -> void: attrezzo.emit(a[1]))
		_attrezzi.append(b)


## **Il gesto nascosto**: cinque tocchi sulla versione aprono i banchi di prova. Prima dello store si toglie. Dalla
## pausa no: aprirne uno butterebbe via la partita.
func _tocco_sulla_versione() -> void:
	_tocchi += 1
	if attrezzo.get_connections().is_empty():
		_tocchi = 0
	apri_sezione(4)


func attrezzi_aperti() -> bool:
	return _attrezzi.any(func(b: Control) -> bool: return b.is_visible_in_tree())


# ------------------------------------------------------------------ il disegno

func _righe(p: Penna) -> void:
	_fila.righe(p, dal_casco(170))


func _disegna(p: Penna) -> void:
	SegniVisiera.indietro(p, 236, 21, _indietro.tinta())
	p.scritta("IMPOSTAZIONI", 278, 53, 27, Visiera.S_TITOLO)
	match _fila.scelta:
		0: _disegna_i_comandi(p)
		1: _disegna_l_audio(p)
		4: _disegna_le_informazioni(p)
		_: p.scritta("In arrivo", X, 158, 17, S_TITOLETTO, Visiera.ORO)


func _voce(p: Penna, x: float, base: float, titolo: String, riga: String) -> void:
	p.scritta(titolo, x, base, 17, S_TITOLETTO)
	p.scritta(riga, x, base + 17.5, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)


func _disegna_i_comandi(p: Penna) -> void:
	_voce(p, X, 158.5, "Velocità della mira", "Quanto gira la visuale col pollice.")
	_voce(p, DESTRA, 158.5, "Mano che spara", "I bottoni passano da quella parte.")
	_telefono(p, DESTRA, "Sinistra", true, Preferenze.mancino())
	_telefono(p, DESTRA + 137, "Destra", false, not Preferenze.mancino())
	_voce(p, X, 280.5, "Grandezza dei bottoni", "Scegli quella comoda per i tuoi pollici.")
	for m: Array in MISURE:
		var sua: bool = String(Preferenze.leggi("bottoni")) == m[0]
		var x := X + float(m[2])
		p.tondo(x, 337, float(m[3]), Visiera.ORO if sua else FONDO_SPENTO)
		p.anello(x, 337, float(m[3]), Visiera.ORO if sua else Visiera.CONTORNO, 2.0)
		SegniVisiera.dardo(p, x, 337, float(m[3]), Visiera.SULL_ORO if sua else Visiera.BIANCO)
		p.scritta(m[1], x, 380, 14, S_SCRITTA, Visiera.ORO if sua else Visiera.BIANCO, Penna.CENTRO)
	var si_puo := Preferenze.si_puo_vibrare()
	_voce(p, DESTRA, 280.5, "Vibrazione", "Un tocco quando colpisci o ti colpiscono." if si_puo
			else "Il browser di questo telefono non la fa.")
	p.alfa = 1.0 if si_puo else 0.4
	_doppio(p, DESTRA, 313, LARGO, 54, "Spenta", "Accesa", 1 if si_puo and bool(Preferenze.leggi("vibrazione")) else 0)
	p.alfa = 1.0


## Un telefono coi comandi al loro posto: il bottone del fuoco pieno, la leva dall'altra parte.
func _telefono(p: Penna, x: float, nome: String, mancino: bool, suo: bool) -> void:
	var forma := p.scatola(x + 1.5, 191.5, 125, 45, 11)
	p.pieno(forma, Visiera.ORO if suo else FONDO_SPENTO)
	p.bordo(forma, Visiera.ORO if suo else Visiera.CONTORNO, 2.0)
	var linea := Visiera.SULL_ORO if suo else Visiera.CONTORNO
	var leva := x + (108.0 if mancino else 20.0)
	p.anello(leva, 214, 8.5, linea, 2.0)
	p.tondo(leva, 214, 3, linea)
	p.tondo(x + (22.0 if mancino else 106.0), 214, 10.5, Visiera.SULL_ORO if suo else Visiera.BIANCO)
	p.scritta(nome, x + (65.0 if mancino else 63.0), 219, 14, S_SCRITTA_FORTE if suo else S_SCRITTA,
			Visiera.SULL_ORO if suo else Visiera.BIANCO, Penna.CENTRO)


## Due scelte in una visiera sola: metà piena, metà vuota.
func _doppio(p: Penna, x: float, y: float, w: float, h: float, prima: String, seconda: String, quale: int, corpo := 14.0) -> void:
	var tutto := p.riquadro(x, y, w, h)
	var forma := Visiera.sagoma(tutto)
	p.pieno(forma, FONDO_SPENTO)
	p.bordo(forma, Visiera.CONTORNO, 2.0)
	var meta := tutto.size.x * 0.5
	var taglio := Rect2(tutto.position + Vector2(meta if quale == 1 else -20.0, -20.0), Vector2(meta + 20.0, tutto.size.y + 40.0))
	var ritaglio := PackedVector2Array([taglio.position, Vector2(taglio.end.x, taglio.position.y), taglio.end, Vector2(taglio.position.x, taglio.end.y)])
	for pezzo in Geometry2D.intersect_polygons(forma, ritaglio):
		p.pieno(pezzo, Visiera.ORO)
	for i in 2:
		p.scritta(prima if i == 0 else seconda, x + w * (0.27 if i == 0 else 0.74), y + h * 0.5 + corpo * 0.36, corpo,
				S_SCRITTA_FORTE if i == quale else S_SCRITTA, Visiera.SULL_ORO if i == quale else Visiera.BIANCO, Penna.CENTRO)


func _disegna_l_audio(p: Penna) -> void:
	for i in VOLUMI.size():
		_voce(p, X, 177 + 78 * i, VOLUMI[i][1], VOLUMI[i][2])


func _disegna_le_informazioni(p: Penna) -> void:
	_voce(p, X, 158.5, "Versione", "Quella che stai giocando.")
	var larga := p.scritta(String(ProjectSettings.get_setting("application/config/version")), X - 1, 226, 43, Visiera.S_TITOLO)
	# Quale pubblicazione sta servendo la pagina: serve a noi, quando un difetto «non si è chiuso».
	p.scritta(_pubblicazione, X + larga + 10, 226, 13.5, Visiera.S_DESCRIZIONE, Visiera.SPENTA)


func _a_ogni_fotogramma(delta: float) -> void:
	if _fila.avanza(delta):
		_foglio_fila.queue_redraw()
		_dietro.queue_redraw()


## La pubblicazione la conosce solo la pagina: `versione.txt` lo scrive la lavorazione accanto al gioco.
func _leggi_la_pubblicazione() -> void:
	if _pubblicazione != "" or not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		window.__pw_v = window.__pw_v || '';
		fetch('versione.txt', {cache: 'no-cache'})
			.then(function (r) { return r.text(); })
			.then(function (t) { window.__pw_v = t.trim().slice(0, 7); })
			.catch(function () {});
	""")
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		var letta: Variant = JavaScriptBridge.eval("String(window.__pw_v || '')", true)
		if letta is String:
			_pubblicazione = String(letta)
			if is_inside_tree():
				_davanti.queue_redraw())
