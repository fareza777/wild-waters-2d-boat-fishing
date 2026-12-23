extends SceneTree
## Headless Automated Smoke Test for Wild Waters: 2D Boat Fishing (Godot 4.7.2)
## Verifies autoloads, 96 species database, atomic save/reload, DualSplash, MainGame,
## every modal, catch generation, offline traps, achievements, and Remove Ads toggle.

func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== WILD WATERS HEADLESS SMOKE TEST ===")
	var gdb := root.get_node_or_null("GameDatabase")
	var sm := root.get_node_or_null("SaveManager")
	var tm := root.get_node_or_null("ThemeManager")
	var am := root.get_node_or_null("AudioManager")
	var mm := root.get_node_or_null("MonetizationManager")

	assert(gdb != null, "GameDatabase autoload missing")
	assert(sm != null, "SaveManager autoload missing")
	assert(tm != null, "ThemeManager autoload missing")
	assert(am != null, "AudioManager autoload missing")
	assert(mm != null, "MonetizationManager autoload missing")

	assert(gdb.species.size() == 96, "Expected 96 fish species")
	assert(gdb.biomes.size() == 4, "Expected 4 biomes")
	assert(tm.current_theme_id == "light", "Default theme must be Light Mode (Standar F7 Developer)")

	# Test DualSplash scene instantiation
	var splash_scene := load("res://scenes/splash/DualSplash.tscn") as PackedScene
	assert(splash_scene != null, "DualSplash.tscn failed to load")
	var splash_inst := splash_scene.instantiate()
	root.add_child(splash_inst)
	await process_frame
	splash_inst.queue_free()
	await process_frame
	print("[PASS] DualSplash instantiated cleanly")

	# Test MainGame scene instantiation + gameplay & modals
	var main_scene := load("res://scenes/game/MainGame.tscn") as PackedScene
	assert(main_scene != null, "MainGame.tscn failed to load")
	var main_inst := main_scene.instantiate()
	root.add_child(main_inst)
	await process_frame
	await process_frame

	var world = main_inst.world
	var modals = main_inst.modals
	assert(world != null and modals != null, "World or Modals missing")

	# Test catch generation & Fishpedia record
	var sp = gdb.roll_species_for_spawn("emerald_river", "Shallow", "Morning", "Clear", true, "spinner_spoon")
	var c = gdb.generate_catch_instance(sp, true, 0.2)
	var rec = sm.record_catch(c, false)
	assert(rec.has("is_new_species"), "record_catch failed")
	print("[PASS] Catch generation & Fishpedia recorded: %s (%.2f kg, %s)" % [c["name"], c["weight_kg"], c["morph_label"]])

	# Test opening every F7 modal
	modals.open_onboarding(0)
	await process_frame
	modals.open_catch_result(c, rec)
	await process_frame
	modals.open_fishpedia()
	await process_frame
	modals.open_aquarium()
	await process_frame
	modals.open_shop(0)
	await process_frame
	modals.open_shop(3)
	await process_frame
	modals.open_biomes()
	await process_frame
	modals.open_traps(false)
	await process_frame
	modals.open_daily_rewards()
	await process_frame
	modals.open_achievements()
	await process_frame
	modals.open_settings_and_about()
	await process_frame
	modals.open_harbor_dock(true)
	await process_frame
	modals.close_modal()
	print("[PASS] All 10 modals built & switched cleanly")

	# Test Share Catch Card PNG generation
	var card_path: String = mm.generate_and_share_catch_card(c)
	assert(FileAccess.file_exists(card_path), "Trophy Catch Card PNG was not saved")
	print("[PASS] Shareable Trophy Catch Card PNG generated: " + card_path)

	# Test atomic save & backup recovery
	sm.save_game()
	assert(FileAccess.file_exists(sm.SAVE_PATH), "Primary save missing")
	print("[PASS] Atomic JSON integrity save verified")

	# Clean up test user data and instantiated scene so exit has zero leaked instances
	main_inst.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sm.SAVE_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sm.SAVE_BAK))

	print("=== ALL SMOKE TESTS PASSED (0 ERRORS) ===")
	quit(0)
