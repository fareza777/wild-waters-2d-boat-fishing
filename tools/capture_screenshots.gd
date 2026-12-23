extends SceneTree
## Live Visual Screenshot Capture Script for Wild Waters: 2D Boat Fishing
## Launches real rendered scenes (1280x720) and saves PNG screenshots for inspection.

const OUT_DIR := "C:/Users/ASUS/.gemini/antigravity/brain/35982657-91fc-4772-82c8-f59fc2864f9f/screenshots"

func _init() -> void:
	call_deferred("_capture_all")


func _wait_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		var path := OUT_DIR + "/" + filename
		img.save_png(path)
		print("[CAPTURED] " + path)


func _capture_all() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	DisplayServer.window_set_size(Vector2i(540, 960))

	var sm := root.get_node("SaveManager")
	var gdb := root.get_node("GameDatabase")
	# Mark onboarding done temporarily for clean gameplay shots, and add sample Fishpedia & Aquarium entries
	sm.set_setting("onboarding_done", true)

	# 1. DualSplash (Opening Cinematic Movie Frame!)
	var splash_scene := load("res://scenes/splash/DualSplash.tscn") as PackedScene
	var splash_inst := splash_scene.instantiate()
	root.add_child(splash_inst)
	await _wait_frames(32)
	await _snap("01_title_splash.png")
	splash_inst.queue_free()
	await _wait_frames(4)

	# 2. MainGame — Emerald River Night with Glowing Boat Bow Lantern + Baitfish!
	var main_scene := load("res://scenes/game/MainGame.tscn") as PackedScene
	var main_inst := main_scene.instantiate()
	root.add_child(main_inst)
	main_inst.world.time_index = 3 # Night with glowing amber lantern + stars + moon!
	main_inst.world._compute_environment_targets(true)
	await _wait_frames(20)
	await _snap("02_emerald_river_gameplay.png")
	main_inst.world.time_index = 0 # Back to Morning daylight for remaining shots
	main_inst.world._compute_environment_targets(true)

	# 3. MainGame — Timed BITE STRIKE (!) Window + Sonar
	var world = main_inst.world
	world.trigger_sonar_ping()
	world.lure_pos = Vector2(world.boat_x + 115.0, world.WATER_Y + 190.0)
	world.fishing_state = "BITE_WINDOW"
	world._strike_window_timer = 1.2
	world.state_changed.emit("BITE_WINDOW")
	await _wait_frames(12)
	await _snap("03_aiming_and_sonar.png")

	# 4. MainGame — Physical Reel Tension Duel in Tropical Coral Coast!
	world.cancel_fishing_silently()
	sm.data["unlocked_biomes"] = ["emerald_river", "misty_lake", "mangrove_estuary", "coral_coast"]
	sm.data["gear"]["boats"] = 3
	world.load_biome("coral_coast")
	await _wait_frames(12)
	if world.fishes.size() > 0:
		var target_f = world.fishes[0]
		target_f.position = Vector2(world.boat_x + 120.0, world.WATER_Y + 280.0)
		world._begin_reel_duel(target_f)
		world.set_reeling(true)
	await _wait_frames(14)
	await _snap("04_coral_coast_reel_duel.png")
	world.cancel_fishing_silently()
	await _wait_frames(6)

	# 5. Catch Result Modal (with Golden Morph Mahi-Mahi!)
	var sp = gdb.get_species("mahi_mahi")
	var sample_catch = gdb.generate_catch_instance(sp, true, 0.3)
	sample_catch["morph_id"] = "golden"
	sample_catch["morph_label"] = "Golden Morph"
	sample_catch["morph_shader_mode"] = 3
	sample_catch["size_tier"] = "Trophy"
	var rec = sm.record_catch(sample_catch, false)
	sm.add_to_aquarium(sample_catch)
	# Also seed a few more species for Fishpedia & Aquarium showcase
	for sid in ["rainbow_trout", "largemouth_bass", "northern_pike", "emperor_angelfish", "bluefin_tuna", "barramundi"]:
		var sp2 = gdb.get_species(sid)
		if not sp2.is_empty():
			var c2 = gdb.generate_catch_instance(sp2, true, 0.1)
			sm.record_catch(c2, false)
			sm.add_to_aquarium(c2)

	main_inst.modals.open_catch_result(sample_catch, rec)
	await _wait_frames(12)
	await _snap("05_catch_result_modal.png")

	# 6. Interactive Fishpedia Modal (Light Mode + Justified text)
	main_inst.modals._selected_fishpedia_biome = "emerald_river"
	main_inst.modals._selected_fishpedia_species = "rainbow_trout"
	main_inst.modals.open_fishpedia()
	await _wait_frames(12)
	await _snap("06_fishpedia_light_mode.png")

	# 7. Live Personal Aquarium Showcase (with horizontal swipe controls!)
	main_inst.modals.open_aquarium()
	await _wait_frames(18)
	await _snap("07_personal_aquarium.png")

	# 8. Settings & About
	main_inst.modals.open_settings_and_about()
	await _wait_frames(12)
	await _snap("08_boats_shop.png")

	# 9-13. Full Modal Text-Overlap Audit Shots
	main_inst.modals.open_daily_rewards()
	await _wait_frames(10)
	await _snap("09_daily_missions.png")

	main_inst.modals.open_shop(0)
	await _wait_frames(10)
	await _snap("10_shop_gear.png")

	main_inst.modals.open_shop(2)
	await _wait_frames(10)
	await _snap("11_shop_lures.png")

	main_inst.modals.open_biomes()
	await _wait_frames(10)
	await _snap("12_biomes.png")

	main_inst.modals.open_achievements()
	await _wait_frames(10)
	await _snap("13_achievements.png")

	# 14. Harbor Pier & Market Modal (Cooler, Specimen Bounty & Boat Paint!)
	sm.add_to_cooler(sample_catch)
	main_inst.modals.open_harbor_dock(true)
	await _wait_frames(10)
	await _snap("14_harbor_pier_modal.png")

	# 15. Physical Wooden Harbor Pier with Boat Docked + Night Lantern + Diorama Foreground!
	main_inst.modals.close_modal()
	world.load_biome("emerald_river")
	world.boat_x = 390.0
	world.time_index = 2 # Dusk warm lantern!
	world._compute_environment_targets(true)
	await _wait_frames(20)
	await _snap("15_harbor_pier_world.png")

	# Restore clean fresh user save so player starts fresh
	main_inst.queue_free()
	await _wait_frames(4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sm.SAVE_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sm.SAVE_BAK))
	print("=== SCREENSHOTS CAPTURED SUCCESSFULLY ===")
	quit(0)
