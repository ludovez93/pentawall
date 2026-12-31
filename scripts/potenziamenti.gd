class_name Potenziamenti
extends Node3D

## **Le palle colorate** (tappa 8, blocco H).
##
## È l'unica cosa che Ludovico ricordava del gioco del 1999 prima ancora del nome:
## *«il personaggio si potenziava raccogliendo palle colorate»* (24/08/2026). Nel
## gioco non c'erano. Qui ci sono i due potenziamenti dell'originale
## (`RICERCA-ORIGINALE.md` § 7), sfere luminose che fluttuano e girano su un anello a
## terra, e si prendono passandoci sopra:
## - **PUNTI DOPPI** (nel 1999 *Double Damage*: da noi il danno sono i punti) — oro;
## - **TURBO** (nel 1999 *Mega Speed*) — magenta.
## Valgono per tutti: anche gli avversari ci vanno, se ci passano vicino.
##
## *Numeri nostri* (le partite del 1999 duravano dieci minuti, le nostre tre):
## punti doppi per 15 secondi (là 30), turbo per 5 secondi a velocità ×1,6 (là ×2),
## e la sfera ricompare dopo 40 secondi.
##
## **Da due a sei** (tappa 11, blocco B, `DECISIONI.md` § 20): i quattro nuovi li ha
## scelti Ludovico il 05/10/2026, e nessuno riguarda le sponde. Numeri miei, da tarare:
## - **FANTASMA**, 8 s: gli avversari non ti scelgono, chi ti puntava ti perde, il
##   corpo diventa un velo. Un colpo che ti prende per caso conta;
## - **RADAR**, 10 s: vedi le sagome di tutti attraverso i muri; a un avversario dice
##   sempre dov'è il suo bersaglio;
## - **FULMINE**, 4 s: tutti gli altri a metà velocità; col TURBO si moltiplicano;
## - **RUBAPUNTI** (fino al 26/12/2026 LADRO), 10 s: ogni tuo colpo toglie a chi lo incassa i punti che dà a te, mai
##   sotto zero (lo conta l'arena, `_su_colpo_valido`).
## Il FANTASMA batte il RADAR: velato, non lo mostrano le sagome e non lo sceglie
## nemmeno un avversario col radar (scelta mia del 05/10/2026).

signal preso(chi: Node3D, tipo: String)
signal finito(chi: Node3D, tipo: String)

## Una sfera per tipo, ognuna col suo colore: mai il ciano delle sponde, l'arancio del
## dardo o il lime del contorno. L'ordine è quello delle pillole sotto il cronometro.
const TIPI := {
	"doppio": {"nome": "PUNTI DOPPI", "colore": Color(1.0, 0.80, 0.26), "durata": 15.0},
	"turbo": {"nome": "TURBO", "colore": Color(1.0, 0.30, 0.78), "durata": 5.0},
	"fantasma": {"nome": "FANTASMA", "colore": Color(0.86, 0.90, 1.0), "durata": 8.0},
	"radar": {"nome": "RADAR", "colore": Color(0.18, 0.86, 0.46), "durata": 10.0},
	"fulmine": {"nome": "FULMINE", "colore": Color(0.42, 0.46, 1.0), "durata": 4.0},
	"ladro": {"nome": "RUBAPUNTI", "colore": Color(1.0, 0.26, 0.22), "durata": 10.0},
}
const SPINTA_TURBO := 1.6
const FRENO_FULMINE := 0.5
const RICOMPARSA := 40.0
const RAGGIO_PRESA := 1.25
## Fin dove si legge il nome sopra una sfera.
const SI_LEGGE := 8.0
const ALTEZZA := 1.15

## Dove sono le sfere disponibili in questo momento: gli avversari le guardano per
## decidere se vale la pena andarle a prendere.
static var disponibili: Array[Vector3] = []

## Chi deve poter raccogliere: lo dà l'arena, perché i concorrenti li conosce lei.
var concorrenti: Callable = func() -> Array: return []

## Se due corpi stanno dalla stessa parte: il FULMINE di uno non frena i suoi (A SQUADRE, `Squadre`). Lo dà l'arena.
var insieme: Callable = func(_uno: Object, _altro: Object) -> bool: return false

