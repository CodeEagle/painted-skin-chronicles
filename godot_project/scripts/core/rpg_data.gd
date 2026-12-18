class_name RPGData
extends RefCounted
## Painted Skin: Taiyuan Nocturne (画皮·太原诡夜) — Economy, Enemies, NPCs & 6-Act Quest Definitions
## Strictly obeys HD2D-EXPORT-IO-01 (ResourceLoader only) and Web CJK font glyph safety.

const REST_COST: int = 30
const CHEST_GOLD_REWARD: int = 90
const CHEST_ITEM_REWARD: String = "anshen_soup"

const SHOP_ITEMS: Array[Dictionary] = [
	{
		"id": "anshen_soup",
		"name_zh": "安神定魂汤",
		"name_en": "Soul-Calming Soup",
		"desc_zh": "济世堂秘方，以茯神、朱砂与莲心慢火煎成，全队回复 280 HP。",
		"desc_en": "Jishitang's poria and lotus herbal decoction; restores 280 HP to the active party.",
		"price": 45,
		"type": "consumable",
		"effect": "heal_party_hp",
		"amount": 280,
		"target_hero": "",
	},
	{
		"id": "qingxin_tea",
		"name_zh": "清心朱砂茶",
		"name_en": "Cinnabar Clarity Tea",
		"desc_zh": "以道家朱砂泉水烹制的醒神苦茶，为指定一名同伴回复 45 SP。",
		"desc_en": "A crisp Daoist spring-water tea that restores 45 SP to a chosen party member.",
		"price": 55,
		"type": "consumable",
		"effect": "restore_hero_sp",
		"amount": 45,
		"target_hero": "",
	},
	{
		"id": "peachwood_sword",
		"name_zh": "百年桃木剑",
		"name_en": "Century Peachwood Sword",
		"desc_zh": "雷击百年老桃木精雕而成，铁冠道人装备后永久提升 ATK +15。",
		"desc_en": "Carved from lightning-struck century peachwood. Permanently grants Iron-Crown Daoist +15 ATK.",
		"price": 140,
		"type": "equipment",
		"effect": "equip_atk",
		"amount": 15,
		"target_hero": "iron_daoist",
	},
	{
		"id": "bronze_exorcism_mirror",
		"name_zh": "古铜照妖镜",
		"name_en": "Ancient Exorcism Mirror",
		"desc_zh": "铭刻八卦驱邪古纹的铜镜，陈氏装备后永久提升 ATK +16。",
		"desc_en": "An antique bronze mirror etched with Eight Trigrams. Permanently grants Lady Chen +16 ATK.",
		"price": 150,
		"type": "equipment",
		"effect": "equip_atk",
		"amount": 16,
		"target_hero": "lady_chen",
	},
]

const ENEMIES: Dictionary = {
	"paper_wisp": {
		"id": "paper_wisp",
		"name_zh": "纸人灯魅",
		"name_en": "Paper-Doll Wisp",
		"title_zh": "阴风冥灯",
		"title_en": "Lantern Apparition",
		"hp": 520,
		"max_hp": 520,
		"shield": 3,
		"max_shield": 3,
		"weaknesses": ["fire", "staff", "sword", "light"],
		"atk": 58,
		"gold_reward": 65,
		"exp_reward": 45,
		"frames_path": "res://assets/sprites/animated/paper_wisp_frames.tres",
		"sprite_path": "res://assets/sprites/boss/foe_paper_wisp.png",
		"is_boss": false,
	},
	"grave_specter": {
		"id": "grave_specter",
		"name_zh": "荒坟鬼卒",
		"name_en": "Grave Specter",
		"title_zh": "古道守陵怨灵",
		"title_en": "Desolate Tomb Sentinel",
		"hp": 880,
		"max_hp": 880,
		"shield": 4,
		"max_shield": 4,
		"weaknesses": ["fire", "staff", "light", "frost", "spear"],
		"atk": 84,
		"gold_reward": 95,
		"exp_reward": 75,
		"frames_path": "res://assets/sprites/animated/grave_specter_frames.tres",
		"sprite_path": "res://assets/sprites/boss/foe_grave_specter.png",
		"is_boss": false,
	},
	"painted_beauty": {
		"id": "painted_beauty",
		"name_zh": "胭脂画皮",
		"name_en": "Crimson Painted Beauty",
		"title_zh": "画皮妖鬼",
		"title_en": "Demon of the Painted Skin",
		"hp": 2400,
		"max_hp": 2400,
		"shield": 6,
		"max_shield": 6,
		"weaknesses": ["sword", "light", "fire", "frost"],
		"atk": 112,
		"gold_reward": 340,
		"exp_reward": 280,
		"frames_path": "res://assets/sprites/animated/painted_beauty_frames.tres",
		"phase2_frames_path": "res://assets/sprites/animated/azure_yaksha_frames.tres",
		"phase2_sprite_path": "res://assets/sprites/boss/foe_azure_yaksha.png",
		"phase2_name_zh": "青面獠牙夜叉",
		"phase2_name_en": "Azure-Fanged Yaksha",
		"sprite_path": "res://assets/sprites/boss/foe_painted_beauty.png",
		"is_boss": true,
	},
}

