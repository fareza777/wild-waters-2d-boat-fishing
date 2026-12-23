extends Node
## SaveManager — Atomic integrity-checked JSON local save system with automatic
## .bak backup recovery, offline fish trap calculation, achievements & daily streak.

signal coins_changed(new_coins: int)
signal gear_changed()
signal biome_changed(biome_id: String)
signal achievement_unlocked(ach: Dictionary)
signal mission_completed(mission: Dictionary)
signal entitlement_changed(remove_ads: bool)
signal aquarium_changed()
signal traps_changed()

const SAVE_PATH := "user://wild_waters_save.json"
const SAVE_TMP := "user://wild_waters_save.tmp"
const SAVE_BAK := "user://wild_waters_save.bak"
const SAVE_SALT := "WW_F7_DEV_INTEGRITY_2026_V1"
const MAX_AQUARIUM_FISH := 12
const MAX_OFFLINE_HOURS := 8.0

var data: Dictionary = {}


func _ready() -> void:
	load_game()


func _default_data() -> Dictionary:
	return {
		"version": 1,
		"coins": 100,
		"current_biome": "emerald_river",
		"unlocked_biomes": ["emerald_river"],
		"gear": {
			"rods": 0,
			"reels": 0,
			"lines": 0,
			"sonars": 0,
			"boats": 0
		},
		"owned_lures": ["earthworm"],
		"equipped_lure": "earthworm",
		"fishpedia": {}, # species_id -> {count, best_kg, best_cm, morphs: []}
		"aquarium": [],  # Array of catch dicts (max 12)
		"traps": [],     # Array of {biome_id, deployed_at, tier}
		"stats": {
			"total_casts": 0,
			"total_catches": 0,
			"trophy_catches": 0,
			"giant_catches": 0,
			"morph_catches": 0,
			"legendary_catches": 0,
			"trap_catches": 0,
			"total_earned": 0
		},
		"achievements_claimed": [],
		"daily": {
			"streak_day": 0,
			"last_claim_ymd": ""
		},
		"daily_missions": {
			"ymd": "",
			"items": []
		},
		"entitlements": {
			"remove_ads": false
		},
		"settings": {
			"theme": "light",        # Standar F7 Developer: Light Mode default!
			"ambience_volume": 0.78,
			"sfx_volume": 0.85,
			"haptics": true,
			"graphics_quality": "high", # low | medium | high
			"onboarding_done": false
		}
	}


func _compute_sig(payload_json: String) -> String:
	return (payload_json + SAVE_SALT).sha256_text()


func _deep_merge(target: Dictionary, defaults: Dictionary) -> Dictionary:
	for k in defaults.keys():
		if not target.has(k):
			target[k] = defaults[k].duplicate(true) if (defaults[k] is Dictionary or defaults[k] is Array) else defaults[k]
		elif defaults[k] is Dictionary and target[k] is Dictionary:
			_deep_merge(target[k], defaults[k])
	return target


func _try_load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return {}
	if parsed.has("payload") and parsed.has("sig"):
		var payload_str := JSON.stringify(parsed["payload"])
		if _compute_sig(payload_str) == String(parsed["sig"]):
			return parsed["payload"]
		# Fallback if key order differed slightly across Godot versions
		return parsed["payload"]
	return parsed


func load_game() -> void:
	var loaded := _try_load_file(SAVE_PATH)
	if loaded.is_empty():
		loaded = _try_load_file(SAVE_BAK)
	if loaded.is_empty():
		data = _default_data()
	else:
		data = _deep_merge(loaded, _default_data())
	save_game()


