extends RefCounted

## **Chi è stato dove**, in una partita su una mappa a posti (tappa 17, blocco B): si tiene accanto
## a chi gioca (`prova_pilotato.gd`, `prova_ritmo.gd`) e in fondo stampa la tabella dei secondi per
## posto e per concorrente. E quello che solo una partita dice:
## - gli **avversari incastrati**: fermi entro un metro per più di `FERMO` secondi;
## - gli **scivoli** e le **cadute** presi davvero: uno scivolo dalla cima al piede, una caduta
##   quando si passa il suo bordo e un attimo dopo si è in aria, più in basso;
## - chi è **caduto fuori** dalla mappa.
##
## `mappa=... tracce=<file>`: anche dove stava ognuno, quattro volte al secondo (nome, secondo, x, y, z).

const FERMO := 4.0
const NOMI := ["TU", "BRACE", "QUARZO", "LAMPO", "NEBBIA", "TORO"]

var _arena: Arena
var _pianta: Dictionary
var _tempo := 0.0
var _secondi := {}
var _prima := {}
var _ancora := {}
var _fermi: Array[String] = []
var _in_volo: Array[Dictionary] = []
var _sullo_scivolo := {}
var _cadute := {}
var _scivoli := {}
var _fuori := {}
## Per chi si apposta: i secondi fermo in uno dei posti buoni della mappa, e quelli in campo. Contano dove sta e quanto si muove, non che cosa ha in mente.
var _apposta := {}
var _tracce: FileAccess
var _prossima := 0.0


func _init(arena: Arena) -> void:
	_arena = arena
	_pianta = arena.pianta()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tracce="):
			_tracce = FileAccess.open(a.trim_prefix("tracce="), FileAccess.WRITE)


## Un fotogramma di gioco, dopo il VIA.
func segui(passo: float) -> void:
	_tempo += passo
	var scrive := _tracce != null and _tempo >= _prossima
	if scrive:
		_prossima += 0.25
	for corpo: Node3D in [_arena.giocatore()] + _arena.avversari():
		var nome := "TU" if corpo == _arena.giocatore() else (corpo as Avversario).personaggio
		var qui := corpo.global_position
		if qui.y < float(_pianta["misura"]["quote"][0]) - 4.0:
			_fuori[nome] = qui
			continue
		if not _secondi.has(nome):
			_secondi[nome] = {}
		var posto := Posti.posto_di(_pianta, qui) if Posti.e_a_posti(_pianta) else "ARENA"
		_secondi[nome][posto] = float(_secondi[nome].get(posto, 0.0)) + passo
		if scrive:
			_tracce.store_line("%s,%.2f,%.2f,%.2f,%.2f" % [nome, _tempo, qui.x, qui.y, qui.z])
		if corpo is Avversario and _arena.squadre() != null and Squadre.MODI.get(nome) == Squadre.APPOSTA:
			if not _apposta.has(nome):
				_apposta[nome] = [0.0, 0.0]
			_apposta[nome][1] += passo
			_apposta[nome][0] += passo * float((corpo as Avversario).velocity.length() < 1.0 and _su_una_posta(qui))
		if corpo is Avversario:
			_guarda_se_e_fermo(nome, corpo as Avversario, passo)
		if _prima.has(nome) and (_prima[nome] as Vector3).distance_to(qui) < 2.0:
			_guarda_le_discese(nome, corpo, _prima[nome], qui)
		_prima[nome] = qui
	for v in _in_volo.duplicate():
		if _tempo - float(v["da"]) < 0.25:
			continue
		_in_volo.erase(v)
		var chi := v["corpo"] as CharacterBody3D
		if is_instance_valid(chi) and chi.global_position.y < float(v["quota"]) - 0.45 and not chi.is_on_floor():
			_cadute[v["nome"]] = int(_cadute.get(v["nome"], 0)) + 1


func _su_una_posta(qui: Vector3) -> bool:
	for p: Array in Mappe.dati(_arena.mappa)["squadre"]["poste"]:
		if Vector3(p[0], p[1], p[2]).distance_to(qui) < 2.0:
			return true
	return false