const NPCS: Dictionary = {
	"watchman_zhao": {
		"id": "watchman_zhao",
		"name_zh": "更夫 · 老赵",
		"name_en": "Night Watchman Zhao",
		"role_zh": "太原巡夜更夫",
		"role_en": "Taiyuan Night Watchman",
		"sprite_path": "res://assets/sprites/cast/cast_watchman_zhao.png",
		"frames_path": "res://assets/sprites/animated/watchman_zhao_frames.tres",
		"offers_shop": false,
		"offers_rest": false,
		"lines_zh": [
			"梆——梆——天干物燥，小心火烛！王相公，这大半夜的您脸色怎生如此煞白？",
			"方才巡街路过外斋墙外，老汉亲眼见一名红衣绝色女子在窗内走动——可灯笼照下去，墙根底下竟半点人影也无！",
			"听老汉一句劝，书斋窗纸里头透出的红光邪门得很，千万莫要大意！"
		],
		"lines_en": [
			"Clang--clang! Mind the watch-fires! Master Wang, why is your face pale as frost at this hour?",
			"Passing your outer study with my lantern, I glimpsed a red-clad woman moving inside--yet beneath the light, she cast not a shred of shadow!",
			"Heed an old watchman's word: that candle glow behind your study lattice is unnatural. Be wary before you step back inside!"
		],
	},
	"apothecary_zhou": {
		"id": "apothecary_zhou",
		"name_zh": "济世堂 · 周掌柜",
		"name_en": "Apothecary Zhou",
		"role_zh": "太原药铺掌柜",
		"role_en": "Jishitang Apothecary Keeper",
		"sprite_path": "res://assets/sprites/cast/cast_apothecary_zhou.png",
		"frames_path": "res://assets/sprites/animated/apothecary_zhou_frames.tres",
		"offers_shop": true,
		"offers_rest": true,
		"lines_zh": [
			"今夜太原城阴雾沉沉，连药炉里的艾草都点不旺，定是有大妖潜伏城中。",
			"济世堂备有安神定魂汤、清心朱砂茶，还有老夫珍藏的百年桃木剑与古铜照妖镜；若疲惫了，也可在后堂暖炕歇脚养神。"
		],
		"lines_en": [
			"A freezing yin mist clings to Taiyuan tonight--even the mugwort in my brazier refuses to burn bright. Some great fiend lurks nearby.",
			"Jishitang stocks Soul-Calming Soup, Cinnabar Clarity Tea, a Century Peachwood Sword, and an Ancient Exorcism Mirror. You may also rest by our warm hearth."
		],
	},
}

