extends SceneTree
## High-Resolution Marketing Source Frame Capture (exact 720x1280 native portrait via SubViewport)
## Saves clean source gameplay screenshots to marketing/remotion/public/screens/ for Remotion Play Store assets & videos.

const OUT_DIR := "c:/Wild Fishing/marketing/remotion/public/screens"

var _vp: SubViewport

func _init() -> void:
	call_deferred("_capture_all")


func _wait_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	if img != null:
		var path := OUT_DIR + "/" + filename
		img.save_png(path)
		print("[MKT CAPTURED %dx%d] %s" % [img.get_width(), img.get_height(), path])


func _capture_all() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	_vp = SubViewport.new()
	_vp.size = Vector2i(720, 1280)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.handle_input_locally = true
	root.add_child(_vp)

	var sm := root.get_node("SaveManager")
	var gdb := root.get_node("GameDatabase")
	sm.set_setting("onboarding_done", true)
	sm.data["coins"] = 2850
	sm.data["unlocked_biomes"] = ["emerald_river", "misty_lake", "mangrove_estuary", "coral_coast"]
	sm.data["gear"]["boats"] = 0
	sm.data["gear"]["rods"] = 2
	sm.data["gear"]["reels"] = 2
	sm.data["gear"]["sonars"] = 2
	sm.data["brass_lantern"] = true

	var main_scene := load("res://scenes/game/MainGame.tscn") as PackedScene
	var main_inst := main_scene.instantiate()
	_vp.add_child(main_inst)
	var world = main_inst.world
	await _wait_frames(18)

	# 1. Bright Morning Emerald River Hero Shot (Rowboat + Sunbeams + Clear Swimming Silhouettes)
	world.load_biome("emerald_river")
	world.boat_x = 960.0
	world.time_index = 0 # Morning
	world.weather_index = 0 # Clear
	world._compute_environment_targets(true)
	await _wait_frames(22)
	await _snap("01_emerald_day.png")

	# 2. Aiming & Sonar + Bite Strike (!) in Misty Pine Lake
	sm.data["gear"]["boats"] = 2
	world.load_biome("misty_lake")
	world.boat_x = 1100.0
	world.time_index = 1 # Noon
	world._compute_environment_targets(true)
	world.trigger_sonar_ping()
	world.lure_pos = Vector2(world.boat_x + 125.0, world.WATER_Y + 215.0)
	world.fishing_state = "BITE_WINDOW"
	world._strike_window_timer = 1.25
	world.state_changed.emit("BITE_WINDOW")
	await _wait_frames(14)
	await _snap("03_aiming_sonar.png")
	world.cancel_fishing_silently()

	# 3. Misty Lake Clean Scenic Shot (for 4-biome video)
	await _wait_frames(12)
	await _snap("10_lake_world.png")

	# 4. Mangrove Estuary Clean Scenic Shot (for 4-biome video)
	world.load_biome("mangrove_estuary")
	world.boat_x = 1280.0
	world.time_index = 0
	world._compute_environment_targets(true)
	await _wait_frames(16)
	await _snap("09_mangrove_world.png")

	# 5. Tropical Coral Coast Active Reel Tension Duel (Expedition Boat!)
	sm.data["gear"]["boats"] = 3
	world.load_biome("coral_coast")
	world.boat_x = 1420.0
	world.time_index = 1 # Bright sunlit coral coast
	world._compute_environment_targets(true)
	await _wait_frames(14)
	if world.fishes.size() > 0:
		var target_f = world.fishes[0]
		target_f.position = Vector2(world.boat_x + 130.0, world.WATER_Y + 275.0)
		world._begin_reel_duel(target_f)
		world.set_reeling(true)
	await _wait_frames(14)
	await _snap("02_coral_duel.png")
	world.cancel_fishing_silently()
	await _wait_frames(6)

	# 6. Trophy Catch Result Modal (Golden Morph Mahi-Mahi)
	var sp = gdb.get_species("mahi_mahi")
	var sample_catch = gdb.generate_catch_instance(sp, true, 0.35)
	sample_catch["morph_id"] = "golden"
	sample_catch["morph_label"] = "Golden Morph"
	sample_catch["morph_shader_mode"] = 3
	sample_catch["size_tier"] = "Giant"
	var rec = sm.record_catch(sample_catch, false)
	sm.add_to_aquarium(sample_catch)
	sm.add_to_cooler(sample_catch)
	for sid in ["rainbow_trout", "largemouth_bass", "northern_pike", "emperor_angelfish", "bluefin_tuna", "barramundi", "salmon_chinook"]:
		var sp2 = gdb.get_species(sid)
		if not sp2.is_empty():
			var c2 = gdb.generate_catch_instance(sp2, true, 0.15)
			sm.record_catch(c2, false)
			sm.add_to_aquarium(c2)
			sm.add_to_cooler(c2)

	main_inst.modals.open_catch_result(sample_catch, rec)
	await _wait_frames(14)
	await _snap("04_trophy_catch.png")

	# 7. Interactive Fishpedia Modal
	main_inst.modals._selected_fishpedia_biome = "emerald_river"
	main_inst.modals._selected_fishpedia_species = "rainbow_trout"
	main_inst.modals.open_fishpedia()
	await _wait_frames(14)
	await _snap("05_fishpedia.png")

	# 8. Live Personal Aquarium
	main_inst.modals.open_aquarium()
	await _wait_frames(20)
	await _snap("06_aquarium.png")

	# 9. Harbor Pier Market Modal (Boat Cooler +20% Bonus, Bounty, Paints)
	main_inst.modals.open_harbor_dock(true)
	await _wait_frames(14)
	await _snap("07_harbor_pier.png")

	# 10. Night Harbor World with Crescent Moon, Stars, Wooden Pier Lantern & Brass Bow Lantern
	main_inst.modals.close_modal()
	world.load_biome("emerald_river")
	world.boat_x = 395.0
	world.time_index = 3 # Night (Crescent Moon + Stars + Warm Lanterns!)
	world.weather_index = 0
	world._compute_environment_targets(true)
	await _wait_frames(24)
	await _snap("08_night_harbor.png")

	# Clean up save files so player starts fresh
	main_inst.queue_free()
	await _wait_frames(4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sm.SAVE_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sm.SAVE_BAK))
	print("=== MARKETING SOURCE SCREENS CAPTURED ===")
	quit(0)