## `{"tipo", "dove", "nodo", "attesa"}` per sfera; `attesa` > 0 vuol dire «non c'è».
var _sfere: Array[Dictionary] = []
## Gli effetti in corso: `{id del corpo: {"doppio": secondi, "turbo": secondi}}`.
var _effetti := {}
## Chi ha avuto la velocità cambiata da noi: a fine partita torna a uno, anche chi è
## stato solo rallentato dal FULMINE di un altro e non ha mai preso niente.
var _spinte := {}
## Chi porta ai piedi l'anello del FULMINE di un altro (`segna_il_rallentato`).
var _rallentati := {}
var _tempo := 0.0
var _ricomparsa := RICOMPARSA
## I tipi che in questa partita non ci sono: in GARA PUNTI DOPPI e LADRO, che parlano di
## punti, e lì non ce ne sono (tappa 11, blocco D1). La loro sfera resta spenta.
var _esclusi: Array = []


## Mette le sfere nei posti dati: `[{"tipo", "dove"}]`.
func prepara(posti: Array) -> void:
	for posto in posti:
		var nodo := _sfera(String(posto["tipo"]))
		add_child(nodo)
		nodo.global_position = posto["dove"]
		_sfere.append({"tipo": String(posto["tipo"]), "dove": posto["dove"], "nodo": nodo,
				"attesa": 0.0})
	_aggiorna_disponibili()


## Tutte di nuovo al loro posto, e nessuno potenziato: si riparte da zero.
func riparti() -> void:
	for sfera in _sfere:
		var esclusa := _esclusi.has(sfera["tipo"])
		sfera["attesa"] = INF if esclusa else 0.0
		(sfera["nodo"] as Node3D).visible = not esclusa
	var toccati: Array = _effetti.keys()
	_effetti.clear()
	for chiave in toccati:
		var corpo := instance_from_id(int(chiave)) as Node3D
		if corpo != null:
			_applica(corpo, "fantasma", false)
			_applica(corpo, "radar", false)
	for chiave in _spinte:
		var corpo := instance_from_id(int(chiave)) as Node3D
		if corpo != null and "spinta" in corpo:
			corpo.set("spinta", 1.0)
	_spinte.clear()
	_aggiorna_disponibili()


## Quali tipi restano fuori dalla prossima partita; vale da `riparti`.
func escludi(tipi: Array) -> void:
	_esclusi = tipi.duplicate()


## Quanto si aspetta prima che una sfera presa ricompaia. I collaudi lo abbassano.
func imposta_ricomparsa(secondi: float) -> void:
	_ricomparsa = maxf(secondi, 0.1)


## Ha quel potenziamento adesso?
func ha(chi: Object, tipo: String) -> bool:
	if chi == null:
		return false
	var effetti: Dictionary = _effetti.get(chi.get_instance_id(), {})
	return float(effetti.get(tipo, 0.0)) > 0.0


## Quanto manca alla fine di un effetto, in secondi (zero se non c'è).
func resto(chi: Object, tipo: String) -> float:
	if chi == null:
		return 0.0
	var effetti: Dictionary = _effetti.get(chi.get_instance_id(), {})
	return float(effetti.get(tipo, 0.0))


## Per quanto ancora il FULMINE di un altro lo frena, in secondi.
func rallentato(chi: Object) -> float:
	var quanto := 0.0
	for chiave in _effetti:
		if chi != null and int(chiave) != chi.get_instance_id() and not insieme.call(chi, instance_from_id(int(chiave))):
			quanto = maxf(quanto, float((_effetti[chiave] as Dictionary).get("fulmine", 0.0)))
	return quanto


## Chi è frenato porta ai piedi l'anello del FULMINE, se non ne ha già uno suo.
func segna_il_rallentato(chi: Node3D, si: bool) -> void:
	if _rallentati.has(chi.get_instance_id()) == si:
		return
	if si:
		_rallentati[chi.get_instance_id()] = true
	else:
		_rallentati.erase(chi.get_instance_id())
	_rifai_l_aura(chi)


