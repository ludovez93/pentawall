extends SceneTree

## **La prima partita si può vincere?** (tappa 7, blocco C)
##
## Il piano lo dice con un metro: *un giocatore che mette a segno un colpo ogni
## tanto (`RITMO`) deve finire nei primi tre*. Questo attrezzo fa girare una partita
## intera senza schermo, accredita al giocatore quei colpi diretti e stampa la
## classifica finale.
##
## Non è un collaudo: è la **misura** che serve prima di girare una manopola. Se
## con quel ritmo non si finisce nei primi tre, si abbassa la cadenza del livello
## facile — non l'errore di mira: un avversario che sbaglia di più è un
## avversario scemo, uno che spara meno è un avversario tranquillo.
##
## Dalla tappa 12 (blocco 0) il ritmo è un argomento — il ritmo visto davvero col pilota
## e nello screenshot di Ludovico è da due a quattro volte più lento di otto secondi — e
## per ogni concorrente si stampa **quanti dei suoi punti vengono dai bersagli bonus**, e
## quando è stato preso ogni disco: nello scontro il distacco lo facevano i dischi.
##
## Dura quanto la partita, perché senza schermo la fisica resta agganciata
## all'orologio (`LEARNED.md` § 17) e accelerarla misurerebbe un'altra cosa.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_ritmo.gd [-- <secondi fra due colpi> [ricarica]] [mappa=paese]
##       (di serie `RITMO`; la tappa 12 misurava 8, 16 e 24). `ricarica` prova un'altra cadenza degli
##       avversari al posto di quella di `Avversario.TARATURE`, senza toccare il gioco.

## Ogni quanto il giocatore mette a segno un colpo diretto, se non si dice altro. Dalla tappa 26 si spara a raffica e ogni dardo conta: il pilota che
## gioca come Ludovico ne mette a segno una sessantina in tre minuti. Con un colpo alla volta erano uno ogni otto secondi.
const RITMO := 3.3

## Quanto dura la partita misurata.
const DURATA := 180.0

## Ogni quanto si stampa come sta andando.
const RAPPORTO := 30.0

const DiarioPosti := preload("res://tools/diario_posti.gd")

## Punti presi dai dischi, per nome.
var _dai_dischi := {}
## E dalle pillole di chi è uscito (tappa 15, blocco C).
var _dalle_pillole := {}


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	var argomenti := Mappe.argomenti()
	var ritmo := float(argomenti[0]) if argomenti.size() > 0 and argomenti[0].is_valid_float() else RITMO
	var arena: Node = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	await process_frame

	arena.call("imposta_durata", DURATA)
	arena.call("avvia_sfida")
	print("partita da %.0f s in %s, un colpo del giocatore ogni %.0f s, livello %s"
			% [DURATA, Mappe.dati(Arena.mappa)["nome"], ritmo, String(Avversario.TARATURE[0]["nome"])])
	for bonus: BersaglioBonus in arena.call("bersagli_bonus"):
		bonus.preso.connect(_su_disco.bind(arena, bonus))

	var cadenza := float(argomenti[1]) if argomenti.size() > 1 else 0.0
	var ricariche := {}
	(arena.get("_pillole") as Pillole).presa.connect(func(chi: Node3D, valore: int, _dove: Vector3) -> void:
		_dalle_pillole[_nome(chi, arena)] = int(_dalle_pillole.get(_nome(chi, arena), 0)) + valore)
	var giocatore: Node3D = arena.call("giocatore")
	var prossimo_colpo := ritmo
	var prossimo_rapporto := RAPPORTO
	var colpi := 0
	var scadenza := Time.get_ticks_msec() + int((DURATA + 20.0) * 1000.0)

	var posti := DiarioPosti.new(arena)
	while Time.get_ticks_msec() < scadenza:
		await process_frame
		if cadenza > 0.0:
			# Ha appena sparato se la ricarica è risalita: gliela si allunga.
			for bot: Avversario in arena.call("avversari"):
				if float(bot.get("_ricarica")) > float(ricariche.get(bot, 0.0)):
					bot.set("_ricarica", Avversario.CADENZA * cadenza)
				ricariche[bot] = bot.get("_ricarica")
		var passati: float = DURATA - float(arena.call("tempo_rimasto"))
		if float(arena.call("conto_alla_rovescia")) > 0.0:
			continue
		posti.segui(root.get_process_delta_time())
		if passati >= prossimo_colpo:
			prossimo_colpo += ritmo
			if _un_colpo(arena, giocatore):
				colpi += 1
				await physics_frame
				_una_pillola_su_due(arena, giocatore)
		if passati >= prossimo_rapporto:
			prossimo_rapporto += RAPPORTO
			_scrivi("%3.0f s" % passati, arena)
		if float(arena.call("tempo_rimasto")) <= 0.0:
			break

	print("")
	_scrivi("fine", arena)
	var righe: Array = arena.call("classifica")
	var mia: int = int(arena.call("posizione_mia"))
	print("\nil giocatore ha messo a segno %d colpi (%d punti) ed è arrivato %d° su %d"
			% [colpi, int((arena.call("punteggi") as Array)[0]), mia, righe.size()])
	print("nei primi tre: %s" % ("sì" if mia <= 3 else "NO"))
	var dischi := 0
	for nome in _dai_dischi:
		dischi += int(_dai_dischi[nome])
	print("uscite di chi gioca: %d · pillole prese da chi gioca: %d" % [
			int(arena.call("numeri_di_gioco")["uscite"]), int(arena.call("numeri_di_gioco")["pillole"])])
	print("punti dalle pillole: %s" % str(_dalle_pillole))
	print("punti dai dischi: %d in tutto, %s" % [dischi, str(_dai_dischi) if dischi > 0 else "nessuno"])
	posti.stampa()
	quit(0)


