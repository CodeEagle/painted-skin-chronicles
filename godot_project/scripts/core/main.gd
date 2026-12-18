extends Node
## Main Scene & Complete 6-Act Dual-POV Story Orchestrator for *Painted Skin: Taiyuan Nocturne* (《画皮·太原诡夜》)
## Act 1 (Solo Wang Sheng + Escort Beauty) -> Act 2 (Solo Wang Sheng Daoist Warning & Lattice Peek)
## -> Act 3 (Solo Wang Sheng Desolate Road Whisk & Midnight Heart-Rip)
## -> Act 4 (POV Switch to Solo Lady Chen -> 2-Hero Iron-Crown Daoist + Lady Chen South Courtyard Dual-Form Boss)
## -> Act 5 (Solo Lady Chen Rainy Market Mad Beggar's Trial)
## -> Act 6 (Solo Lady Chen Heart Restoration, Dawn Revival & Pu Songling's 《异史氏曰》)
## -> Post-Game Free Roam (4-Hero Reunion)!

var _active_scene: Node = null
var _tilt_shift_lens: HD2DTiltShiftLens = null
var _pause_menu: SteamPauseMenu = null
var _party_drawer: PartyStatusDrawer = null
var _cutscene_ui: CinematicCutsceneUI = null
var _touch_overlay: HD2DMobileTouchOverlay = null
var _is_capture_mode: bool = false


func _ready() -> void:
	_tilt_shift_lens = HD2DTiltShiftLens.new()
	_tilt_shift_lens.name = "HD2DTiltShiftLens"
	add_child(_tilt_shift_lens)

	_pause_menu = SteamPauseMenu.new()
	_pause_menu.return_town_requested.connect(func(): _load_market(false))
	_pause_menu.locale_changed.connect(_on_locale_changed)
	add_child(_pause_menu)

	_party_drawer = PartyStatusDrawer.new()
	_party_drawer.set_hud_button_visible(false)
	add_child(_party_drawer)

	_cutscene_ui = CinematicCutsceneUI.new()
	_cutscene_ui.cutscene_finished.connect(_on_cutscene_finished)
	_cutscene_ui.credits_continue_roam.connect(func(): _load_market(false))
	_cutscene_ui.credits_return_title.connect(_load_title)
	add_child(_cutscene_ui)

	_touch_overlay = HD2DMobileTouchOverlay.new()
	_touch_overlay.name = "MobileTouchOverlay"
	_touch_overlay.party_pressed.connect(func():
		if _party_drawer != null and _party_drawer.has_method("toggle_drawer"):
			_party_drawer.call("toggle_drawer")
	)
	_touch_overlay.pause_pressed.connect(func():
		if _pause_menu != null:
			if _pause_menu.is_open():
				_pause_menu.close_menu()
			else:
				_pause_menu.open_menu()
	)
	_touch_overlay.quick_road_pressed.connect(func():
		if GameState.current_scene_id == "road":
			_load_market(false)
		else:
			_load_road(false)
	)
	_touch_overlay.quick_battle_pressed.connect(func():
		_load_battle("painted_beauty", GameState.current_scene_id)
	)
	add_child(_touch_overlay)

	var args := OS.get_cmdline_user_args()
	if "--capture-demo" in args:
		_is_capture_mode = true
		_touch_overlay.set_capture_hidden(true)
		_run_capture_demo()
	else:
		GameState.detect_mobile_environment()
		var root_vp := get_viewport()
		if root_vp != null and not root_vp.size_changed.is_connected(_apply_responsive_mobile_scale):
			root_vp.size_changed.connect(_apply_responsive_mobile_scale)
		_apply_responsive_mobile_scale()
		_load_title()