const QUEST_STEPS: Dictionary = {
	# Act 1 — Misty Morning & The Hidden Beauty (Solo Wang Sheng + Escort)
	"act1_meet_beauty": {
		"id": "act1_meet_beauty",
		"title_zh": "第一幕 · 太原早行遇姝",
		"title_en": "Act I · Dawn Walk & Weeping Maiden",
		"desc_zh": "卯时薄雾未散，独自跨过太原石桥，询问城西巷口抱襆独奔的红衣女子。",
		"desc_en": "Cross the stone bridge alone in the dawn mist and speak to the weeping crimson maiden in West Lane.",
		"banner_zh": "◆ 第一幕：跨过石桥，询问城西独行的红衣女子",
		"banner_en": "◆ Act I: Cross the bridge and speak to the weeping crimson maiden",
	},
	"act1_escort_study": {
		"id": "act1_escort_study",
		"title_zh": "第一幕 · 携归匿于外斋",
		"title_en": "Act I · Shelter Her in the Study",
		"desc_zh": "代携襆物，引红衣女子穿过石桥安置在王生书斋密室之中，再与内子陈氏话别。",
		"desc_en": "Escort the crimson maiden across the bridge to shelter her in Wang's Study.",
		"banner_zh": "◆ 第一幕：引领红衣女子前往东侧王生书斋避难",
		"banner_en": "◆ Act I: Guide the crimson maiden to shelter in Wang's Study",
	},
	# Act 2 — Market Warning & The Lattice Peek (Solo Wang Sheng)
	"act2_market_daoist": {
		"id": "act2_market_daoist",
		"title_zh": "第二幕 · 暮市遇道示警",
		"title_en": "Act II · The Daoist's Warning",
		"desc_zh": "夜雨渐起，独自巡行太原夜市，听铁冠道人与更夫老赵提及邪气与无影异状。",
		"desc_en": "Walk rainy Taiyuan Market alone and heed the Iron-Crown Daoist's warning.",
		"banner_zh": "◆ 第二幕：探访雨夜太原街市，与铁冠道人会面",
		"banner_en": "◆ Act II: Walk rainy Taiyuan Market and meet the Iron-Crown Daoist",
	},
	"act2_peek_window": {
		"id": "act2_peek_window",
		"title_zh": "第二幕 · 逾垣舔窗窥皮",
		"title_en": "Act II · Peek Through the Study Lattice",
		"desc_zh": "书斋门内反杜，轻足绕至透出诡异烛光的窗棂外，舔破窗纸窥探房中真相。",
		"desc_en": "Creep beside the candlelit lattice window of Wang's Study to witness the truth inside.",
		"banner_zh": "◆ 第二幕：前往王生书斋外，轻舐窗纸窥探房中异状",
		"banner_en": "◆ Act II: Approach Wang's Study lattice window to peek inside",
	},
	# Act 3 — Seeking the Whisk & Midnight Terror (Solo Wang Sheng)
	"act3_seek_whisk": {
		"id": "act3_seek_whisk",
		"title_zh": "第三幕 · 荒郊长跪求拂",
		"title_en": "Act III · Seek the Daoist on Desolate Road",
		"desc_zh": "骇极奔出北门踏上荒庙古道，避开或击退拦路孤魂，寻铁冠道人长跪求镇邪蝇拂。",
		"desc_en": "Flee north onto Desolate Temple Road and implore the Iron-Crown Daoist for his Exorcism Fly-Whisk.",
		"banner_zh": "◆ 第三幕：奔赴城北荒庙古道，寻铁冠道人求取镇邪蝇拂",
		"banner_en": "◆ Act III: Flee to Desolate Temple Road and beg the Daoist for the Fly-Whisk",
	},
	"act3_hang_whisk": {
		"id": "act3_hang_whisk",
		"title_zh": "第三幕 · 悬拂寝门待一更",
		"title_en": "Act III · Hang the Fly-Whisk at Midnight",
		"desc_zh": "携镇邪蝇拂速返太原宅院，将其悬于内室寝门之上以御妖鬼。",
		"desc_en": "Return to Taiyuan with the Exorcism Fly-Whisk and hang it upon the inner bedroom door.",
		"banner_zh": "◆ 第三幕：返回太原书斋内门，悬镇邪蝇拂防备夜鬼",
		"banner_en": "◆ Act III: Return to Taiyuan and hang the Fly-Whisk on the inner door",
	},
	# Act 4 — POV Switch to Lady Chen & South Courtyard 2-Hero Exorcism
	"act4_seek_daoist": {
		"id": "act4_seek_daoist",
		"title_zh": "第四幕 · 陈氏独行寻道",
		"title_en": "Act IV · Lady Chen Seeks the Daoist",
		"desc_zh": "王生遭妖鬼碎拂剜心！自此由陈氏独自冒雨奔赴荒庙古道，哭告铁冠道长请剑伏妖。",
		"desc_en": "Wang Sheng has fallen! Playing as Lady Chen alone, rush to Desolate Road to summon the Iron-Crown Daoist.",
		"banner_zh": "◆ 第四幕（陈氏视角）：赴城北破庙古道，泣请铁冠道长",
		"banner_en": "◆ Act IV (Lady Chen POV): Venture alone to Desolate Road to summon the Daoist",
	},
	"act4_south_exorcism": {
		"id": "act4_south_exorcism",
		"title_zh": "第四幕 · 南院伏妖诛画皮",
		"title_en": "Act IV · South Courtyard Exorcism",
		"desc_zh": "铁冠道人与陈氏并肩追入南院，以桃木剑与古铜照妖镜破除画皮妖鬼真身！",
		"desc_en": "Alongside Iron-Crown Daoist, confront the Painted Skin fiend in the South Courtyard!",
		"banner_zh": "◆ 第四幕：铁冠道人与陈氏入南院，破画皮诛青面夜叉",
		"banner_en": "◆ Act IV: Enter the South Courtyard with Iron-Crown Daoist to slay the Painted Skin",
	},
	# Act 5 — Rainy Market & The Mad Beggar's Trial (Solo Lady Chen)
	"act5_seek_beggar": {
		"id": "act5_seek_beggar",
		"title_zh": "第五幕 · 雨市寻访疯丐",
		"title_en": "Act V · The Mad Beggar's Trial",
		"desc_zh": "遵铁冠道长临别指点，陈氏独自返回雨夜太原集市，寻卧于泥污中的市井疯丐乞求回生之法。",
		"desc_en": "Heeding the Daoist's counsel, Lady Chen searches rainy Taiyuan Market for the Mad Beggar.",
		"banner_zh": "◆ 第五幕（陈氏视角）：于雨市寻访市井奇丐，切记受辱勿怒",
		"banner_en": "◆ Act V (Lady Chen POV): Find the Mad Beggar in rainy Taiyuan Market and endure his trial",
	},
	# Act 6 — Mourning & Heart Restoration (Solo Lady Chen -> Dawn Revival)
	"act6_restore_heart": {
		"id": "act6_restore_heart",
		"title_zh": "第六幕 · 敛尸还心待天明",
		"title_en": "Act VI · Heart Restoration & Dawn",
		"desc_zh": "疯丐遁入青帝庙无踪，陈氏怀着胸中奇结返回书斋，独抱夫尸敛伤待变。",
		"desc_en": "With the strange lump lodged in her chest, Lady Chen returns to the study to tend Wang Sheng's body.",
		"banner_zh": "◆ 第六幕（陈氏视角）：返回王生书斋独抱夫尸，敛伤还心",
		"banner_en": "◆ Act VI (Lady Chen POV): Return to Wang's Study to embrace his body and restore his heart",
	},
	# Post-Game Free Roam (4-Hero Reunion)
	"postgame_roam": {
		"id": "postgame_roam",
		"title_zh": "终章后日谈 · 太原天明四杰重聚",
		"title_en": "Post-Game · Dawn Over Taiyuan (4-Hero Reunion)",
		"desc_zh": "王生复生、妖邪伏诛。四杰齐聚太原城，可自由探访夜市、荒庙古道或再战画皮夜叉。",
		"desc_en": "Wang Sheng lives and dawn clears Taiyuan. Explore freely with all four heroes or replay the Boss showdown.",
		"banner_zh": "◆ 终章已破：太原天明，四杰重聚（可自由探索与再战画皮）",
		"banner_en": "◆ Dawn Over Taiyuan: All 4 Heroes Reunited (Free Roam & Boss Replay)",
	},
	# Legacy v1 keys retained gracefully
	"investigate_market": {
		"id": "investigate_market",
		"title_zh": "探访太原夜市",
		"title_en": "Investigate Taiyuan Market",
		"desc_zh": "向更夫老赵与济世堂周掌柜打探红衣美人的踪迹，并整备驱邪物资。",
		"desc_en": "Question Watchman Zhao and Apothecary Zhou about the crimson beauty, and prepare supplies.",
		"banner_zh": "◆ 主线：探访太原夜市，打探书斋红衣美人异状",
		"banner_en": "◆ Quest: Investigate Taiyuan Market for clues on the crimson beauty",
	},
	"peek_study_window": {
		"id": "peek_study_window",
		"title_zh": "窗纸窥妖",
		"title_en": "Peek Through the Study Window",
		"desc_zh": "前往王生书斋外，靠近透出诡异烛光的窗棂窥探房中真相。",
		"desc_en": "Approach the candlelit lattice window of Wang's Study to witness the truth inside.",
		"banner_zh": "◆ 主线：前往王生书斋，于窗棂外窥探房中异响",
		"banner_en": "◆ Quest: Peek through the candlelit lattice window of Wang's Study",
	},
	"clear_desolate_road": {
		"id": "clear_desolate_road",
		"title_zh": "荒庙古道寻拂",
		"title_en": "Seek the Daoist on Desolate Road",
		"desc_zh": "踏入城北荒庙古道，寻铁冠道人求取镇邪蝇拂。",
		"desc_en": "Traverse Desolate Temple Road to meet the Iron-Crown Daoist.",
		"banner_zh": "◆ 主线：踏入荒庙古道，寻铁冠道人求取镇邪蝇拂",
		"banner_en": "◆ Quest: Traverse Desolate Temple Road to seek the Iron-Crown Daoist",
	},
	"exorcise_painted_skin": {
		"id": "exorcise_painted_skin",
		"title_zh": "南院伏妖斩画皮",
		"title_en": "Exorcise the Painted Skin",
		"desc_zh": "踏入南院降魔，以桃木剑与古铜照妖镜斩除画皮妖鬼。",
		"desc_en": "Enter the South Courtyard and vanquish the Demon of the Painted Skin.",
		"banner_zh": "◆ 主线：踏入南院降魔，斩除胭脂画皮",
		"banner_en": "◆ Quest: Enter the South Courtyard and vanquish the Painted Skin",
	},
}

