extends Node
## GameDatabase — Central data-driven catalog for 96 real-world fish species,
## 4 unlockable biomes, gear tiers, lures, achievements, and 7-day daily rewards.

const MORPHS := [
	{"id": "standard", "label": "Natural", "chance": 0.90, "value_mult": 1.0, "shader_mode": 0},
	{"id": "albino", "label": "Albino Morph", "chance": 0.032, "value_mult": 2.4, "shader_mode": 1},
	{"id": "melanistic", "label": "Melanistic Morph", "chance": 0.030, "value_mult": 2.5, "shader_mode": 2},
	{"id": "golden", "label": "Golden Morph", "chance": 0.023, "value_mult": 3.0, "shader_mode": 3},
	{"id": "deep_glow", "label": "Deep-Glow Morph", "chance": 0.015, "value_mult": 3.5, "shader_mode": 4},
]

const RARITY_WEIGHTS := {
	"Common": 62.0,
	"Uncommon": 24.0,
	"Rare": 10.5,
	"Legendary": 3.5,
}

const RARITY_COLORS := {
	"Common": Color("#3B6E5C"),
	"Uncommon": Color("#2A6CA8"),
	"Rare": Color("#9A5B13"),
	"Legendary": Color("#A82B54"),
}

const TIMES := ["Morning", "Noon", "Dusk", "Night"]
const WEATHERS := ["Clear", "Overcast", "Rain", "Mist"]

var biomes: Array = []
var biomes_by_id: Dictionary = {}
var species: Array = []
var species_by_id: Dictionary = {}
var species_by_biome: Dictionary = {}
var gear: Dictionary = {}
var lures_by_id: Dictionary = {}
var achievements: Array = []
var daily_rewards: Array = []

var fish_textures: Array[Texture2D] = []
var boat_textures: Array[Texture2D] = []
var biome_textures: Dictionary = {}


func _ready() -> void:
	_load_json_data()
	_load_textures()


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("GameDatabase: Missing JSON file: " + path)
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(txt)
	if parsed == null:
		push_error("GameDatabase: Failed parsing JSON: " + path)
		return {}
	return parsed


func _load_json_data() -> void:
	var b_data = _read_json("res://data/biomes.json")
	biomes = b_data.get("biomes", [])
	for b in biomes:
		biomes_by_id[b["id"]] = b
		species_by_biome[b["id"]] = []

	var f_data = _read_json("res://data/fish_database.json")
	species = f_data.get("species", [])
	for sp in species:
		species_by_id[sp["id"]] = sp
		var bid: String = sp["biome"]
		if not species_by_biome.has(bid):
			species_by_biome[bid] = []
		species_by_biome[bid].append(sp)

	gear = _read_json("res://data/gear_database.json")
	for lure in gear.get("lures", []):
		lures_by_id[lure["id"]] = lure

	var a_data = _read_json("res://data/achievements.json")
	achievements = a_data.get("achievements", [])

	var d_data = _read_json("res://data/daily_rewards.json")
	daily_rewards = d_data.get("rewards", [])


func _load_textures() -> void:
	fish_textures.clear()
	for i in range(12):
		var path := "res://assets/art/fish/fish_%d.png" % i
		if ResourceLoader.exists(path):
			fish_textures.append(load(path))
		else:
			fish_textures.append(null)

	boat_textures.clear()
	for i in range(4):
		var path := "res://assets/art/boats/boat_%d.png" % i
		if ResourceLoader.exists(path):
			boat_textures.append(load(path))
		else:
			boat_textures.append(null)

	for b in biomes:
		var tpath: String = b.get("bg_texture", "")
		if tpath != "" and ResourceLoader.exists(tpath):
			biome_textures[b["id"]] = load(tpath)


func get_fish_texture(archetype_idx: int) -> Texture2D:
	if archetype_idx >= 0 and archetype_idx < fish_textures.size():
		return fish_textures[archetype_idx]
	return fish_textures[0] if fish_textures.size() > 0 else null


func get_boat_texture(boat_tier: int) -> Texture2D:
	var idx := clampi(boat_tier, 0, boat_textures.size() - 1)
	return boat_textures[idx] if boat_textures.size() > 0 else null


func get_biome(biome_id: String) -> Dictionary:
	return biomes_by_id.get(biome_id, biomes[0] if biomes.size() > 0 else {})


func get_species(species_id: String) -> Dictionary:
	return species_by_id.get(species_id, {})