func _apply_responsive_mobile_scale() -> void:
	## HD2D-MOBILE-PERF-01 & HD2D-MOBILE-LAYOUT-01:
	## Scales logical UI cleanly for Portrait & Landscape phones (zero ant-sized buttons!)
	## and lowers 3D WebGL2 render scale on mobile GPUs for silky 60 FPS while keeping Desktop 1.0x intact.
	if _is_capture_mode:
		return
	var root_win := get_tree().root
	if root_win == null:
		return
	var win_sz := DisplayServer.window_get_size()
	var w := float(maxi(1, win_sz.x))
	var h := float(maxi(1, win_sz.y))
	if OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
		var jw := float(JavaScriptBridge.eval("window.innerWidth || 0", true))
		var jh := float(JavaScriptBridge.eval("window.innerHeight || 0", true))
		if jw > 0.0 and jh > 0.0:
			w = jw
			h = jh

	var is_portrait := w < h
	var is_small_mobile := GameState.is_mobile_web or is_portrait or mini(int(w), int(h)) <= 620
	GameState.is_portrait_viewport = is_portrait
	if is_small_mobile and OS.has_feature("web"):
		GameState.is_mobile_web = true

	if not is_small_mobile:
		root_win.content_scale_factor = 1.0
		root_win.scaling_3d_scale = 1.0
		return

	if is_portrait:
		# Base 1920x1080 expand shrinks portrait 390x844 to 0.203x -> ~2.45x brings logical width to ~760px!
		# Keep scaling_3d_scale = 1.0 for razor-sharp native pixels (zero blurry downscale!).
		var target_logical_w := 760.0
		var base_scale := w / 1920.0
		var desired_scale := w / target_logical_w
		root_win.content_scale_factor = clampf(desired_scale / maxf(base_scale, 0.05), 1.85, 2.75)
		root_win.scaling_3d_scale = 1.0
	else:
		# Landscape phone (e.g. 844x390): lift logical UI by ~1.5x, keep 1.0 crisp 3D pixel scale!
		var target_logical_h := 680.0
		var base_scale_l := h / 1080.0
		var desired_scale_l := h / target_logical_h
		root_win.content_scale_factor = clampf(desired_scale_l / maxf(base_scale_l, 0.05), 1.25, 1.72)
		root_win.scaling_3d_scale = 1.0
	Engine.max_fps = 60


func _process(_delta: float) -> void:
	if _touch_overlay == null or _is_capture_mode:
		return
	var in_overworld := GameState.current_scene_id in ["market", "road"]
	var modal_blocked := (
		is_cutscene_playing()
		or (_party_drawer != null and _party_drawer.is_open())
		or (_pause_menu != null and _pause_menu.is_open())
		or get_tree().paused
	)
	if not modal_blocked and is_instance_valid(_active_scene):
		var dlg: Variant = _active_scene.get("_dialogue_ui")
		if dlg != null and is_instance_valid(dlg) and dlg.has_method("is_modal_open") and bool(dlg.call("is_modal_open")):
			modal_blocked = true
	_touch_overlay.set_overworld_active(in_overworld and not modal_blocked)


func is_cutscene_playing() -> bool:
	return _cutscene_ui != null and _cutscene_ui.is_playing()


func _clear_scene() -> void:
	if is_instance_valid(_active_scene):
		_active_scene.queue_free()
		_active_scene = null
	if _party_drawer != null and _party_drawer.is_open():
		_party_drawer.close_drawer()


func _refresh_active_world() -> void:
	if _party_drawer != null:
		_party_drawer.refresh()
	if not is_instance_valid(_active_scene):
		return
	if _active_scene.has_method("apply_act_atmosphere"):
		_active_scene.call("apply_act_atmosphere", GameState.story_act)
	if _active_scene.has_method("rebuild_active_party"):
		_active_scene.call("rebuild_active_party", true)
	elif _active_scene.has_method("_rebuild_active_party"):
		_active_scene.call("_rebuild_active_party")
	if _active_scene.has_method("refresh_act_staging"):
		_active_scene.call("refresh_act_staging")
	elif _active_scene.has_method("refresh_story_state"):
		_active_scene.call("refresh_story_state")
	if _active_scene.has_method("refresh_ui"):
		_active_scene.call("refresh_ui")


func _on_locale_changed() -> void:
	if _touch_overlay != null:
		_touch_overlay.set_locale_zh(GameState.locale == "zh")
	if _party_drawer != null:
		_party_drawer._refresh_ui_texts()
	if is_instance_valid(_active_scene) and _active_scene.has_method("_refresh_ui_texts"):
		_active_scene.call("_refresh_ui_texts")
	elif is_instance_valid(_active_scene) and _active_scene.has_method("_refresh_hud"):
		_active_scene.call("_refresh_hud")
	elif is_instance_valid(_active_scene) and _active_scene.has_method("refresh_ui"):
		_active_scene.call("refresh_ui")


