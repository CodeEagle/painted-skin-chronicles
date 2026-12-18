extends Node
## Painted Skin: Taiyuan Nocturne (画皮·太原诡夜) — Global GameState Autoload
## Manages party roster, economy, inventory, equipment, quest progression, flags & JSON persistence.
## Strictly obeys HD2D-EXPORT-IO-01 and Web CJK font glyph safety.

const _RPGData := preload("res://scripts/core/rpg_data.gd")

const SAVE_PATH := "user://painted_skin_save_0.json"
const EXP_PER_LEVEL: int = 120

# Settings & Display
var locale: String = "zh"
var master_volume_db: float = -4.0
var muted: bool = false
var reduced_motion: bool = false

# Scene & Encounter Routing
var current_scene_id: String = "title"
var active_enemy_id: String = "painted_beauty"
var return_scene_after_battle: String = "market"
var boss_defeated: bool = false
var player_town_pos: Vector3 = Vector3(0.8, 0.2, 2.3)

# Economy, Progression & Story State
var gold: int = 180 # 文钱
var party_exp: int = 0
var quest_step: String = "investigate_market"
var road_chest_opened: bool = false
var defeated_road_enemies: Array[String] = []
var story_flags: Dictionary = {}
var key_items: Array[String] = []
var inventory: Dictionary = {"anshen_soup": 2, "qingxin_tea": 1}
var owned_equipment: Array[String] = []

# Active 4-Hero Party
var party: Array[Dictionary] = []


func _ready() -> void:
	reset_party()


func t(zh: String, en: String) -> String:
	return zh if locale == "zh" else en


func has_flag(flag: String) -> bool:
	return bool(story_flags.get(flag, false))


func set_flag(flag: String, value: bool = true) -> void:
	if flag.is_empty():
		return
	story_flags[flag] = value


func add_key_item(item_id: String) -> void:
	if item_id.is_empty():
		return
	if not key_items.has(item_id):
		key_items.append(item_id)


func has_key_item(item_id: String) -> bool:
	return key_items.has(item_id)


func get_party_level() -> int:
	return 1 + int(floor(float(maxi(0, party_exp)) / float(EXP_PER_LEVEL)))


