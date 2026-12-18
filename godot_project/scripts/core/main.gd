extends Node
## Main Scene & Complete 6-Act Story Orchestrator for *Painted Skin: Taiyuan Nocturne* (《画皮·太原诡夜》)
## Title Diorama -> Opening Prologue (太原暮市遇丽人) -> Taiyuan Market (济世堂药铺 / 书斋窗纸窥鬼 window_peek_climax)
## <-> Desolate Temple Road (明雷纸人灯魅 & 荒坟鬼卒 / 镇邪火盆夜话 / 降魔拂尘印)
## <-> Painted Skin Dual-Form Boss Battle (胭脂画皮 -> LIVE 青面獠牙夜叉 Phase 2)
## -> Ending Epilogue (奇丐还心 + 蒲松龄《异史氏曰》) & Playable End Credits!

var _active_scene: Node = null
var _pause_menu: SteamPauseMenu = null
var _party_drawer: PartyStatusDrawer = null
var _cutscene_ui: CinematicCutsceneUI = null
var _is_capture_mode: bool = false


func _ready() -> void:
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

	var args := OS.get_cmdline_user_args()
	if "--capture-demo" in args:
		_is_capture_mode = true
		_run_capture_demo()
	else:
		_load_title()


func is_cutscene_playing() -> bool:
	return _cutscene_ui != null and _cutscene_ui.is_playing()


func _clear_scene() -> void:
	if is_instance_valid(_active_scene):
		_active_scene.queue_free()
		_active_scene = null
	if _party_drawer != null and _party_drawer.is_open():
		_party_drawer.close_drawer()


func _on_locale_changed() -> void:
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
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(false)
	var title := TitleScreenScene.new()
	title.start_new_game.connect(func():
		GameState.reset_for_new_game()
		_load_market(true)
	)
	title.continue_game.connect(func():
		GameState.load_game()
		_load_market(false)
	)
	title.locale_toggled.connect(_on_locale_changed)
	add_child(title)
	_active_scene = title


func _load_market(play_prologue_if_unseen: bool = false) -> void:
	_clear_scene()
	GameState.current_scene_id = "market"
	AdaptiveBGM.set_mood("town")
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(true)
		_party_drawer.refresh()
	var market := TaiyuanMarketScene.new()
	market.enter_boss_battle.connect(func(): _load_battle("painted_beauty", "market"))
	if market.has_signal("enter_desolate_road"):
		market.connect("enter_desolate_road", func(): _load_road(false))
	elif market.has_signal("enter_temple_road"):
		market.connect("enter_temple_road", func(): _load_road(false))
	if market.has_signal("window_peek_triggered"):
		market.connect("window_peek_triggered", func():
			if not _is_capture_mode:
				GameState.set_flag("window_peek_seen", true)
				_start_cutscene("window_peek_climax")
		)
	add_child(market)
	_active_scene = market

	if not _is_capture_mode and play_prologue_if_unseen and not GameState.has_flag("prologue_seen"):
		GameState.set_flag("prologue_seen", true)
		_start_cutscene("opening_prologue")


func _load_road(post_specter_victory: bool = false) -> void:
	_clear_scene()
	GameState.current_scene_id = "road"
	AdaptiveBGM.set_mood("trail")
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(true)
		_party_drawer.refresh()
	var road := DesolateTempleRoadScene.new()
	if road.has_signal("return_to_market"):
		road.connect("return_to_market", func(): _load_market(false))
	elif road.has_signal("return_to_town"):
		road.connect("return_to_town", func(): _load_market(false))
	road.enter_boss_sanctum.connect(func(): _load_battle("painted_beauty", "road"))
	road.encounter_triggered.connect(func(eid: String): _load_battle(eid, "road"))
	if road.has_signal("brazier_banter_requested"):
		road.connect("brazier_banter_requested", func():
			if not _is_capture_mode:
				_start_cutscene("brazier_banter")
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
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(false)
	var battle := PaintedSkinBattleScene.new()
	battle.battle_finished.connect(_on_battle_finished)
	battle.return_to_market.connect(func(): _load_market(false))
	battle.phase2_transform_requested.connect(func():
		if not _is_capture_mode and not GameState.has_flag("boss_p2_bark_seen"):
			GameState.set_flag("boss_p2_bark_seen", true)
			_cutscene_ui.play_cutscene("boss_phase2_bark")
	)
	add_child(battle)
	_active_scene = battle

	if not _is_capture_mode and enemy_id == "painted_beauty" and not GameState.has_flag("boss_intro_seen"):
		GameState.set_flag("boss_intro_seen", true)
		_start_cutscene("boss_confrontation")


func _on_battle_finished(victory: bool, enemy_id: String) -> void:
	if victory and (enemy_id == "painted_beauty" or enemy_id == "azure_yaksha"):
		_load_market(false)
		if not _is_capture_mode:
			_start_cutscene("ending_epilogue")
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
	if scene_key == "ending_epilogue":
		_cutscene_ui.show_epilogue_credits()
		return
	var in_overworld := GameState.current_scene_id in ["market", "road"]
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(in_overworld)
	if is_instance_valid(_active_scene) and _active_scene.has_method("set_exploration_hud_visible"):
		_active_scene.call("set_exploration_hud_visible", true)


func _save_shot(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var out_dir := ProjectSettings.globalize_path("res://../audit")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var full := out_dir.path_join(filename)
	img.save_png(full)
	print("CAPTURED: ", full)


func _run_capture_demo() -> void:
	var tag := "r1"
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
	_save_shot("godot_%s_title_screen.png" % tag)

	# 2. Capture Taiyuan Dusk Market (Apothecary, Watchman, Vermilion Lanterns & Rain)
	_load_market(false)
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is TaiyuanMarketScene and _active_scene.has_method("setup_capture_pose"):
		(_active_scene as TaiyuanMarketScene).setup_capture_pose()
	for _i in range(18):
		await get_tree().process_frame
	_save_shot("godot_%s_taiyuan_market.png" % tag)

	# 3. Capture Iconic Window-Peek 2.35:1 Cinema Cutscene (Wang Sheng beside glowing study window, ZERO HUD bleed!)
	if _active_scene is TaiyuanMarketScene and _active_scene.has_method("setup_window_peek_pose"):
		(_active_scene as TaiyuanMarketScene).setup_window_peek_pose()
	_start_cutscene("window_peek_climax")
	for _i in range(42):
		await get_tree().process_frame
	_save_shot("godot_%s_window_peek_cutscene.png" % tag)
	_cutscene_ui.skip_cutscene()

	# 4. Capture Desolate Temple Road (Exorcist Brazier + Animated Paper-Doll Wisp & Grave Specter)
	_load_road(false)
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is DesolateTempleRoadScene and _active_scene.has_method("setup_capture_pose"):
		(_active_scene as DesolateTempleRoadScene).setup_capture_pose()
	for _i in range(18):
		await get_tree().process_frame
	_save_shot("godot_%s_desolate_road.png" % tag)

	# 5. Capture Boss Sanctum during Phase-2 Azure-Fanged Yaksha Lv.3 Boost BREAK!
	_load_battle("painted_beauty", "market")
	for _i in range(22):
		await get_tree().process_frame
	if _active_scene is PaintedSkinBattleScene:
		(_active_scene as PaintedSkinBattleScene).trigger_demo_yaksha_break_showcase()
	for _i in range(12):
		await get_tree().process_frame
	_save_shot("godot_%s_boss_yaksha_break.png" % tag)
	get_tree().quit(0)