func _load_title() -> void:
	_clear_scene()
	GameState.current_scene_id = "title"
	AdaptiveBGM.set_mood("title")
	if _tilt_shift_lens != null:
		_tilt_shift_lens.set_lens_mode("title", GameState.is_mobile_web, OS.has_feature("web"))
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(false)
	var title := TitleScreenScene.new()
	title.start_new_game.connect(func():
		GameState.reset_for_new_game()
		_load_market(true)
	)
	title.continue_game.connect(func():
		GameState.load_game()
		if GameState.current_scene_id == "road":
			_load_road(false)
		else:
			_load_market(false)
	)
	title.locale_toggled.connect(_on_locale_changed)
	add_child(title)
	_active_scene = title


func _load_market(play_prologue_if_unseen: bool = false) -> void:
	_clear_scene()
	GameState.current_scene_id = "market"
	AdaptiveBGM.set_mood("town")
	if _tilt_shift_lens != null:
		_tilt_shift_lens.set_lens_mode("overworld", GameState.is_mobile_web, OS.has_feature("web"))
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(true)
		_party_drawer.refresh()

	var market := TaiyuanMarketScene.new()
	if market.has_signal("enter_boss_battle"):
		market.connect("enter_boss_battle", func(): _load_battle("painted_beauty", "market"))
	if market.has_signal("enter_desolate_road"):
		market.connect("enter_desolate_road", func(): _load_road(false))
	elif market.has_signal("enter_temple_road"):
		market.connect("enter_temple_road", func(): _load_road(false))

	if market.has_signal("beauty_encounter_triggered"):
		market.connect("beauty_encounter_triggered", func():
			if _is_capture_mode:
				return
			if not GameState.has_flag("act1_met_beauty"):
				GameState.set_flag("act1_met_beauty", true)
				_start_cutscene("act1_meet_beauty")
			elif not GameState.has_flag("act1_study_hidden"):
				GameState.set_flag("act1_study_hidden", true)
				_start_cutscene("act1_study_and_wife_warning")
		)
	if market.has_signal("study_shelter_triggered"):
		market.connect("study_shelter_triggered", func():
			if not _is_capture_mode and not GameState.has_flag("act1_study_hidden"):
				GameState.set_flag("act1_study_hidden", true)
				_start_cutscene("act1_study_and_wife_warning")
		)
	if market.has_signal("daoist_warning_triggered"):
		market.connect("daoist_warning_triggered", func():
			if not _is_capture_mode:
				GameState.set_flag("daoist_warned_wang", true)
				_start_cutscene("act2_daoist_warning")
		)
	if market.has_signal("window_peek_triggered"):
		market.connect("window_peek_triggered", func():
			if not _is_capture_mode:
				GameState.set_flag("window_peek_seen", true)
				_start_cutscene("window_peek_climax")
		)
	if market.has_signal("midnight_terror_triggered"):
		market.connect("midnight_terror_triggered", func():
			if not _is_capture_mode:
				GameState.set_flag("whisk_hung", true)
				_start_cutscene("act3_midnight_heart_ripped")
		)
	if market.has_signal("beggar_trial_triggered"):
		market.connect("beggar_trial_triggered", func():
			if not _is_capture_mode:
				GameState.set_flag("beggar_found", true)
				_start_cutscene("act5_beggar_trial_intro")
		)
	if market.has_signal("heart_restoration_triggered"):
		market.connect("heart_restoration_triggered", func():
			if not _is_capture_mode:
				GameState.set_flag("heart_coughed_in", true)
				_start_cutscene("ending_epilogue")
		)

	add_child(market)
	_active_scene = market

	if not _is_capture_mode and play_prologue_if_unseen and GameState.story_act == "act1_morning_encounter" and not GameState.has_flag("prologue_seen"):
		GameState.set_flag("prologue_seen", true)
		_start_cutscene("opening_prologue")