func reset_party() -> void:
	party = [
		{
			"id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"role_zh": "太原书生",
			"role_en": "Scholar",
			"sprite": "res://assets/sprites/party/hero_wang_sheng.png",
			"frames": "res://assets/sprites/animated/wang_sheng_frames.tres",
			"hp": 700,
			"max_hp": 700,
			"sp": 88,
			"max_sp": 88,
			"atk": 62,
			"bp": 1,
			"skills": [
				{
					"id": "cinnabar_brush",
					"name_zh": "朱砂点笔",
					"name_en": "Cinnabar Brush",
					"sp": 0,
					"type": "staff",
					"hits": 1,
					"power": 1.0,
					"target": "enemy",
				},
				{
					"id": "vermilion_talisman",
					"name_zh": "焚邪火符",
					"name_en": "Vermilion Talisman",
					"sp": 12,
					"type": "fire",
					"hits": 2,
					"power": 1.18,
					"target": "enemy",
				},
			],
		},
		{
			"id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"role_zh": "坚毅贤妻",
			"role_en": "Devoted Wife",
			"sprite": "res://assets/sprites/party/hero_lady_chen.png",
			"frames": "res://assets/sprites/animated/lady_chen_frames.tres",
			"hp": 680,
			"max_hp": 680,
			"sp": 106,
			"max_sp": 106,
			"atk": 58,
			"bp": 1,
			"skills": [
				{
					"id": "mirror_beam",
					"name_zh": "照妖镜光",
					"name_en": "Exorcism Mirror Beam",
					"sp": 8,
					"type": "light",
					"hits": 1,
					"power": 1.22,
					"target": "enemy",
				},
				{
					"id": "orchid_mend",
					"name_zh": "兰心回春",
					"name_en": "Orchid Mend",
					"sp": 14,
					"type": "heal",
					"hits": 1,
					"power": 1.0,
					"target": "party",
				},
			],
		},
		{
			"id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"role_zh": "降魔道长",
			"role_en": "Exorcist",
			"sprite": "res://assets/sprites/party/hero_iron_daoist.png",
			"frames": "res://assets/sprites/animated/iron_daoist_frames.tres",
			"hp": 840,
			"max_hp": 840,
			"sp": 68,
			"max_sp": 68,
			"atk": 72,
			"bp": 1,
			"skills": [
				{
					"id": "peachwood_slash",
					"name_zh": "桃木斩妖",
					"name_en": "Peachwood Slash",
					"sp": 0,
					"type": "sword",
					"hits": 1,
					"power": 1.05,
					"target": "enemy",
				},
				{
					"id": "five_thunder_whisk",
					"name_zh": "拂尘五雷诀",
					"name_en": "Five-Thunder Whisk",
					"sp": 14,
					"type": "sword",
					"hits": 2,
					"power": 1.24,
					"target": "enemy",
				},
			],
		},
		{
			"id": "mad_beggar",
			"name_zh": "市井奇丐",
			"name_en": "Mad Beggar",
			"role_zh": "藏拙仙丐",
			"role_en": "Drunken Immortal",
			"sprite": "res://assets/sprites/party/hero_mad_beggar.png",
			"frames": "res://assets/sprites/animated/mad_beggar_frames.tres",
			"hp": 800,
			"max_hp": 800,
			"sp": 82,
			"max_sp": 82,
			"atk": 68,
			"bp": 1,
			"skills": [
				{
					"id": "bamboo_strike",
					"name_zh": "打狗竹杖",
					"name_en": "Bamboo Strike",
					"sp": 0,
					"type": "spear",
					"hits": 1,
					"power": 1.02,
					"target": "enemy",
				},
				{
					"id": "gourd_frost",
					"name_zh": "葫芦玄霜",
					"name_en": "Gourd Frost",
					"sp": 14,
					"type": "frost",
					"hits": 2,
					"power": 1.20,
					"target": "enemy",
				},
			],
		},
	]


func reset_for_new_game() -> void:
	current_scene_id = "market"
	active_enemy_id = "painted_beauty"
	return_scene_after_battle = "market"
	boss_defeated = false
	player_town_pos = Vector3(0.8, 0.2, 2.3)
	gold = 180
	party_exp = 0
	quest_step = "investigate_market"
	road_chest_opened = false
	defeated_road_enemies.clear()
	story_flags.clear()
	key_items.clear()
	inventory = {"anshen_soup": 2, "qingxin_tea": 1}
	owned_equipment.clear()
	reset_party()


func rest_at_inn(cost: int = _RPGData.REST_COST) -> bool:
	var fee := maxi(0, cost)
	if gold < fee:
		return false
	gold -= fee
	for member in party:
		member["hp"] = int(member.get("max_hp", 1))
		member["sp"] = int(member.get("max_sp", 1))
		member["bp"] = 1
	return true


func buy_item(item_id: String, cost: int = -1) -> bool:
	var item := _RPGData.get_shop_item(item_id)
	if item.is_empty():
		return false
	var price := cost if cost >= 0 else int(item.get("price", 0))
	if gold < price:
		return false

	var item_type := str(item.get("type", "consumable"))
	if item_type == "equipment":
		if owned_equipment.has(item_id):
			return false
		gold -= price
		owned_equipment.append(item_id)
		inventory[item_id] = int(inventory.get(item_id, 0)) + 1
		var target_hero := str(item.get("target_hero", ""))
		var atk_bonus := int(item.get("amount", 0))
		for member in party:
			if str(member.get("id", "")) == target_hero:
				member["atk"] = int(member.get("atk", 0)) + atk_bonus
				break
		return true

	gold -= price
	inventory[item_id] = int(inventory.get(item_id, 0)) + 1
	return true


