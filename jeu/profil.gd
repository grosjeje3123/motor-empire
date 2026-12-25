# 0.10a8 : le musée automobile, commun à toutes les parties (texte de GPT sur la progression du joueur). Chaque partie
# y laisse sa marque : couleur, période, état (en cours, finie, faillite), valeur, voitures vendues, ses modèles et ses
# unes mémorables. Mis à jour à chaque sauvegarde automatique (jeu/jeu.gd, sauver_auto) ; rien n'y est jamais effacé
# par une nouvelle partie. Le moteur n'en sait rien.
extends RefCounted

const D = preload("res://moteur/D.gd")

const FICHIER := "user://profil.json"
const GENRES_MEMORABLES := ["lancement", "rallye", "tete", "brevet", "match", "faillite", "scandale", "concession"]


static func lire() -> Dictionary:
	if not FileAccess.file_exists(FICHIER):
		return {"parties": {}}
	var d = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	if d is Dictionary and d.get("parties") is Dictionary:
		return d
	return {"parties": {}}


## Note la partie en cours (jeu : l'autoload Jeu).
static func noter(jeu) -> void:
	if jeu.world == null or jeu.joueur == null:
		return
	var c = jeu.joueur
	var w = jeu.world
	var vendues := 0
	var modeles := []
	for m in c.models:
		vendues += m.sold_total
		var et := []
		for x in jeu.etiquettes_modele(c, m):
			et.append(x[0])
		modeles.append({"nom": m.name, "corps": m.spec.body, "ligne": jeu.ligne_de(m), "style": jeu.style_de(m), "annee": D.START_YEAR + int(m.launch_t / 4),
				"vendues": m.sold_total, "prix": m.price, "retire": m.retired, "etiquettes": et})
	var plus_haut := 0.0
	for x in jeu.historique.get(c.name, []):
		plus_haut = maxf(plus_haut, float(x))
	var unes := []
	for j in jeu.journaux:
		if j.get("joueur", false) and String(j.get("genre", "")) in GENRES_MEMORABLES:
			unes.append({"date": String(j.get("date", "")), "titre": String(j.get("titre", ""))})
	if unes.size() > 10:
		unes = unes.slice(unes.size() - 10)
	var d := lire()
	d["parties"][jeu.dossier_partie().get_file()] = {
		"nom": c.name, "couleur": jeu.couleur(c).to_html(false), "peinture": jeu.peinture().to_html(false),
		"date": w.date(), "t": w.t, "statut": "faillite" if c.bankrupt else ("finie" if jeu.finie() else "en cours"),
		"valeur": c.value(), "valeur_max": maxf(plus_haut, c.value()), "vendues": vendues, "modeles": modeles, "unes": unes,
		"titres": jeu.Carriere.titres(jeu) if (jeu.finie() and not c.bankrupt) else [], "visage": w.visage,
		"quand": Time.get_datetime_string_from_system(false, true)}
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()


## Les parties, la plus récente d'abord.
static func parties() -> Array:
	var p: Dictionary = lire()["parties"]
	var out := []
	for k in p:
		var e: Dictionary = p[k]
		e["cle"] = k
		out.append(e)
	out.sort_custom(func(a, b): return String(a.get("quand", "")) > String(b.get("quand", "")))
	return out


## Les records, toutes parties confondues : [libellé, valeur, de quelle marque].
static func records() -> Array:
	var ps := parties()
	if ps.is_empty():
		return []
	var out := []
	var meilleur = ps[0]
	var vend = ps[0]
	var duree = ps[0]
	var modele := {}
	for e in ps:
		if float(e.get("valeur_max", 0.0)) > float(meilleur.get("valeur_max", 0.0)):
			meilleur = e
		if int(e.get("vendues", 0)) > int(vend.get("vendues", 0)):
			vend = e
		if int(e.get("t", 0)) > int(duree.get("t", 0)):
			duree = e
		for m in e.get("modeles", []):
			if modele.is_empty() or int(m.get("vendues", 0)) > int(modele["m"].get("vendues", 0)):
				modele = {"m": m, "e": e}
	out.append(["La marque la mieux valorisée", float(meilleur.get("valeur_max", 0.0)), String(meilleur.get("nom", ""))])
	out.append(["Le plus de voitures vendues", int(vend.get("vendues", 0)), String(vend.get("nom", ""))])
	out.append(["La plus longue histoire", int(duree.get("t", 0)), String(duree.get("nom", ""))])
	if not modele.is_empty():
		out.append(["Le modèle le plus vendu", int(modele["m"].get("vendues", 0)), "%s %s" % [String(modele["e"].get("nom", "")), String(modele["m"].get("nom", ""))]])
	return out