## Fermo: per più di `FERMO` secondi entro un metro. Si dice che cosa faceva per la maggior parte del
## tempo: «in duello» vede chi attacca; «aspetta» è arrivato dove l'aveva visto l'ultima volta, e lì
## non c'è più nessuno; «INCASTRATO» ha una strada da fare e non la fa.
func _guarda_se_e_fermo(nome: String, bot: Avversario, passo: float) -> void:
	var qui := bot.global_position
	if not _ancora.has(nome) or (_ancora[nome]["dove"] as Vector3).distance_to(qui) > 1.0:
		_ancora[nome] = {"dove": qui, "in duello": 0.0, "aspetta": 0.0, "INCASTRATO": 0.0, "detto": false}
	var a: Dictionary = _ancora[nome]
	if bot.appostato():
		a["detto"] = true
	var dove := bot.dove_cerca()
	var cosa := "in duello" if bool(bot.get("_vede")) else ("aspetta" if Vector2(dove.x - qui.x, dove.z - qui.z).length() < 1.5
			else "INCASTRATO")
	a[cosa] += passo
	if a["detto"] or a["in duello"] + a["aspetta"] + a["INCASTRATO"] < FERMO:
		return
	a["detto"] = true
	for chi: String in ["in duello", "aspetta", "INCASTRATO"]:
		if a[chi] >= a[cosa]:
			cosa = chi
	var strada: PackedVector3Array = bot.get("_percorso")
	var prossimo: int = bot.get("_passo")
	_fermi.append("%s a %.0f s in %s, %s, va in %s, strada di %d punti, il prossimo %s" % [nome, _tempo, qui.snappedf(0.1),
			cosa, dove.snappedf(0.1), strada.size(),
			strada[prossimo].snappedf(0.1) if prossimo < strada.size() else "finita"])


func _guarda_le_discese(nome: String, corpo: Node3D, da: Vector3, a: Vector3) -> void:
	var p := Vector2(da.x, da.z)
	var q := Vector2(a.x, a.z)
	for c: Dictionary in _pianta.get("cadute", []):
		var quota := float(c["quota"])
		if da.y < quota - 0.3 or da.y > quota + 1.3:
			continue
		if Geometry2D.segment_intersects_segment(p, q, Posti._punto2(c["da"]), Posti._punto2(c["a"])) != null:
			_in_volo.append({"da": _tempo, "corpo": corpo, "quota": quota, "nome": c["nome"]})
	for s: Dictionary in _pianta.get("scivoli", []):
		var cima := Posti._punto2(s["da"])
		var piede := Posti._punto2(s["a"])
		var verso := (piede - cima).normalized()
		var lungo := (q - cima).dot(verso) / cima.distance_to(piede)
		var chiave := "%s|%s" % [nome, s["nome"]]
		if absf((q - cima).cross(verso)) > float(s["larghezza"]) * 0.5 or lungo < 0.0 or lungo > 1.0 \
				or absf(a.y - lerpf(float(s["quota_da"]), float(s["quota_a"]), lungo)) > 1.6:
			_sullo_scivolo.erase(chiave)
		elif lungo < 0.3:
			_sullo_scivolo[chiave] = true
		elif lungo > 0.85 and _sullo_scivolo.has(chiave):
			_sullo_scivolo.erase(chiave)
			_scivoli[s["nome"]] = int(_scivoli.get(s["nome"], 0)) + 1


func stampa() -> void:
	var posti: Array = _pianta.get("posti", [{"nome": "ARENA"}]).map(func(p: Dictionary) -> String: return p["nome"])
	print("secondi per posto:  %s" % "  ".join(posti.map(func(p: String) -> String: return "%7s" % p)))
	var somma := {}
	for nome: String in NOMI:
		if not _secondi.has(nome):
			continue
		var riga := "  %-16s" % nome
		for p: String in posti:
			var s := float(_secondi[nome].get(p, 0.0))
			riga += "  %*.0f" % [maxi(7, p.length()), s]
			if nome != "TU":
				somma[p] = float(somma.get(p, 0.0)) + s
		print(riga)
	print("  %-16s%s" % ["gli avversari", "".join(posti.map(func(p: String) -> String:
			return "  %*.0f" % [maxi(7, p.length()), float(somma.get(p, 0.0))]))])
	print("avversari fermi più di %.0f s: %s" % [FERMO, "nessuno" if _fermi.is_empty() else ""])
	for f in _fermi:
		print("  FERMO %s" % f)
	for nome: String in _apposta:
		print("  APPOSTATO %s %.1f s su %.1f" % [nome, _apposta[nome][0], _apposta[nome][1]])
	print("scivoli presi: %s · cadute: %s" % [str(_scivoli), str(_cadute)])
	if not _fuori.is_empty():
		print("CADUTI FUORI: %s" % str(_fuori))


func rosso() -> String:
	return "" if _fuori.is_empty() else "caduto fuori dalla mappa: %s" % str(_fuori)