func use_consumable(item_id: String, hero_idx: int = 0) -> Dictionary:
	var qty := int(inventory.get(item_id, 0))
	if qty <= 0:
		return {
			"ok": false,
			"msg": t("行囊中已无此物。", "Out of stock."),
		}

	var item := _RPGData.get_shop_item(item_id)
	if item.is_empty() or str(item.get("type", "")) != "consumable":
		return {
			"ok": false,
			"msg": t("该物件无法直接服用。", "That item cannot be consumed."),
		}

	var amount := int(item.get("amount", 0))
	var effect := str(item.get("effect", ""))

	if effect == "heal_party_hp" or item_id == "anshen_soup":
		var any_injured := false
		for member in party:
			if int(member.get("hp", 0)) < int(member.get("max_hp", 1)):
				any_injured = true
				break
		if not any_injured:
			return {
				"ok": false,
				"msg": t("全员气血已满，无需饮用安神定魂汤。", "Party HP is already full."),
			}
		inventory[item_id] = qty - 1
		for member in party:
			var max_hp := int(member.get("max_hp", 1))
			var cur_hp := int(member.get("hp", 0))
			member["hp"] = mini(max_hp, cur_hp + amount)
		return {
			"ok": true,
			"healed": amount,
			"msg": t(
				"全队饮下安神定魂汤，各回复 %d HP！" % amount,
				"Party drank Soul-Calming Soup (+%d HP each)!" % amount
			),
		}

	if effect == "restore_hero_sp" or item_id == "qingxin_tea":
		if party.is_empty():
			return {"ok": false, "msg": t("队伍为空。", "No party members available.")}
		var idx := clampi(hero_idx, 0, party.size() - 1)
		var hero := party[idx]
		var hero_name := t(str(hero.get("name_zh", "")), str(hero.get("name_en", "")))
		var cur_sp := int(hero.get("sp", 0))
		var max_sp := int(hero.get("max_sp", 1))
		if cur_sp >= max_sp:
			return {
				"ok": false,
				"msg": t(
					"%s 灵力充盈，无需饮用清心朱砂茶。" % hero_name,
					"%s's SP is already full." % hero_name
				),
			}
		inventory[item_id] = qty - 1
		hero["sp"] = mini(max_sp, cur_sp + amount)
		return {
			"ok": true,
			"healed": amount,
			"msg": t(
				"%s 饮下清心朱砂茶，回复 %d SP！" % [hero_name, amount],
				"%s drank Cinnabar Clarity Tea (+%d SP)!" % [hero_name, amount]
			),
		}

	return {
		"ok": false,
		"msg": t("无法使用该道具。", "Unable to use this item."),
	}