const LEGACY_QUEST_ALIASES: Dictionary = {
	"meet_beauty": "act1_meet_beauty",
	"escort_to_study": "act1_escort_study",
	"confide_wife": "act1_escort_study",
	"daoist_warning": "act2_market_daoist",
	"scale_wall_peek": "act2_peek_window",
	"seek_daoist_road": "act3_seek_whisk",
	"hang_whisk_door": "act3_hang_whisk",
	"midnight_watch": "act3_hang_whisk",
	"chen_fetch_daoist": "act4_seek_daoist",
	"investigate_south_courtyard": "act4_south_exorcism",
	"seek_mad_beggar": "act5_seek_beggar",
	"endure_beggar_trial": "act5_seek_beggar",
	"chase_qingdi_temple": "act5_seek_beggar",
	"mourn_and_restore": "act6_restore_heart",
	"bind_and_dawn_vigil": "act6_restore_heart",
	"postgame_free_roam": "postgame_roam",
}


static func get_shop_item(item_id: String) -> Dictionary:
	for item in SHOP_ITEMS:
		if str(item.get("id", "")) == item_id:
			return item.duplicate(true)
	return {}


static func get_enemy(enemy_id: String) -> Dictionary:
	if ENEMIES.has(enemy_id):
		return (ENEMIES[enemy_id] as Dictionary).duplicate(true)
	return {}


