extends RefCounted

## **Quanta gente c'è attorno a chi gioca** (tappa 28; Ludovico, 1/01/2027: «Ci sono stati momenti di calca»). Mezzo secondo per mezzo secondo scrive in un file dove sta
## lui, dove sono gli altri undici, quali vede sullo schermo e **che cosa stanno facendo**: è quello che dice perché sono arrivati lì. Si accende con `calca=<file>` in una
## partita a squadre di `prova_pilotato.gd`; `tappa28/attrezzi/calca.py` ne fa i conti, e `prova_calca.gd` guarda gli stessi numeri.
##
## Una riga per volta: `t;x;y;z;fuori;giro;segno` (`1` se sono più di quattro secondi che non si vede un arancio, poi `:x,y,z:` del posto che indica e `scontro` o `giro`, se lì si
## combatte o ci si va soltanto) e poi, per ognuno in campo, `;nome,x,y,z,si vede,stato`. Lo stato: `te` combatte con chi gioca, `altri` con un altro,
## `aiuta` un compagno sotto tiro, `sente` è andato a vedere chi spara, `sente te` e chi spara è lì da te, `segue`, `segue te`, `posta`, `riparo`, `giro` va in un posto per conto suo.

const OGNI := 0.5
## Vicino, e allo stesso piano.
const ATTORNO := 15.0
const STESSO_PIANO := 4.0

var _arena: Arena
var _file: FileAccess
var _tempo := 0.0
var _prossima := 0.0


func _init(arena: Arena, dove: String) -> void:
	_arena = arena
	_file = FileAccess.open(dove, FileAccess.WRITE) if dove != "" else null


func segui(passo: float) -> void:
	_tempo += passo
	if _tempo < _prossima:
		return
	_prossima += OGNI
	var tu := _arena.giocatore()
	var qui := tu.global_position
	var riga := "%.1f;%.1f;%.1f;%.1f;%d;%.0f;%d%s" % [_tempo, qui.x, qui.y, qui.z, int(_arena.fuori()), rad_to_deg(tu.rotation.y), int(_arena._senza_arancio >= Arena.SENZA_VEDERNE), _segno()]
	for bot in _arena.avversari():
		if not _arena._in_gioco(_arena._righe_di(bot)):
			continue
		var la := bot.global_position
		riga += ";%s,%.1f,%.1f,%.1f,%d,%s" % [bot.personaggio, la.x, la.y, la.z, int(si_vede(_arena, bot)), stato(_arena, bot)]
	_file.store_line(riga)


func _segno() -> String:
	var squadre := _arena.squadre()
	if squadre == null or squadre._punto == Vector3.INF:
		return ""
	var la: Vector3 = squadre._punto
	var si_spara := squadre._mischie.any(func(m: Array) -> bool: return Squadre._lontani(m[0], la) < Squadre.UN_POSTO) \
			or _arena.avversari().any(func(b: Avversario) -> bool: return b.combatte() and b.bersaglio != _arena.giocatore() and Squadre._lontani(b.global_position, la) < Squadre.UN_POSTO)
	return ":%.1f,%.1f,%.1f:%s" % [la.x, la.y, la.z, "scontro" if si_spara else "giro"]


## Sullo schermo, e senza un muro davanti: il mezzo del corpo o la testa.
static func si_vede(arena: Arena, bot: Avversario) -> bool:
	var camera := arena.giocatore().camera()
	for alto: float in [1.0, 1.6]:
		var punto := bot.global_position + Vector3(0, alto, 0)
		if camera.is_position_in_frustum(punto) and arena.get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(camera.global_position, punto, Strati.SOLIDO)).is_empty():
			return true
	return false


## Quanti corpi ha attorno chi gioca, compagni e avversari.
static func attorno(arena: Arena, entro := ATTORNO) -> int:
	var qui := arena.giocatore().global_position
	return arena.avversari().filter(func(b: Avversario) -> bool: return arena._in_gioco(arena._righe_di(b)) and b.global_position.distance_to(qui) < entro \
			and absf(b.global_position.y - qui.y) < STESSO_PIANO).size()


static func stato(arena: Arena, bot: Avversario) -> String:
	var tu := arena.giocatore()
	if bot.al_riparo():
		return "riparo"
	if bot.combatte():
		return "te" if bot.bersaglio == tu else "altri"
	if bot.aiuta() != null:
		return "aiuta"
	if bot.ha_notizia():
		return "sente te" if bot._notizia.distance_to(tu.global_position) < 10.0 else "sente"
	if bot.appostato():
		return "posta"
	if Squadre.MODI.get(bot.personaggio) == Squadre.SEGUE and arena.squadre() != null:
		for giro: Dictionary in arena.squadre()._giri:
			if giro["chi"] == bot and giro["meta"] == Vector3.INF:
				return "segue te" if Squadre.CON_CHI[bot.personaggio] == "TU" else "segue"
	return "giro"