func quante_disponibili() -> int:
	var conta := 0
	for sfera in _sfere:
		if float(sfera["attesa"]) <= 0.0:
			conta += 1
	return conta


func posti() -> Array:
	var fuori := []
	for sfera in _sfere:
		fuori.append({"tipo": sfera["tipo"], "dove": sfera["dove"]})
	return fuori


func _process(delta: float) -> void:
	_tempo += delta
	# Le sfere respirano e girano: si devono notare da lontano.
	for sfera in _sfere:
		var nodo := sfera["nodo"] as Node3D
		if not nodo.visible:
			continue
		var palla := nodo.get_node("palla") as Node3D
		palla.position.y = ALTEZZA + sin(_tempo * 2.2) * 0.14
		palla.rotation.y = _tempo * 1.6


func _physics_process(delta: float) -> void:
	# Le sfere prese ricompaiono.
	var cambiato := false
	for sfera in _sfere:
		if float(sfera["attesa"]) > 0.0:
			sfera["attesa"] = float(sfera["attesa"]) - delta
			if float(sfera["attesa"]) <= 0.0:
				(sfera["nodo"] as Node3D).visible = true
				Scintille.presa(sfera["dove"] + Vector3(0, ALTEZZA, 0), TIPI[sfera["tipo"]]["colore"])
				cambiato = true
	# Chi ci passa sopra la prende.
	for corpo in concorrenti.call():
		if not (corpo is Node3D) or not is_instance_valid(corpo):
			continue
		var dove := (corpo as Node3D).global_position
		for sfera in _sfere:
			if float(sfera["attesa"]) > 0.0:
				continue
			var centro: Vector3 = sfera["dove"]
			if Vector2(dove.x - centro.x, dove.z - centro.z).length() <= RAGGIO_PRESA \
					and absf(dove.y - centro.y) < 2.0:
				_prendi(corpo as Node3D, sfera)
				cambiato = true
	# Gli effetti scadono.
	for chiave in _effetti.keys():
		var effetti: Dictionary = _effetti[chiave]
		var corpo := instance_from_id(int(chiave)) as Node3D
		for tipo in effetti.keys():
			effetti[tipo] = float(effetti[tipo]) - delta
			if float(effetti[tipo]) <= 0.0:
				effetti.erase(tipo)
				if effetti.is_empty():
					_effetti.erase(chiave)
				if corpo != null and is_instance_valid(corpo):
					_applica(corpo, tipo, false)
					finito.emit(corpo, tipo)
	if cambiato:
		_aggiorna_disponibili()


func _prendi(corpo: Node3D, sfera: Dictionary) -> void:
	var tipo := String(sfera["tipo"])
	sfera["attesa"] = _ricomparsa
	(sfera["nodo"] as Node3D).visible = false
	var chiave := corpo.get_instance_id()
	if not _effetti.has(chiave):
		_effetti[chiave] = {}
	_effetti[chiave][tipo] = float(TIPI[tipo]["durata"])
	_applica(corpo, tipo, true)
	Scintille.presa(sfera["dove"] + Vector3(0, ALTEZZA, 0), TIPI[tipo]["colore"])
	preso.emit(corpo, tipo)


## Quello che un potenziamento fa **al corpo** di chi l'ha preso, acceso o spento. Le
## regole fra corpi — chi sceglie chi, i punti rubati, le sagome che vedi tu — le
## tiene l'arena, che li conosce tutti.
func _applica(corpo: Node3D, tipo: String, acceso: bool) -> void:
	match tipo:
		"turbo", "fulmine":
			_aggiorna_le_spinte()
		"fantasma":
			if corpo.has_method("fantasma"):
				corpo.call("fantasma", acceso)
		"radar":
			if "radar" in corpo:
				corpo.set("radar", acceso)
	_rifai_l_aura(corpo)