## Un colpo diretto del giocatore su uno che è in campo: gli stessi punti che farebbe col
## pollice. Sempre sullo stesso finché non esce, come chi gioca: sparsi a caso non farebbero
## uscire nessuno. Chi è appena rientrato è protetto, e allora si passa a un altro.
var _su_chi: Avversario = null


func _un_colpo(arena: Node, giocatore: Node3D) -> bool:
	var bersagli: Array = arena.call("avversari")
	bersagli.shuffle()
	if is_instance_valid(_su_chi):
		bersagli.push_front(_su_chi)
	for uno: Avversario in bersagli:
		if uno.incassa(0, giocatore):
			_su_chi = uno if float(arena.call("vita_di", uno)) > 0.5 else null
			return true
	return false


## Chi gioca prende **una pillola su due** di quelle che fa lasciare: qui sta fermo, e senza
## questo le prendevano tutte gli altri. Il pilota, che gioca davvero, il 22/12/2026 ne ha
## prese sette in tre partite da un minuto, con una dozzina di uscite fatte da lui.
var _fatte_uscire := 0


func _una_pillola_su_due(arena: Node, giocatore: Node3D) -> void:
	var pillole := arena.get("_pillole") as Pillole
	for p: Dictionary in pillole.get("_pillole"):
		if float(p["eta"]) >= 0.0 and float(p["eta"]) < 0.05:
			_fatte_uscire += 1
			if _fatte_uscire % 2 == 1:
				pillole.call("_spegni", p)
				pillole.presa.emit(giocatore, int(p["valore"]), p["dove"])
			return


## Un disco preso: chi, quanto, quando. Doppio se chi l'ha preso ha i PUNTI DOPPI, come
## lo conta l'arena (`Arena._su_bonus_preso`).
func _su_disco(chi: Object, punti: int, arena: Node, bonus: BersaglioBonus) -> void:
	var potenziamenti: Potenziamenti = arena.get("_potenziamenti")
	if potenziamenti != null and potenziamenti.ha(chi, "doppio"):
		punti *= 2
	var nome := _nome(chi, arena)
	_dai_dischi[nome] = int(_dai_dischi.get(nome, 0)) + punti
	print("  disco da %d preso da %s a %.1f s (+%d)" % [bonus.valore, nome,
			DURATA - float(arena.call("tempo_rimasto")), punti])


func _nome(chi: Object, arena: Node) -> String:
	if chi is Avversario:
		return (chi as Avversario).personaggio
	return "TU" if chi == arena.call("giocatore") else "?"


func _scrivi(quando: String, arena: Node) -> void:
	var pezzi: Array[String] = []
	for riga in arena.call("classifica"):
		var dischi := int(_dai_dischi.get(String(riga["nome"]), 0))
		pezzi.append("%s %d%s%s" % [String(riga["nome"]), int(riga["punti"]),
				" (dischi %d)" % dischi if dischi > 0 else "", " ←" if bool(riga["tu"]) else ""])
	print("  %s   %s" % [quando, "  ·  ".join(pezzi)])
