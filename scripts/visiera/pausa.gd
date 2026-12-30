class_name VisieraPausa
extends SchermataVisiera

## **La pausa**, con la conferma prima di uscire: un tocco per sbaglio non deve buttare via una partita. Quello che
## succede ai tocchi lo decide chi la apre (`Comandi`): qui ci sono solo i tre segnali.

signal ripresa
signal uscita
signal impostazioni
## Si è cambiato da dove si guarda (tappa 25).
signal visuale

var _tempo := ""
var _conto := ""
var _uscire := false
var _primi: Array[BottoneVisiera] = []
var _secondi: Array[BottoneVisiera] = []
## Solo nel castello (tappa 23): quanti dettagli si vedono, e si cambia senza uscire dalla partita.
var _dettagli: BottoneVisiera


func _init() -> void:
	super()
	scuro = 0.80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_primi = [posa(BottoneVisiera.contorno("Impostazioni"), 440, 234, 212, 50),
			posa(BottoneVisiera.contorno("Esci"), 668, 234, 144, 50),
			posa(BottoneVisiera.oro("RIPRENDI", 37), 440, 299, 372, 82),
			posa(BottoneVisiera.contorno("Visuale"), 440, 174, 372, 50)]
	_secondi = [posa(BottoneVisiera.contorno("Esci dalla partita"), 440, 200, 232, 56),
			posa(BottoneVisiera.oro("RESTA", 41), 440, 299, 372, 82)]
	_dettagli = posa(BottoneVisiera.contorno("Dettagli"), 660, 58, 152, 52)
	_dettagli.pressed.connect(func() -> void:
		AltoLivello.prossimo()
		_scrivi_i_dettagli())
	_primi[0].pressed.connect(func() -> void: impostazioni.emit())
	_primi[1].pressed.connect(func() -> void: _chiedi(true))
	_primi[2].pressed.connect(func() -> void: ripresa.emit())
	_primi[3].pressed.connect(func() -> void:
		Preferenze.scrivi("visuale", "dietro" if Preferenze.in_prima_persona() else "occhi")
		_scrivi_la_visuale()
		visuale.emit())
	_secondi[0].pressed.connect(func() -> void: uscita.emit())
	_secondi[1].pressed.connect(func() -> void: _chiedi(false))


## `tempo`: quanto manca, «2:49»; `conto`: come va, «Sei 3° con 100 punti.».
func ferma(mappa: String, tempo: String, conto: String) -> void:
	_tempo = tempo
	_conto = conto
	AltoLivello.completa()
	col_casco(mappa)
	_chiedi(false)
	apri()


func chiede_conferma() -> bool:
	return visible and _uscire


func _chiedi(uscire: bool) -> void:
	_uscire = uscire
	eta = 0.0
	_sordi(true)
	for b in _primi:
		b.visible = not uscire
	for b in _secondi:
		b.visible = uscire
	_dettagli.visible = not uscire and AltoLivello.acceso() >= 0
	_scrivi_i_dettagli()
	_scrivi_la_visuale()
	ridisegna()


func _scrivi_la_visuale() -> void:
	_primi[3].scritta = "Visuale: %s" % ("in prima persona" if Preferenze.in_prima_persona() else "da dietro")
	_primi[3].queue_redraw()


func _scrivi_i_dettagli() -> void:
	if AltoLivello.acceso() >= 0:
		_dettagli.scritta = "Dettagli: %s" % AltoLivello.DETTAGLI[AltoLivello.acceso()]
		_dettagli.queue_redraw()


func _righe(p: Penna) -> void:
	p.righe(dal_casco(360), 440.0 + p.larga(_titolo(), 52, Visiera.S_TITOLO), 107)


func _titolo() -> String:
	return "USCIRE?" if _uscire else "PAUSA"


func _disegna(p: Penna) -> void:
	p.scritta(_titolo(), 440, 98, 52, Visiera.S_TITOLO)
	p.scritta("Se esci, questa partita non conta." if _uscire else "La partita ti aspetta: mancano %s." % _tempo,
			440, 138, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)
	p.scritta("Mancano %s: puoi ancora vincerla." % _tempo if _uscire else _conto,
			440, 158, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