func _load_road(post_specter_victory: bool = false) -> void:
	_clear_scene()
	GameState.current_scene_id = "road"
	AdaptiveBGM.set_mood("trail")
	if _tilt_shift_lens != null:
		_tilt_shift_lens.set_lens_mode("overworld", GameState.is_mobile_web, OS.has_feature("web"))
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(true)
		_party_drawer.refresh()

	var road := DesolateTempleRoadScene.new()
	if road.has_signal("return_to_market"):
		road.connect("return_to_market", func(): _load_market(false))
	elif road.has_signal("return_to_town"):
		road.connect("return_to_town", func(): _load_market(false))
	if road.has_signal("enter_boss_sanctum"):
		road.connect("enter_boss_sanctum", func(): _load_battle("painted_beauty", "road"))
	elif road.has_signal("enter_boss_courtyard"):
		road.connect("enter_boss_courtyard", func(): _load_battle("painted_beauty", "road"))
	if road.has_signal("encounter_triggered"):
		road.connect("encounter_triggered", func(eid: String): _load_battle(eid, "road"))
	if road.has_signal("brazier_banter_requested"):
		road.connect("brazier_banter_requested", func():
			if not _is_capture_mode:
				_start_cutscene("brazier_banter")
		)
	if road.has_signal("daoist_whisk_requested"):
		road.connect("daoist_whisk_requested", func():
			if not _is_capture_mode:
				GameState.set_flag("road_daoist_met", true)
				_start_cutscene("act3_kneel_for_whisk")
		)
	if road.has_signal("daoist_rally_requested"):
		road.connect("daoist_rally_requested", func():
			if not _is_capture_mode:
				GameState.set_flag("south_courtyard_found", true)
				_start_cutscene("act4_chen_seeks_daoist")
		)

	add_child(road)
	var defeated_arr: Variant = GameState.get("defeated_road_enemies")
	if typeof(defeated_arr) == TYPE_ARRAY and road.has_method("mark_enemy_defeated"):
		for def_id in defeated_arr:
			road.mark_enemy_defeated(str(def_id))
	_active_scene = road

	if not _is_capture_mode and post_specter_victory and not GameState.has_flag("specter_story_seen"):
		GameState.set_flag("specter_story_seen", true)
		_start_cutscene("specter_victory")


func _load_battle(enemy_id: String = "painted_beauty", return_to: String = "market") -> void:
	_clear_scene()
	GameState.current_scene_id = "battle"
	GameState.active_enemy_id = enemy_id
	GameState.return_scene_after_battle = return_to
	AdaptiveBGM.set_mood("battle")
	if _tilt_shift_lens != null:
		_tilt_shift_lens.set_lens_mode("battle", GameState.is_mobile_web, OS.has_feature("web"))
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(false)

	var battle := PaintedSkinBattleScene.new()
	battle.battle_finished.connect(_on_battle_finished)
	battle.return_to_market.connect(func():
		if GameState.return_scene_after_battle == "road":
			_load_road(false)
		else:
			_load_market(false)
	)
	battle.phase2_transform_requested.connect(func():
		if not _is_capture_mode and not GameState.has_flag("boss_p2_bark_seen"):
			GameState.set_flag("boss_p2_bark_seen", true)
			_cutscene_ui.play_cutscene("boss_phase2_bark")
	)
	add_child(battle)
	_active_scene = battle

	if not _is_capture_mode and (enemy_id == "painted_beauty" or enemy_id == "azure_yaksha") and not GameState.has_flag("boss_intro_seen"):
		GameState.set_flag("boss_intro_seen", true)
		_start_cutscene("boss_confrontation")


func _on_battle_finished(victory: bool, enemy_id: String) -> void:
	if victory and (enemy_id == "painted_beauty" or enemy_id == "azure_yaksha"):
		if not GameState.postgame_unlocked and GameState.story_act == "act4_chen_seeks_daoist_exorcism":
			_load_market(false)
			if not _is_capture_mode:
				_start_cutscene("act4_exorcism_gourd_scroll")
			return
		_load_market(false)
		return
	if GameState.return_scene_after_battle == "road":
		_load_road(victory and enemy_id == "grave_specter")
	else:
		_load_market(false)


func _start_cutscene(scene_key: String) -> void:
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(false)
	if is_instance_valid(_active_scene) and _active_scene.has_method("set_exploration_hud_visible"):
		_active_scene.call("set_exploration_hud_visible", false)
	_cutscene_ui.play_cutscene(scene_key)


