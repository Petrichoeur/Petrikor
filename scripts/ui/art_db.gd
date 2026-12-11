class_name ArtDB
extends RefCounted

## Resolves the illustration for a card, an enemy or a node, with graceful
## fallbacks so the game looks complete before every asset exists.

const ART_DIR := "res://assets/art/"
const GEN_DIR := "res://assets/gen/"

static var _cache: Dictionary = {}

static func card_art(card_id: String, card_type: String, family: String) -> Texture2D:
	var base := CardDB.base_id(card_id)
	var key := "card:" + base
	if _cache.has(key):
		return _cache[key]
	var texture: Texture2D = null
	# 1. a dedicated illustration, if the artist delivered it
	var direct := ART_DIR + base + ".png"
	if ResourceLoader.exists(direct):
		texture = load(direct)
	# 2. a plate matching the card type
	if texture == null:
		var plate_type := card_type
		if card_type == "upgrade":
			plate_type = "harness"
		elif card_type == "tactic":
			plate_type = "service"
		var type_path := GEN_DIR + "art_" + plate_type + ".png"
		if ResourceLoader.exists(type_path) and _pick(base, 3) == 0:
			texture = load(type_path)
	# 3. a family plate
	if texture == null and family in ["dense", "moe", "latent", "gofai"]:
		var family_path := GEN_DIR + "art_family_" + family + ".png"
		if ResourceLoader.exists(family_path) and _pick(base, 2) == 0:
			texture = load(family_path)
	# 4. a varied abstract plate
	if texture == null:
		var index := (_pick(base, 8)) + 1
		var plate := GEN_DIR + "art_plate_%d.png" % index
		if ResourceLoader.exists(plate):
			texture = load(plate)
	if texture == null:
		var fallback_type := card_type
		if card_type == "upgrade":
			fallback_type = "harness"
		elif card_type == "tactic":
			fallback_type = "service"
		var fallback := GEN_DIR + "art_" + fallback_type + ".png"
		if ResourceLoader.exists(fallback):
			texture = load(fallback)
	_cache[key] = texture
	return texture

static func portrait(enemy_id: String) -> Texture2D:
	var key := "portrait:" + enemy_id
	if _cache.has(key):
		return _cache[key]
	var file_name := str(PORTRAITS.get(enemy_id, "portrait_" + enemy_id))
	var path := GEN_DIR + file_name + ".png"
	var texture: Texture2D = null
	if ResourceLoader.exists(path):
		texture = _square_crop(load(path))
	_cache[key] = texture
	return texture

## A square (centre-cropped) portrait ready for the octogonal enemy frames.
## Existing artwork is cropped once and cached; the UI can keep using
## STRETCH_KEEP_ASPECT_COVERED without ever distorting the image.
static func portrait_square(enemy_id: String) -> Texture2D:
	var key := "portrait_square:" + enemy_id
	if _cache.has(key):
		return _cache[key]
	var texture := portrait(enemy_id)
	if texture == null:
		texture = portrait_fallback(enemy_id)
	if texture == null:
		return null
	texture = _square_crop(texture)
	_cache[key] = texture
	return texture

static func _square_crop(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	var texture_size := texture.get_size()
	if absf(texture_size.x - texture_size.y) <= 1.0:
		return texture
	var side := minf(texture_size.x, texture_size.y)
	var cropped := AtlasTexture.new()
	cropped.atlas = texture
	cropped.region = Rect2(
		(texture_size.x - side) * 0.5,
		(texture_size.y - side) * 0.5,
		side,
		side
	)
	cropped.filter_clip = true
	return cropped

const PORTRAITS := {
	"drone_federation": "portrait_drone",
	"moderateur": "portrait_moderateur",
	"ver_donnees": "portrait_ver",
	"compagnon": "portrait_compagnon",
	"debranchee": "portrait_debranchee",
	"ferme_calcul": "portrait_ferme",
	"sycophante": "portrait_sycophante",
	"agent_autonome": "portrait_agent",
	"benchmarkeur": "portrait_benchmark",
	"data_center_errant": "portrait_datacenter",
	"procureur": "portrait_procureur",
	"benchmark": "portrait_benchmark",
	"optimiseur": "portrait_optimiseur",
	"oracle": "portrait_oracle",
	"processus_fantome": "portrait_fantome",
	"chien_garde": "portrait_chien",
	"archive_vivante": "portrait_archive",
	"noyau_fragment": "portrait_fragment",
	"noyau": "portrait_noyau",
}

## A coherent stand-in while a portrait has not been generated yet: an abstract
## plate chosen deterministically from the enemy id, centre-cropped to a square.
static func portrait_fallback(enemy_id: String) -> Texture2D:
	var key := "portrait_fallback:" + enemy_id
	if _cache.has(key):
		return _cache[key]
	var index := (_pick(enemy_id, 8)) + 1
	var path := GEN_DIR + "art_plate_%d.png" % index
	var texture: Texture2D = null
	if ResourceLoader.exists(path):
		texture = _square_crop(load(path))
	else:
		var type_path := GEN_DIR + "art_model.png"
		if ResourceLoader.exists(type_path):
			texture = _square_crop(load(type_path))
	_cache[key] = texture
	return texture

## One playmat per act, drawn behind the whole combat table.
static func playmat(act: int) -> String:
	var index: int = clamp(act, 1, 3)
	var path := GEN_DIR + "playmat_%d.jpg" % index
	if ResourceLoader.exists(path):
		return path
	return background("bg_main")

static func background(name: String) -> String:
	var path := GEN_DIR + name + ".png"
	return path if ResourceLoader.exists(path) else "res://assets/gen/bg_main.png"

static func _pick(text: String, modulo: int) -> int:
	var total := 0
	for i in range(text.length()):
		total = (total * 31 + text.unicode_at(i)) % 100000
	return total % modulo

## A subtle per-card tint so two cards sharing a plate still read differently.
static func card_tint(card_id: String, card_type: String) -> Color:
	var base := CardDB.base_id(card_id)
	var base_color := UiTheme.type_color(card_type)
	var variation := float(_pick(base, 9)) / 9.0
	return Color(
		clamp(base_color.r * 0.55 + variation * 0.25, 0.0, 1.0),
		clamp(base_color.g * 0.55 + (1.0 - variation) * 0.2, 0.0, 1.0),
		clamp(base_color.b * 0.55 + variation * 0.2, 0.0, 1.0),
		0.16
	)

static func art_modulate(card_id: String) -> Color:
	var variation := float(_pick(CardDB.base_id(card_id), 7)) / 7.0
	return Color(0.82 + variation * 0.22, 0.9 + variation * 0.1, 1.0 - variation * 0.12, 1.0)