func award_battle_victory(enemy_id: String) -> Dictionary:
	var foe := _RPGData.get_enemy(enemy_id)
	var gold_gain := int(foe.get("gold_reward", 0))
	var exp_gain := int(foe.get("exp_reward", 0))
	var old_level := get_party_level()

	gold += gold_gain
	party_exp += exp_gain

	var new_level := get_party_level()
	var levels_gained := maxi(0, new_level - old_level)
	if levels_gained > 0:
		for member in party:
			member["max_hp"] = int(member.get("max_hp", 600)) + 45 * levels_gained
			member["max_sp"] = int(member.get("max_sp", 60)) + 8 * levels_gained
			member["atk"] = int(member.get("atk", 50)) + 6 * levels_gained
			member["hp"] = int(member["max_hp"])
			member["sp"] = int(member["max_sp"])
	else:
		for member in party:
			if int(member.get("hp", 0)) <= 0:
				member["hp"] = 1

	var granted_key_item := ""
	if enemy_id == "grave_specter":
		if not defeated_road_enemies.has(enemy_id):
			defeated_road_enemies.append(enemy_id)
		add_key_item("whisk_talisman")
		set_flag("specter_defeated", true)
		granted_key_item = "whisk_talisman"
		if not boss_defeated:
			quest_step = "exorcise_painted_skin"
	elif enemy_id == "painted_beauty":
		boss_defeated = true
		set_flag("boss_defeated", true)
		quest_step = "exorcise_painted_skin"
	elif not foe.is_empty() and not bool(foe.get("is_boss", false)):
		if not defeated_road_enemies.has(enemy_id):
			defeated_road_enemies.append(enemy_id)

	return {
		"enemy_id": enemy_id,
		"gold": gold_gain,
		"exp": exp_gain,
		"old_level": old_level,
		"new_level": new_level,
		"leveled_up": levels_gained > 0,
		"levels_gained": levels_gained,
		"key_item": granted_key_item,
		"boss_defeated": boss_defeated,
	}


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> bool:
	var payload := {
		"version": 1,
		"locale": locale,
		"master_volume_db": master_volume_db,
		"muted": muted,
		"reduced_motion": reduced_motion,
		"current_scene_id": current_scene_id,
		"active_enemy_id": active_enemy_id,
		"return_scene_after_battle": return_scene_after_battle,
		"boss_defeated": boss_defeated,
		"player_town_pos": [player_town_pos.x, player_town_pos.y, player_town_pos.z],
		"gold": gold,
		"party_exp": party_exp,
		"quest_step": quest_step,
		"road_chest_opened": road_chest_opened,
		"defeated_road_enemies": defeated_road_enemies,
		"story_flags": story_flags,
		"key_items": key_items,
		"inventory": inventory,
		"owned_equipment": owned_equipment,
		"party": party,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var raw := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed

	locale = str(data.get("locale", "zh"))
	master_volume_db = float(data.get("master_volume_db", -4.0))
	muted = bool(data.get("muted", false))
	reduced_motion = bool(data.get("reduced_motion", false))
	current_scene_id = str(data.get("current_scene_id", "market"))
	active_enemy_id = str(data.get("active_enemy_id", "painted_beauty"))
	return_scene_after_battle = str(data.get("return_scene_after_battle", "market"))
	boss_defeated = bool(data.get("boss_defeated", false))

	var pos_arr: Variant = data.get("player_town_pos", [0.8, 0.2, 2.3])
	if typeof(pos_arr) == TYPE_ARRAY and (pos_arr as Array).size() >= 3:
		var pa := pos_arr as Array
		player_town_pos = Vector3(float(pa[0]), float(pa[1]), float(pa[2]))
	else:
		player_town_pos = Vector3(0.8, 0.2, 2.3)

	gold = int(data.get("gold", 180))
	party_exp = int(data.get("party_exp", 0))
	quest_step = str(data.get("quest_step", "investigate_market"))
	road_chest_opened = bool(data.get("road_chest_opened", false))

	defeated_road_enemies.clear()
	var raw_defeated: Variant = data.get("defeated_road_enemies", [])
	if typeof(raw_defeated) == TYPE_ARRAY:
		for item in (raw_defeated as Array):
			defeated_road_enemies.append(str(item))

	var raw_flags: Variant = data.get("story_flags", {})
	story_flags = (raw_flags as Dictionary).duplicate(true) if typeof(raw_flags) == TYPE_DICTIONARY else {}

	key_items.clear()
	var raw_keys: Variant = data.get("key_items", [])
	if typeof(raw_keys) == TYPE_ARRAY:
		for k in (raw_keys as Array):
			key_items.append(str(k))

	var raw_inv: Variant = data.get("inventory", {"anshen_soup": 2, "qingxin_tea": 1})
	inventory = (raw_inv as Dictionary).duplicate(true) if typeof(raw_inv) == TYPE_DICTIONARY else {"anshen_soup": 2, "qingxin_tea": 1}

	owned_equipment.clear()
	var raw_eq: Variant = data.get("owned_equipment", [])
	if typeof(raw_eq) == TYPE_ARRAY:
		for eq in (raw_eq as Array):
			owned_equipment.append(str(eq))

	party.clear()
	var raw_party: Variant = data.get("party", [])
	if typeof(raw_party) == TYPE_ARRAY and not (raw_party as Array).is_empty():
		for m in (raw_party as Array):
			if typeof(m) == TYPE_DICTIONARY:
				party.append((m as Dictionary).duplicate(true))
	if party.is_empty():
		reset_party()

	return true