func _on_cutscene_finished(scene_key: String) -> void:
	match scene_key:
		"act1_meet_beauty":
			GameState.escort_npc_id = "painted_beauty"
			GameState.quest_step = "act1_escort_study"
			GameState.save_game()
			_refresh_active_world()
		"act1_study_and_wife_warning":
			GameState.set_flag("act1_study_hidden", true)
			GameState.set_flag("act1_chen_warned", true)
			GameState.set_story_act("act2_market_warning_and_peek")
			GameState.save_game()
			_refresh_active_world()
		"act2_daoist_warning":
			GameState.set_flag("daoist_warned_wang", true)
			GameState.quest_step = "act2_peek_window"
			GameState.save_game()
			_refresh_active_world()
		"window_peek_climax":
			GameState.set_flag("window_peek_seen", true)
			GameState.set_story_act("act3_seek_whisk_midnight_terror")
			GameState.save_game()
			_refresh_active_world()
		"act3_kneel_for_whisk":
			GameState.add_key_item("whisk_talisman")
			GameState.set_flag("road_daoist_met", true)
			GameState.quest_step = "act3_hang_whisk"
			GameState.save_game()
			_refresh_active_world()
		"act3_midnight_heart_ripped":
			GameState.remove_key_item("whisk_talisman")
			GameState.set_flag("wang_heart_taken", true)
			GameState.set_flag("pov_switched_chen", true)
			GameState.set_story_act("act4_chen_seeks_daoist_exorcism")
			GameState.save_game()
			_load_market(false)
			return
		"act4_chen_seeks_daoist":
			GameState.set_flag("south_courtyard_found", true)
			GameState.quest_step = "act4_south_exorcism"
			GameState.grant_equipment_free("bronze_exorcism_mirror")
			GameState.set_active_party(["iron_daoist", "lady_chen"], true)
			GameState.save_game()
			_load_battle("painted_beauty", "road")
			return
		"act4_exorcism_gourd_scroll":
			GameState.add_key_item("painted_skin_scroll")
			GameState.add_key_item("demon_gourd")
			GameState.set_story_act("act5_beggar_trial")
			GameState.save_game()
			_load_market(false)
			return
		"act5_beggar_trial_intro":
			GameState.set_flag("beggar_struck_chen", true)
			_start_cutscene("act5_beggar_swallow_and_vanish")
			return
		"act5_beggar_swallow_and_vanish":
			GameState.set_flag("swallowed_phlegm_pill", true)
			GameState.set_flag("beggar_vanished_temple", true)
			GameState.set_story_act("act6_heart_restoration_epilogue")
			GameState.save_game()
			_refresh_active_world()
		"ending_epilogue":
			GameState.set_flag("epilogue_seen", true)
			GameState.set_flag("wang_revived_dawn", true)
			GameState.set_story_act("postgame_free_roam")
			GameState.save_game()
			if _party_drawer != null:
				_party_drawer.refresh()
			_cutscene_ui.show_epilogue_credits()
			return

	var in_overworld := GameState.current_scene_id in ["market", "road"]
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(in_overworld)
		_party_drawer.refresh()
	if is_instance_valid(_active_scene) and _active_scene.has_method("set_exploration_hud_visible"):
		_active_scene.call("set_exploration_hud_visible", true)


func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out_dir := ProjectSettings.globalize_path("res://../audit")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var full := out_dir.path_join(filename)
	img.save_png(full)
	print("CAPTURED: ", full)