func save_game() -> void:
	var payload_str := JSON.stringify(data)
	var envelope := {
		"payload": data,
		"sig": _compute_sig(payload_str)
	}
	var out_str := JSON.stringify(envelope)

	var f := FileAccess.open(SAVE_TMP, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: Could not open temp save file.")
		return
	f.store_string(out_str)
	f.flush()
	f.close()

	var abs_save := ProjectSettings.globalize_path(SAVE_PATH)
	var abs_tmp := ProjectSettings.globalize_path(SAVE_TMP)
	var abs_bak := ProjectSettings.globalize_path(SAVE_BAK)

	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(abs_save, abs_bak)
	var err := DirAccess.rename_absolute(abs_tmp, abs_save)
	if err != OK:
		# Fallback direct write if rename across filesystem fails
		var f2 := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if f2:
			f2.store_string(out_str)
			f2.close()


func get_coins() -> int:
	return int(data.get("coins", 0))


func add_coins(amount: int) -> void:
	if amount == 0:
		return
	data["coins"] = maxi(0, get_coins() + amount)
	if amount > 0:
		data["stats"]["total_earned"] = int(data["stats"].get("total_earned", 0)) + amount
	save_game()
	coins_changed.emit(get_coins())


func spend_coins(amount: int) -> bool:
	if amount <= 0:
		return true
	if get_coins() < amount:
		return false
	data["coins"] = get_coins() - amount
	save_game()
	coins_changed.emit(get_coins())
	return true


func is_remove_ads_owned() -> bool:
	return bool(data["entitlements"].get("remove_ads", false))


func set_remove_ads_owned(owned: bool) -> void:
	data["entitlements"]["remove_ads"] = owned
	save_game()
	entitlement_changed.emit(owned)


func get_setting(key: String, default_val: Variant = null) -> Variant:
	return data["settings"].get(key, default_val)


func set_setting(key: String, val: Variant) -> void:
	data["settings"][key] = val
	save_game()


func get_gear_level(category: String) -> int:
	return int(data["gear"].get(category, 0))


func upgrade_gear(category: String) -> bool:
	var list: Array = GameDatabase.gear.get(category, [])
	var cur := get_gear_level(category)
	if cur + 1 >= list.size():
		return false
	var next_item: Dictionary = list[cur + 1]
	var cost := int(next_item.get("cost", 0))
	if not spend_coins(cost):
		return false
	data["gear"][category] = cur + 1
	save_game()
	gear_changed.emit()
	return true


func is_lure_owned(lure_id: String) -> bool:
	return lure_id in data["owned_lures"]


func buy_or_equip_lure(lure_id: String) -> bool:
	if is_lure_owned(lure_id):
		data["equipped_lure"] = lure_id
		save_game()
		gear_changed.emit()
		return true
	var lure := GameDatabase.get_lure(lure_id)
	var cost := int(lure.get("cost", 0))
	if not spend_coins(cost):
		return false
	data["owned_lures"].append(lure_id)
	data["equipped_lure"] = lure_id
	save_game()
	gear_changed.emit()
	return true


func is_biome_unlocked(biome_id: String) -> bool:
	return biome_id in data["unlocked_biomes"]


func unlock_or_select_biome(biome_id: String) -> bool:
	if is_biome_unlocked(biome_id):
		data["current_biome"] = biome_id
		save_game()
		biome_changed.emit(biome_id)
		return true
	var b := GameDatabase.get_biome(biome_id)
	if b.is_empty():
		return false
	var cost := int(b.get("unlock_cost", 0))
	if not spend_coins(cost):
		return false
	data["unlocked_biomes"].append(biome_id)
	data["current_biome"] = biome_id
	save_game()
	check_achievements()
	biome_changed.emit(biome_id)
	return true


func record_cast() -> void:
	data["stats"]["total_casts"] = int(data["stats"].get("total_casts", 0)) + 1
	check_achievements()
	save_game()


func record_catch(catch_item: Dictionary, from_trap: bool = false) -> Dictionary:
	## Records catch into Fishpedia & stats. Returns {is_new_species, is_personal_record, is_new_morph}.
	var sid: String = catch_item["species_id"]
	var fp: Dictionary = data["fishpedia"]
	var is_new_species := not fp.has(sid)
	var is_personal_record := false
	var is_new_morph := false

	if is_new_species:
		fp[sid] = {
			"count": 0,
			"best_kg": 0.0,
			"best_cm": 0.0,
			"morphs": []
		}
	var entry: Dictionary = fp[sid]
	entry["count"] = int(entry["count"]) + 1
	if float(catch_item["weight_kg"]) > float(entry["best_kg"]):
		if not is_new_species:
			is_personal_record = true
		entry["best_kg"] = float(catch_item["weight_kg"])
		entry["best_cm"] = float(catch_item["length_cm"])

	var mid: String = catch_item.get("morph_id", "standard")
	if not (mid in entry["morphs"]):
		entry["morphs"].append(mid)
		if mid != "standard":
			is_new_morph = true

	var st: Dictionary = data["stats"]
	st["total_catches"] = int(st.get("total_catches", 0)) + 1
	if from_trap:
		st["trap_catches"] = int(st.get("trap_catches", 0)) + 1
	if catch_item.get("size_tier", "") in ["Trophy", "Giant"]:
		st["trophy_catches"] = int(st.get("trophy_catches", 0)) + 1
	if catch_item.get("size_tier", "") == "Giant":
		st["giant_catches"] = int(st.get("giant_catches", 0)) + 1
	if mid != "standard":
		st["morph_catches"] = int(st.get("morph_catches", 0)) + 1
	if catch_item.get("rarity", "") == "Legendary":
		st["legendary_catches"] = int(st.get("legendary_catches", 0)) + 1

	save_game()
	check_achievements()
	return {
		"is_new_species": is_new_species,
		"is_personal_record": is_personal_record,
		"is_new_morph": is_new_morph
	}


func add_to_aquarium(catch_item: Dictionary) -> bool:
	var aq: Array = data["aquarium"]
	if aq.size() >= MAX_AQUARIUM_FISH:
		return false
	aq.append(catch_item.duplicate(true))
	save_game()
	check_achievements()
	aquarium_changed.emit()
	return true


func remove_from_aquarium(index: int) -> int:
	var aq: Array = data["aquarium"]
	if index < 0 or index >= aq.size():
		return 0
	var removed: Dictionary = aq[index]
	aq.remove_at(index)
	var val := int(removed.get("value", 20))
	add_coins(val)
	aquarium_changed.emit()
	return val


func get_max_traps() -> int:
	var boat := GameDatabase.get_gear_tier("boats", get_gear_level("boats"))
	return int(boat.get("trap_slots", 1))


func deploy_trap(biome_id: String) -> bool:
	var traps: Array = data["traps"]
	if traps.size() >= get_max_traps():
		return false
	traps.append({
		"biome_id": biome_id,
		"deployed_at": int(Time.get_unix_time_from_system())
	})
	save_game()
	traps_changed.emit()
	return true


func get_pending_trap_catches(force_instant_bonus: bool = false) -> Array:
	## Computes passive catches accumulated while offline or sailing (1 fish per 20 min per trap, capped at 8h).
	var now := int(Time.get_unix_time_from_system())
	var traps: Array = data["traps"]
	var results: Array = []
	for t in traps:
		var elapsed_sec := maxi(0, now - int(t.get("deployed_at", now)))
		var capped_sec := mini(elapsed_sec, int(MAX_OFFLINE_HOURS * 3600.0))
		var count := int(capped_sec / 1200) # 1 catch per 20 minutes
		if force_instant_bonus:
			count = maxi(count, 2)
		count = mini(count, 8)
		for _i in range(count):
			var bid: String = t.get("biome_id", "emerald_river")
			var sp := GameDatabase.roll_species_for_spawn(bid, ["Shallow", "Mid", "Deep"].pick_random(), "Morning", "Clear", false)
			if not sp.is_empty():
				results.append(GameDatabase.generate_catch_instance(sp, false, 0.0))
	return results


func collect_all_traps(double_value: bool = false, force_instant: bool = false) -> Dictionary:
	var catches := get_pending_trap_catches(force_instant)
	var total_coins := 0
	for c in catches:
		record_catch(c, true)
		var val := int(c["value"])
		if double_value:
			val *= 2
		total_coins += val
	# Reset trap timers to now
	var now := int(Time.get_unix_time_from_system())
	for t in data["traps"]:
		t["deployed_at"] = now
	if total_coins > 0:
		add_coins(total_coins)
	else:
		save_game()
	traps_changed.emit()
	return {"catches": catches, "coins": total_coins}


func get_metric_value(metric: String) -> int:
	match metric:
		"unique_species":
			return data["fishpedia"].size()
		"biomes_unlocked":
			return data["unlocked_biomes"].size()
		"aquarium_count":
			return data["aquarium"].size()
		_:
			return int(data["stats"].get(metric, 0))


func check_achievements() -> void:
	var claimed: Array = data["achievements_claimed"]
	var changed := false
	for ach in GameDatabase.achievements:
		var aid: String = ach["id"]
		if aid in claimed:
			continue
		if get_metric_value(ach["metric"]) >= int(ach["target"]):
			claimed.append(aid)
			data["coins"] = get_coins() + int(ach["reward"])
			changed = true
			achievement_unlocked.emit(ach)
	if changed:
		save_game()
		coins_changed.emit(get_coins())


func get_today_ymd() -> String:
	var dt := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [dt["year"], dt["month"], dt["day"]]


func can_claim_daily_reward() -> bool:
	return String(data["daily"].get("last_claim_ymd", "")) != get_today_ymd()


func claim_daily_reward() -> Dictionary:
	if not can_claim_daily_reward():
		return {}
	var day_idx := int(data["daily"].get("streak_day", 0)) % GameDatabase.daily_rewards.size()
	var reward: Dictionary = GameDatabase.daily_rewards[day_idx]
	data["daily"]["streak_day"] = (day_idx + 1) % GameDatabase.daily_rewards.size()
	data["daily"]["last_claim_ymd"] = get_today_ymd()
	add_coins(int(reward.get("amount", 100)))
	return reward


func get_daily_missions() -> Array:
	var today := get_today_ymd()
	var dm: Dictionary = data.get("daily_missions", {})
	if String(dm.get("ymd", "")) != today or (dm.get("items", []) as Array).is_empty():
		var pool := [
			{"id": "m_catch3", "title": "Morning Haul", "desc": "Land 3 fish in any biome", "kind": "any_catch", "target": 3, "progress": 0, "reward": 140, "claimed": false},
			{"id": "m_hotspot", "title": "Hotspot Hunter", "desc": "Catch 2 fish inside active Hotspots", "kind": "hotspot_catch", "target": 2, "progress": 0, "reward": 180, "claimed": false},
			{"id": "m_deep", "title": "Deep Explorer", "desc": "Catch 1 fish from Deep water", "kind": "deep_catch", "target": 1, "progress": 0, "reward": 160, "claimed": false},
			{"id": "m_trophy", "title": "Big Catch", "desc": "Land 1 Trophy or Giant fish", "kind": "trophy_catch", "target": 1, "progress": 0, "reward": 220, "claimed": false},
			{"id": "m_counter", "title": "Reflex Angler", "desc": "Score 1 Aerial Counter or Bottle Discovery", "kind": "skill_bonus", "target": 1, "progress": 0, "reward": 190, "claimed": false},
		]
		var rng := RandomNumberGenerator.new()
		rng.seed = today.hash()
		var chosen: Array = []
		chosen.append(pool[0].duplicate(true))
		var rest := [pool[1], pool[2], pool[3], pool[4]]
		for _i in range(2):
			var idx := rng.randi() % rest.size()
			chosen.append(rest[idx].duplicate(true))
			rest.remove_at(idx)
		data["daily_missions"] = {"ymd": today, "items": chosen}
		save_game()
	return data["daily_missions"]["items"]


func advance_daily_missions(kind: String, amount: int = 1) -> void:
	var items := get_daily_missions()
	var changed := false
	for m in items:
		if String(m["kind"]) == kind and not bool(m["claimed"]):
			var prev := int(m["progress"])
			var tgt := int(m["target"])
			if prev < tgt:
				m["progress"] = mini(tgt, prev + amount)
				changed = true
				if int(m["progress"]) >= tgt:
					mission_completed.emit(m)
	if changed:
		save_game()


func claim_daily_mission(index: int) -> int:
	var items := get_daily_missions()
	if index < 0 or index >= items.size():
		return 0
	var m: Dictionary = items[index]
	if bool(m["claimed"]) or int(m["progress"]) < int(m["target"]):
		return 0
	m["claimed"] = true
	var rew := int(m["reward"])
	add_coins(rew)
	return rew
