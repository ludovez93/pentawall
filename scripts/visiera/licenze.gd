class_name VisieraLicenze
extends SchermataVisiera

## **Le licenze**: chi ha fatto i suoni, i caratteri e i modelli, il motore del gioco, e i testi che le licenze chiedono di
## portarsi dietro. Si legge da `assets/LICENZE.md`, che resta il posto dove si scrivono; qui si mette in fila e si scorre
## col dito. Quello che è nostro non ha una licenza da mostrare, e non c'è.

signal chiusa

const X := 250.0
const X1 := 812.0
const CIMA := 78.0
const ELENCO := "res://assets/LICENZE.md"
const CARATTERE := "res://assets/visiera/OFL-VisieraSans.txt"
const TITOLETTO := 15.0
const RIGA := 13.5
const PASSO := 17.5
## Quanto rallenta da solo, al secondo, dopo che il dito lo lascia.
const FRENO := 4.0

var _indietro: BottoneVisiera
var _finestra: Control
var _foglio: Control
var _barra: Control
## I blocchi da scrivere: `[titolo, [righe]]`. Ognuno è un pezzo a parte: quelli fuori dalla finestra non si disegnano.
var _blocchi: Array[Array] = []
var _pezzi: Array[Control] = []
var _alto := 0.0
var _dove := 0.0
var _spinta := 0.0
var _dito := false
var _per := Vector2.ZERO


func _init() -> void:
	super()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_indietro = posa(BottoneVisiera.area("Indietro"), 236, 21, 44, 44)
	_indietro.pressed.connect(func() -> void: chiusa.emit())
	_finestra = Control.new()
	_finestra.clip_contents = true
	_finestra.gui_input.connect(_scorri_col_dito)
	_davanti.add_child(_finestra)
	_foglio = Control.new()
	_foglio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finestra.add_child(_foglio)
	_barra = foglio(_disegna_la_barra)


func prepara(mappa: String) -> void:
	della_mappa(mappa, 187.0)
	_dove = 0.0
	_spinta = 0.0
	if _blocchi.is_empty():
		_blocchi = _leggi()
		for i in _blocchi.size():
			var pezzo := Control.new()
			pezzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pezzo.draw.connect(_disegna_il_blocco.bind(i, pezzo))
			_foglio.add_child(pezzo)
			_pezzi.append(pezzo)
	_per = Vector2.ZERO
	_disponi()
	ridisegna()


## Quello che c'è scritto, tutto di seguito: lo legge il collaudo.
func testo() -> String:
	var tutto := PackedStringArray()
	for b in _blocchi:
		tutto.append(b[0])
		tutto.append_array(PackedStringArray(b[1]))
	return "\n".join(tutto)


# ------------------------------------------------------------------ che cosa c'è scritto

static func _leggi() -> Array[Array]:
	var fuori: Array[Array] = []
	for riga in FileAccess.get_file_as_string(ELENCO).split("\n"):
		if not riga.begins_with("| `"):
			continue
		var caselle := riga.trim_prefix("|").trim_suffix("|").split("|")
		var cosa := _pulita(caselle[1])
		var autore := _pulita(caselle[2])
		if caselle.size() < 5 or autore.begins_with("nostr"):
			continue
		var righe: Array[String] = ["Autore: %s." % autore.trim_suffix("."), "Licenza: %s." % _pulita(caselle[3])]
		righe.append(_pulita(caselle[4]))
		fuori.append([cosa.substr(0, 1).to_upper() + cosa.substr(1), righe])
	fuori.append(["Il motore del gioco: Godot Engine", _a_capo(Engine.get_license_text())])
	var dentro: Array[String] = []
	for pezzo in Engine.get_copyright_info():
		for parte: Dictionary in pezzo["parts"]:
			dentro.append("%s: %s. %s" % [pezzo["name"], ", ".join(PackedStringArray(parte["copyright"])), parte["license"]])
	fuori.append(["Che cosa c’è dentro a Godot Engine", dentro])
	fuori.append(["Il carattere: la licenza per intero", _a_capo(FileAccess.get_file_as_string(CARATTERE))])
	return fuori


## Senza i segni con cui è scritto il file, e senza le date e i nostri percorsi, che servono solo a noi.
static func _pulita(testo_: String) -> String:
	var date := RegEx.create_from_string(" ?(· |, )?\\(?(dal )?\\d{2}/\\d{2}/\\d{4}\\)?")
	var percorsi := RegEx.create_from_string(" ?\\(`tappa[^`]*`\\)")
	return date.sub(percorsi.sub(testo_, "", true).replace("**", "").replace("`", ""), "", true).replace(" · ", ", ").strip_edges()