func _run_capture_demo() -> void:
	var tag := "r5"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			tag = arg.substr(6)

	# 1. Capture Diegetic Live-3D Title Screen Diorama
	_load_title()
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is TitleScreenScene and _active_scene.has_method("setup_capture_pose"):
		(_active_scene as TitleScreenScene).setup_capture_pose()
	for _i in range(18):
		await get_tree().process_frame
	await _save_shot("godot_%s_title_screen.png" % tag)

	# 2. Capture Act 1 Dawn Mist — SOLO Wang Sheng + Painted Beauty Encounter (ZERO 4-hero conga!)
	GameState.reset_for_new_game()
	GameState.set_story_act("act1_morning_encounter")
	_load_market(false)
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is TaiyuanMarketScene:
		if _active_scene.has_method("setup_act1_solo_capture_pose"):
			_active_scene.call("setup_act1_solo_capture_pose")
		elif _active_scene.has_method("setup_act1_capture_pose"):
			_active_scene.call("setup_act1_capture_pose")
		elif _active_scene.has_method("setup_capture_pose"):
			_active_scene.call("setup_capture_pose")
	for _i in range(18):
		await get_tree().process_frame
	await _save_shot("godot_%s_act1_solo_wang_sheng.png" % tag)

	# 2b. Capture Stone Bridge Walk Proof (Wang Sheng walking cleanly over arched Taiyuan bridge apex!)
	_load_market(false)
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is TaiyuanMarketScene and _active_scene.has_method("setup_bridge_walk_capture_pose"):
		_active_scene.call("setup_bridge_walk_capture_pose")
	for _i in range(18):
		await get_tree().process_frame
	await _save_shot("godot_%s_bridge_walk_proof.png" % tag)

	# 3. Capture Act 2 Iconic Window-Peek 2.35:1 Cinema Cutscene — SOLO Wang Sheng beside roof-dissolved glowing study!
	GameState.set_story_act("act2_market_warning_and_peek")
	_load_market(false)
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is TaiyuanMarketScene and _active_scene.has_method("setup_window_peek_pose"):
		_active_scene.call("setup_window_peek_pose")
	_start_cutscene("window_peek_climax")
	for _i in range(42):
		await get_tree().process_frame
	await _save_shot("godot_%s_window_peek_cutscene.png" % tag)
	_cutscene_ui.skip_cutscene()

	# 4. Capture Act 4A POV Switch — SOLO Lady Chen POV in Rainy Taiyuan!
	GameState.set_story_act("act4_chen_seeks_daoist_exorcism")
	_load_market(false)
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is TaiyuanMarketScene:
		if _active_scene.has_method("setup_act4_chen_pov_capture_pose"):
			_active_scene.call("setup_act4_chen_pov_capture_pose")
		elif _active_scene.has_method("setup_act4_chen_capture_pose"):
			_active_scene.call("setup_act4_chen_capture_pose")
		elif _active_scene.has_method("setup_capture_pose"):
			_active_scene.call("setup_capture_pose")
	for _i in range(18):
		await get_tree().process_frame
	await _save_shot("godot_%s_act4_solo_lady_chen_pov.png" % tag)

	# 4b. Capture GPU Behind-Wall Silhouette Outline Proof (Lady Chen behind stone study wall!)
	_load_market(false)
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is TaiyuanMarketScene:
		if _active_scene.has_method("setup_act4_chen_pov_capture_pose"):
			_active_scene.call("setup_act4_chen_pov_capture_pose")
		var heroes_arr: Variant = _active_scene.get("_heroes")
		if typeof(heroes_arr) == TYPE_ARRAY and not (heroes_arr as Array).is_empty():
			var h0: Dictionary = (heroes_arr as Array)[0]
			var holder: Node3D = h0["holder"]
			var actor: HD2DAnimatedActor = h0["actor"]
			holder.position = Vector3(2.95, 0.0, -4.15)
			actor.set_facing_dir8("nw", "walk", true)
			if _active_scene.has_method("_update_roof_dissolve"):
				_active_scene.call("_update_roof_dissolve", false)
			var rig: Variant = _active_scene.get("_camera_rig")
			if rig != null and is_instance_valid(rig) and rig.has_method("snap_to_target"):
				rig.call("snap_to_target")
	for _i in range(18):
		await get_tree().process_frame
	await _save_shot("godot_%s_occluded_rim_proof.png" % tag)

	# 5. Capture Act 4B Desolate Temple Road — 2-Hero Exorcism Duo (Iron-Crown Daoist + Lady Chen) with true 8-dir poses!
	GameState.set_story_act("act4_chen_seeks_daoist_exorcism")
	GameState.set_active_party(["iron_daoist", "lady_chen"], true)
	_load_road(false)
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is DesolateTempleRoadScene and _active_scene.has_method("setup_capture_pose"):
		_active_scene.call("setup_capture_pose")
	for _i in range(18):
		await get_tree().process_frame
	await _save_shot("godot_%s_desolate_road.png" % tag)

	# 6. Capture Act 4B South Courtyard Showdown — 2-Hero (Iron-Crown Daoist + Lady Chen) vs Phase-2 Azure-Fanged Yaksha Lv.3 Boost BREAK!
	GameState.set_active_party(["iron_daoist", "lady_chen"], true)
	_load_battle("painted_beauty", "road")
	for _i in range(22):
		await get_tree().process_frame
	if _active_scene is PaintedSkinBattleScene:
		(_active_scene as PaintedSkinBattleScene).trigger_demo_yaksha_break_showcase()
	for _i in range(5):
		await get_tree().process_frame
	await _save_shot("godot_%s_boss_yaksha_break.png" % tag)

	# 7. Capture Five-Thunder Branching Celestial Lightning Bolt & Golden Bagua Seal Ring Showcase
	GameState.set_active_party(["iron_daoist", "lady_chen"], true)
	_load_battle("painted_beauty", "road")
	for _i in range(18):
		await get_tree().process_frame
	if _active_scene is PaintedSkinBattleScene:
		(_active_scene as PaintedSkinBattleScene).trigger_demo_lightning_seal_showcase()
	for _i in range(6):
		await get_tree().process_frame
	await _save_shot("godot_%s_battle_lightning_seal.png" % tag)
	get_tree().quit(0)