## Le velocità di tutti: il TURBO spinge chi ce l'ha, il FULMINE frena tutti gli altri,
## e insieme si moltiplicano.
func _aggiorna_le_spinte() -> void:
	# Possono averlo in due insieme, uno per squadra: chi corre è frenato se almeno uno dei due non è dei suoi.
	var col_fulmine: Array[int] = []
	for chiave in _effetti:
		if float((_effetti[chiave] as Dictionary).get("fulmine", 0.0)) > 0.0:
			col_fulmine.append(int(chiave))
	for corpo in concorrenti.call():
		if not (corpo is Node3D) or not is_instance_valid(corpo) or not ("spinta" in corpo):
			continue
		var chiave := (corpo as Node3D).get_instance_id()
		var spinta := SPINTA_TURBO if ha(corpo, "turbo") else 1.0
		for altro in col_fulmine:
			if altro != chiave and not insieme.call(corpo, instance_from_id(altro)):
				spinta *= FRENO_FULMINE
				break
		corpo.set("spinta", spinta)
		if spinta != 1.0:
			_spinte[chiave] = true


## L'anello di luce ai piedi di chi è potenziato: si vede da lontano chi ha cosa. Con
## più potenziamenti insieme mostra quello che dura di più; il FANTASMA non lo mostra,
## perché un anello acceso ai piedi di chi deve sparire lo tradirebbe.
func _rifai_l_aura(corpo: Node3D) -> void:
	var effetti: Dictionary = _effetti.get(corpo.get_instance_id(), {})
	var tipo := ""
	if not effetti.has("fantasma"):
		for t in effetti:
			if tipo == "" or float(effetti[t]) > float(effetti[tipo]):
				tipo = String(t)
		if tipo == "" and _rallentati.has(corpo.get_instance_id()):
			tipo = "fulmine"
	var vecchia := corpo.get_node_or_null("aura_potenziamento")
	if vecchia != null:
		if tipo != "" and vecchia.get_meta("tipo", "") == tipo:
			return
		# Fuori subito dall'albero: con lo stesso nome, la nuova verrebbe ribattezzata.
		corpo.remove_child(vecchia)
		vecchia.queue_free()
	if tipo == "":
		return
	# La pelle dell'attrezzatura, che con le sfere è già scaldata: con una sua, il primo che prendeva una sfera fermava il
	# gioco nel browser tre secondi (26/12/2026).
	var anello := Attrezzatura.pezzo(Attrezzatura.aura(tipo, (TIPI[tipo]["colore"] as Color)))
	anello.name = "aura_potenziamento"
	anello.set_meta("tipo", tipo)
	anello.position = Vector3(0, 0.06, 0)
	corpo.add_child(anello)


func _aggiorna_disponibili() -> void:
	var fuori: Array[Vector3] = []
	for sfera in _sfere:
		if float(sfera["attesa"]) <= 0.0:
			fuori.append(sfera["dove"])
	disponibili = fuori


func _exit_tree() -> void:
	disponibili = []


## Una sfera: la palla di vetro col simbolo dentro, il suo nome sopra, e il tappetino a terra che dice «qui»
## (`Attrezzatura`, tappa 19: prima era una palla accesa di un colore solo).
func _sfera(tipo: String) -> Node3D:
	var dati: Dictionary = TIPI[tipo]
	var colore: Color = dati["colore"]
	var radice := Node3D.new()
	radice.name = "potenziamento_" + tipo

	var palla := Node3D.new()
	palla.name = "palla"
	palla.position = Vector3(0, ALTEZZA, 0)
	radice.add_child(palla)
	palla.add_child(Attrezzatura.pezzo(Attrezzatura.sfera(tipo, colore, 0.36)))
	radice.add_child(Attrezzatura.pezzo(Attrezzatura.base(tipo, colore, 0.75, 0.9)))

	var nome := Label3D.new()
	nome.text = String(dati["nome"])
	nome.font = Visiera.carattere(Visiera.S_FORTE, 50)
	nome.font_size = 50
	nome.pixel_size = 0.0035
	nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nome.modulate = colore
	nome.outline_size = 14
	nome.outline_modulate = Color(0.02, 0.02, 0.06, 0.85)
	nome.shaded = false
	nome.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	nome.position = Vector3(0, ALTEZZA + 0.75, 0)
	# Da più lontano è alto quattro punti: uno sgorbio. Che cos'è lo dicono il colore e il segno.
	nome.visibility_range_end = SI_LEGGE
	radice.add_child(nome)
	return radice