## I capoversi di un testo: le righe spezzate a mano si riattaccano.
static func _a_capo(testo_: String) -> Array[String]:
	var fuori: Array[String] = []
	for capoverso in testo_.replace("\r", "").split("\n\n", false):
		fuori.append(capoverso.replace("\n", " ").strip_edges())
	return fuori


# ------------------------------------------------------------------ dove sta e come si muove

func _disponi() -> void:
	super()
	if _finestra == null or not _si_dispone():
		return
	_finestra.position = Vector2(X + scarto(), CIMA) * _u
	_finestra.size = Vector2(X1 - X, Visiera.ALTO - CIMA) * _u
	if not _pezzi.is_empty() and not _per.is_equal_approx(size):
		_per = size
		_misura()
	_metti()


## Quanto è alto ogni blocco, in punti.
func _misura() -> void:
	var p := Penna.new(_foglio, _u)
	var y := 0.0
	for i in _blocchi.size():
		var righe := p.spezza(_blocchi[i][0], X1 - X, TITOLETTO, Visiera.S_TITOLETTO).size() + 0.2
		for r: String in _blocchi[i][1]:
			righe += p.spezza(r, X1 - X, RIGA, Visiera.S_DESCRIZIONE).size()
		_pezzi[i].position = Vector2(0, y) * _u
		_pezzi[i].size = Vector2(X1 - X, righe * PASSO + 4.0) * _u
		_pezzi[i].queue_redraw()
		y += righe * PASSO + 18.0
	_alto = y + 12.0


func _metti() -> void:
	_dove = clampf(_dove, 0.0, maxf(_alto - (Visiera.ALTO - CIMA), 0.0))
	_foglio.position.y = -_dove * _u
	if _barra != null:
		_barra.queue_redraw()


func _scorri_col_dito(evento: InputEvent) -> void:
	# Il dito arriva anche come mouse: si guarda solo quello.
	if evento is InputEventMouseButton:
		match (evento as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				_dito = evento.pressed
				if _dito:
					_spinta = 0.0
			MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP:
				if evento.pressed:
					_dove += 48.0 if evento.button_index == MOUSE_BUTTON_WHEEL_DOWN else -48.0
					_metti()
	elif evento is InputEventMouseMotion and _dito:
		var passo := -(evento as InputEventMouseMotion).relative.y / _u
		_dove += passo
		_spinta = lerpf(_spinta, passo / maxf(get_process_delta_time(), 0.004), 0.4)
		_metti()


func _a_ogni_fotogramma(delta: float) -> void:
	if _dito or absf(_spinta) < 4.0:
		return
	_dove += _spinta * delta
	_spinta *= exp(-FRENO * delta)
	_metti()


# ------------------------------------------------------------------ il disegno

func _righe(p: Penna) -> void:
	p.righe(dal_casco(170), X1, 68, Visiera.RIGA_SPENTA)


func _disegna(p: Penna) -> void:
	SegniVisiera.testata(p, "LICENZE", X, 27, _indietro.tinta())


func _disegna_il_blocco(i: int, pezzo: Control) -> void:
	var p := Penna.new(pezzo, _u)
	var y := 14.0
	y += PASSO * p.a_capo(_blocchi[i][0], 0, y, X1 - X, TITOLETTO, Visiera.S_TITOLETTO, Visiera.BIANCO, PASSO) + PASSO * 0.2
	for r: String in _blocchi[i][1]:
		y += PASSO * p.a_capo(r, 0, y, X1 - X, RIGA, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE, PASSO)
	p.posa()


## A che punto si è: la doppia riga, in piedi, accanto al bordo.
func _disegna_la_barra(p: Penna) -> void:
	var finestra := Visiera.ALTO - CIMA
	if _alto <= finestra:
		return
	var lunga := finestra - 24.0
	var pezzo := maxf(lunga * finestra / _alto, 26.0)
	var y := CIMA + 4.0 + (lunga - pezzo) * _dove / (_alto - finestra)
	for i in 2:
		p.rettangolo(X1 + 12.0 + i * 4.0, CIMA + 4.0, 2, lunga, Visiera.RIGA_SPENTA)
		p.rettangolo(X1 + 12.0 + i * 4.0, y, 2, pezzo, Visiera.ORO)