static func get_npc(npc_id: String) -> Dictionary:
	if NPCS.has(npc_id):
		return (NPCS[npc_id] as Dictionary).duplicate(true)
	return {}


static func get_quest_step(step_id: String) -> Dictionary:
	var key := step_id
	if not QUEST_STEPS.has(key) and LEGACY_QUEST_ALIASES.has(key):
		key = str(LEGACY_QUEST_ALIASES[key])
	if QUEST_STEPS.has(key):
		return (QUEST_STEPS[key] as Dictionary).duplicate(true)
	return {}


static func get_quest_banner_text(step_id: String, locale: String = "zh", boss_done: bool = false) -> String:
	if step_id == "postgame_roam":
		var pg := get_quest_step("postgame_roam")
		return str(pg.get("banner_zh" if locale == "zh" else "banner_en", ""))
	if step_id == "act5_seek_beggar" or step_id == "act6_restore_heart":
		var post_boss := get_quest_step(step_id)
		return str(post_boss.get("banner_zh" if locale == "zh" else "banner_en", ""))
	if boss_done and (step_id.is_empty() or step_id == "exorcise_painted_skin"):
		var pg_fallback := get_quest_step("postgame_roam")
		return str(pg_fallback.get("banner_zh" if locale == "zh" else "banner_en", ""))
	var step := get_quest_step(step_id)
	if step.is_empty():
		return ""
	return str(step.get("banner_zh" if locale == "zh" else "banner_en", ""))


static func load_enemy_sprite_texture(enemy_id: String, phase2: bool = false) -> Texture2D:
	var foe := get_enemy(enemy_id)
	if foe.is_empty():
		return null
	var path := str(foe.get("sprite_path", ""))
	if phase2 and foe.has("phase2_sprite_path"):
		var p2 := str(foe.get("phase2_sprite_path", ""))
		if not p2.is_empty() and ResourceLoader.exists(p2):
			path = p2
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path) as Texture2D