func get_gear_tier(category: String, tier: int) -> Dictionary:
	var arr: Array = gear.get(category, [])
	if arr.is_empty():
		return {}
	return arr[clampi(tier, 0, arr.size() - 1)]


func get_lure(lure_id: String) -> Dictionary:
	return lures_by_id.get(lure_id, gear.get("lures", [{}])[0])


func get_morph_info(morph_id: String) -> Dictionary:
	for m in MORPHS:
		if m["id"] == morph_id:
			return m
	return MORPHS[0]


func roll_species_for_spawn(biome_id: String, depth_zone: String, time_name: String, weather_name: String, in_hotspot: bool, lure_id: String = "") -> Dictionary:
	var pool: Array = species_by_biome.get(biome_id, [])
	if pool.is_empty():
		return {}

	var weights: Array[float] = []
	var total := 0.0
	for sp in pool:
		var w: float = RARITY_WEIGHTS.get(sp["rarity"], 20.0)
		if sp["depth_zone"] == depth_zone:
			w *= 2.8
		else:
			w *= 0.35
		if time_name in sp["active_times"]:
			w *= 1.65
		else:
			w *= 0.55
		if weather_name in sp["active_weathers"]:
			w *= 1.45
		if lure_id != "" and sp["best_lure"] == lure_id:
			w *= 1.60
		if in_hotspot:
			if sp["rarity"] == "Rare":
				w *= 2.4
			elif sp["rarity"] == "Legendary":
				w *= 3.2
			elif sp["rarity"] == "Uncommon":
				w *= 1.4
		weights.append(w)
		total += w

	var roll := randf() * total
	var acc := 0.0
	for i in range(pool.size()):
		acc += weights[i]
		if roll <= acc:
			return pool[i]
	return pool[pool.size() - 1]


func generate_catch_instance(sp: Dictionary, in_hotspot: bool, sonar_bonus: float = 0.0) -> Dictionary:
	# Size distribution: Small (22%), Normal (54%), Trophy (17%), Giant (7%)
	var r := randf() + (0.08 if in_hotspot else 0.0) + sonar_bonus * 0.12
	var frac := 0.5
	var size_tier := "Normal"
	if r < 0.22:
		size_tier = "Small"
		frac = randf_range(0.0, 0.26)
	elif r < 0.76:
		size_tier = "Normal"
		frac = randf_range(0.26, 0.72)
	elif r < 0.94:
		size_tier = "Trophy"
		frac = randf_range(0.72, 0.90)
	else:
		size_tier = "Giant"
		frac = randf_range(0.90, 1.04)

	var weight_kg := snappedf(lerpf(float(sp["min_kg"]), float(sp["max_kg"]), frac), 0.01)
	var length_cm := snappedf(lerpf(float(sp["min_cm"]), float(sp["max_cm"]), frac), 0.1)
	weight_kg = maxf(0.05, weight_kg)
	length_cm = maxf(6.0, length_cm)

	# Natural rare morph roll (boosted gently in hotspots & with sonar)
	var morph_roll := randf()
	var morph_boost := (1.55 if in_hotspot else 1.0) * (1.0 + sonar_bonus)
	var chosen_morph: Dictionary = MORPHS[0]
	var rare_acc := 0.0
	for i in range(1, MORPHS.size()):
		rare_acc += float(MORPHS[i]["chance"]) * morph_boost
		if morph_roll < rare_acc:
			chosen_morph = MORPHS[i]
			break

	var size_mult := 1.0
	match size_tier:
		"Small": size_mult = 0.78
		"Normal": size_mult = 1.0
		"Trophy": size_mult = 1.55
		"Giant": size_mult = 2.25

	var value := maxi(5, int(round(float(sp["base_value"]) * size_mult * float(chosen_morph["value_mult"]))))
	return {
		"species_id": sp["id"],
		"name": sp["name"],
		"scientific_name": sp["scientific_name"],
		"biome": sp["biome"],
		"archetype": sp["archetype"],
		"tint": sp["tint"],
		"rarity": sp["rarity"],
		"weight_kg": weight_kg,
		"length_cm": length_cm,
		"size_tier": size_tier,
		"morph_id": chosen_morph["id"],
		"morph_label": chosen_morph["label"],
		"morph_shader_mode": chosen_morph["shader_mode"],
		"value": value,
		"timestamp": int(Time.get_unix_time_from_system())
	}
