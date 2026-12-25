extends "res://scripts/arena.gd"

## L'arena con un cronometro su ogni passo di `_ready` e di `entra_in_campo`: gli
## stessi metodi, nello stesso ordine di `Arena`. La usa `tools/misura_apertura.gd`.
## Se `Arena._ready` o `Arena.entra_in_campo` cambiano, questa va rimessa al passo.

var _t := 0


func _passo(nome: String) -> void:
	var adesso := Time.get_ticks_usec()
	if _t != 0:
		print("    %-26s %7.1f ms" % [nome, (adesso - _t) / 1000.0])
	_t = Time.get_ticks_usec()


func _ready() -> void:
	_passo("")
	_pianta = Apertura.apri(carica_pianta())
	_ambiente()
	await _costruisci()
	_passo("costruisci (muri, sponde)")
	_prepara_le_rinascite()
	_passo("rinascite")
	_tabellone = Vestizione.arreda_arena(self)
	_passo("arreda (campo, tabellone)")
	_pubblico()
	_passo("pubblico")
	await Aspetto.veste(self)
	_passo("aspetto")
	await _sfuma_da_vicino()
	_passo("sfuma")
	_bandiere = Bandiere.new()
	add_child(_bandiere)
	_bandiere.prepara(Bandiere.carica())
	_palle = Palle.new()
	add_child(_palle)
	_palle.prepara(Palle.carica())
	_palle.concorrenti = _corpi_in_campo
	_palle.presa.connect(_su_palla_presa)
	_palle.in_porta.connect(_su_palla_in_porta)
	_arco = ArcoLancio.new()
	add_child(_arco)
	_passo("bandiere e palle")
	_luce_per_vertice()
	_passo("luce per vertice")
	_rete_di_cammino()
	_luci()
	Giocattolo.illumina(self, _mondo.environment)
	_prepara_gli_anelli()
	add_child(Scintille.new())
	_potenziamenti = Potenziamenti.new()
	_potenziamenti.name = "potenziamenti"
	add_child(_potenziamenti)
	_potenziamenti.concorrenti = _corpi_in_campo
	_potenziamenti.prepara(sfere_della_pianta())
	_potenziamenti.preso.connect(_su_potenziamento_preso)
	_potenziamenti.finito.connect(_su_potenziamento_finito)
	_pillole = Pillole.new()
	_pillole.name = "pillole"
	add_child(_pillole)
	_pillole.concorrenti = _corpi_in_campo
	_pillole.presa.connect(_su_pillola_presa)
	_passo("rete, luci, scintille, palle")
	_giocatore = Giocatore.new()
	add_child(_giocatore)
	_giocatore.preso_da.connect(_su_colpo_valido.bind(_giocatore))
	_mettiti_alla_partenza(0)
	_passo("giocatore")
	entra_in_campo()
	_passo("entra in campo")
