class_name StoryDirector
extends RefCounted
## Painted Skin: Taiyuan Nocturne (画皮·太原诡夜) — Literary Bilingual 6-Act Story Director
## Faithful adaptation of Pu Songling's Liaozhai Zhiyi: The Painted Skin (《聊斋志异·画皮》).
## Strictly obeys HD2D-EXPORT-IO-01 (ResourceLoader.exists only) and Web CJK font glyph safety.

const PORTRAIT_MAP: Dictionary = {
	"wang_sheng": "res://assets/sprites/portraits/portrait_wang_sheng.png",
	"lady_chen": "res://assets/sprites/portraits/portrait_lady_chen.png",
	"iron_daoist": "res://assets/sprites/portraits/portrait_iron_daoist.png",
	"mad_beggar": "res://assets/sprites/portraits/portrait_mad_beggar.png",
	"watchman_zhao": "res://assets/sprites/portraits/portrait_watchman_zhao.png",
	"apothecary_zhou": "res://assets/sprites/portraits/portrait_apothecary_zhou.png",
	"painted_beauty": "res://assets/sprites/portraits/portrait_painted_beauty.png",
	"azure_yaksha": "res://assets/sprites/portraits/portrait_azure_yaksha.png",
	"erlang": "res://assets/sprites/portraits/portrait_wang_sheng.png",
	"old_crone": "res://assets/sprites/portraits/portrait_painted_beauty.png",
	"chronicler": "res://assets/sprites/portraits/portrait_wang_sheng.png",
}

const SPEAKER_COLORS: Dictionary = {
	"wang_sheng": Color(0.58, 0.78, 0.98),
	"lady_chen": Color(0.98, 0.76, 0.62),
	"iron_daoist": Color(0.96, 0.84, 0.44),
	"mad_beggar": Color(0.46, 0.90, 0.78),
	"watchman_zhao": Color(0.86, 0.76, 0.56),
	"apothecary_zhou": Color(0.72, 0.90, 0.62),
	"painted_beauty": Color(0.98, 0.42, 0.52),
	"azure_yaksha": Color(0.36, 0.92, 0.68),
	"erlang": Color(0.68, 0.82, 0.94),
	"old_crone": Color(0.84, 0.52, 0.56),
	"chronicler": Color(0.96, 0.86, 0.52),
}

const MOOD_LABELS: Dictionary = {
	"anxious": {"zh": "惊疑", "en": "Anxious"},
	"alluring": {"zh": "魅惑", "en": "Alluring"},
	"stern": {"zh": "厉声", "en": "Stern"},
	"resolute": {"zh": "坚毅", "en": "Resolute"},
	"enigmatic": {"zh": "佯狂", "en": "Enigmatic"},
	"horrified": {"zh": "骇然", "en": "Horrified"},
	"sinister": {"zh": "阴森", "en": "Sinister"},
	"solemn": {"zh": "肃穆", "en": "Solemn"},
	"triumphant": {"zh": "得胜", "en": "Triumphant"},
	"mocking": {"zh": "哂笑", "en": "Mocking"},
	"furious": {"zh": "狂怒", "en": "Furious"},
	"serene": {"zh": "释然", "en": "Serene"},
	"reflective": {"zh": "警世", "en": "Reflective"},
	"sorrowful": {"zh": "凄楚", "en": "Sorrowful"},
	"desperate": {"zh": "哀切", "en": "Desperate"},
}

const ACT_METADATA: Dictionary = {
	"act1_morning_encounter": {
		"title_zh": "第一幕 · 太原早行·遇姝藏娇",
		"title_en": "Act I · Misty Dawn & The Hidden Beauty",
		"party_zh": "王生独行 · 太原晨雾",
		"party_en": "WANG SHENG SOLO · DAWN WALK",
	},
	"act2_market_warning_and_peek": {
		"title_zh": "第二幕 · 暮市遇道·窗纸窥皮",
		"title_en": "Act II · Market Warning & Lattice Peek",
		"party_zh": "王生独行 · 夜探书斋",
		"party_en": "WANG SHENG SOLO · RAINY DUSK",
	},
	"act3_seek_whisk_midnight_terror": {
		"title_zh": "第三幕 · 荒郊求拂·一更剜心",
		"title_en": "Act III · Seeking the Whisk & Midnight Terror",
		"party_zh": "王生独行 · 荒郊求生",
		"party_en": "WANG SHENG SOLO · DESOLATE FLIGHT",
	},
	"act4_chen_seeks_daoist_exorcism": {
		"title_zh": "第四幕 · 陈氏寻道·南院伏妖",
		"title_en": "Act IV · Lady Chen's Quest & South Courtyard Exorcism",
		"party_zh": "陈氏独行 · 寻道救夫",
		"party_en": "LADY CHEN POV · SEEKING EXORCISM",
		"duo_zh": "铁冠道人与陈氏 · 南院伏妖",
		"duo_en": "DAOIST & LADY CHEN · EXORCISM DUO",
	},
	"act5_beggar_trial": {
		"title_zh": "第五幕 · 雨市乞药·疯丐试心",
		"title_en": "Act V · Rainy Market & The Mad Beggar's Trial",
		"party_zh": "陈氏独行 · 雨市乞药",
		"party_en": "LADY CHEN POV · THE BEGGAR'S TRIAL",
	},
	"act6_heart_restoration_epilogue": {
		"title_zh": "第六幕 · 敛尸还心·异史氏曰",
		"title_en": "Act VI · Heart Restoration & Chronicler's Epilogue",
		"party_zh": "陈氏独行 · 书斋敛尸",
		"party_en": "LADY CHEN POV · HEART RESTORATION",
	},
	"postgame_free_roam": {
		"title_zh": "终章后日谈 · 太原天明四杰重聚",
		"title_en": "Post-Game · Dawn Over Taiyuan (4-Hero Reunion)",
		"party_zh": "太原四杰重聚 · 自由探索与补给",
		"party_en": "TAIYUAN QUARTET · STATUS & SUPPLIES",
	},
}

const SCENE_HEADERS: Dictionary = {
	"opening_prologue": {
		"zh": "◆ 第一幕 · 太原早行 ◆",
		"en": "◆ Act I · Dawn Walk in Taiyuan ◆",
	},
	"act1_meet_beauty": {
		"zh": "◆ 第一幕 · 城西遇姝抱襆 ◆",
		"en": "◆ Act I · The Weeping Crimson Maiden ◆",
	},
	"act1_study_and_wife_warning": {
		"zh": "◆ 第一幕 · 匿斋密室与妻陈劝遣 ◆",
		"en": "◆ Act I · The Secret Study & Lady Chen's Warning ◆",
	},
	"act2_daoist_warning": {
		"zh": "◆ 第二幕 · 暮市遇铁冠道人 ◆",
		"en": "◆ Act II · The Iron-Crown Daoist's Warning ◆",
	},
	"window_peek_climax": {
		"zh": "◆ 第二幕 · 逾垣舔窗窥画皮 ◆",
		"en": "◆ Act II · Peeking Through the Study Lattice ◆",
	},
	"act3_kneel_for_whisk": {
		"zh": "◆ 第三幕 · 荒郊长跪求镇邪蝇拂 ◆",
		"en": "◆ Act III · Kneeling for the Exorcism Fly-Whisk ◆",
	},
	"act3_midnight_heart_ripped": {
		"zh": "◆ 第三幕 · 一更碎拂剜心 ◆",
		"en": "◆ Act III · First Watch — The Whisk Shattered ◆",
	},
	"act4_chen_seeks_daoist": {
		"zh": "◆ 第四幕 · 视角切换 · 陈氏寻道追南院 ◆",
		"en": "◆ Act IV · Lady Chen POV — Summoning the Daoist ◆",
	},
	"boss_confrontation": {
		"zh": "◆ 第四幕 · 南院伏妖 · 桃木剑与照妖镜 ◆",
		"en": "◆ Act IV · South Courtyard — Peachwood & Mirror ◆",
	},
	"boss_phase2_bark": {
		"zh": "◆ 剥皮现形 · 青面獠牙夜叉 ◆",
		"en": "◆ The Skin Is Shed · Azure-Fanged Yaksha ◆",
	},
	"act4_exorcism_gourd_scroll": {
		"zh": "◆ 第四幕 · 木剑枭首 · 葫芦收烟卷画皮 ◆",
		"en": "◆ Act IV · Decapitation, Gourd & Rolled Skin ◆",
	},
	"act5_beggar_trial_intro": {
		"zh": "◆ 第五幕 · 雨市寻疯丐 · 狂辱杖击 ◆",
		"en": "◆ Act V · Rainy Market — The Mad Beggar's Staff ◆",
	},
	"act5_beggar_swallow_and_vanish": {
		"zh": "◆ 第五幕 · 强啖痰丸 · 奇丐入青帝庙 ◆",
		"en": "◆ Act V · Swallowing the Pill & Qingdi Temple ◆",
	},
	"ending_epilogue": {
		"zh": "◆ 第六幕 · 抱尸呕心 · 束帛复生与《异史氏曰》 ◆",
		"en": "◆ Act VI · Heart Restored, Dawn & The Chronicler ◆",
	},
	"brazier_banter": {
		"zh": "◆ 荒郊驱邪火盆 · 暂歇凝神 ◆",
		"en": "◆ By the Exorcism Brazier ◆",
	},
	"specter_victory": {
		"zh": "◆ 荒庙古道 · 孤魂暂退 ◆",
		"en": "◆ Desolate Road · Spirit Dispelled ◆",
	},
}

const CUTSCENES: Dictionary = {
	"opening_prologue": [
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "serene",
			"text_zh": "太原王生，早行。卯时薄雾未散，青石街巷尚静，唯有渠水与晨钟相伴。",
			"text_en": "Wang Sheng of Taiyuan walks out at dawn. Pale mist still clings to the quiet flagstones, broken only by canal ripples and the morning bell.",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "咦……前方石桥西畔，似有一名红衣女郎抱襆独奔，步履颇为艰难。且独自过去问个明白。",
			"text_en": "Wait... beyond the stone bridge in West Lane, a young maiden in crimson hurries alone with a bundle, stumbling at every step. Let me go see what troubles her.",
		},
	],
	"act1_meet_beauty": [
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "这位小娘子，何夙夜踽踽独行，抱襆而步履维艰？",
			"text_en": "Fair maiden, why do you hurry alone at this early hour, clutching a bundle with such faltering steps?",
		},
		{
			"speaker_id": "painted_beauty",
			"name_zh": "红衣美人",
			"name_en": "Crimson Beauty",
			"mood": "sorrowful",
			"text_zh": "行道之人，不能解愁忧，何劳相问。",
			"text_en": "A passing stranger cannot mend my sorrow--why trouble yourself to ask?",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "serene",
			"text_zh": "卿何愁忧？或可效力，不辞也。",
			"text_en": "Tell me your trouble. If my humble means can aid you, I will not refuse.",
		},
		{
			"speaker_id": "painted_beauty",
			"name_zh": "红衣美人",
			"name_en": "Crimson Beauty",
			"mood": "alluring",
			"text_zh": "父母贪赂，鬻妾朱门。嫡妒甚，朝詈而夕楚辱之，所弗堪也，将远遁耳。在亡之人，乌有定所。",
			"text_en": "My parents craved silver and sold me into a great house. The first wife's jealousy knows no bounds--scolded at dawn, beaten by dusk. A fugitive has nowhere left to go.",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "serene",
			"text_zh": "敝庐不远，即烦枉顾。且由我代携襆物，导卿同归东侧书斋避一避吧。",
			"text_en": "My humble house is not far--please honor it with your presence. Let me carry your bundle and guide you across the bridge to my study.",
		},
	],
	"act1_study_and_wife_warning": [
		{
			"speaker_id": "painted_beauty",
			"name_zh": "红衣美人",
			"name_en": "Crimson Beauty",
			"mood": "alluring",
			"text_zh": "此所良佳——竟无家口在此？如怜妾而活之，须秘密勿泄。",
			"text_en": "This quiet study suits well--no household servants within? If you pity me and spare my life, keep my presence secret from every soul.",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "serene",
			"text_zh": "小生诺之。你且暂匿外斋密室，过数日亦无人知也。",
			"text_en": "You have my word. Rest hidden in this inner chamber--days may pass and none shall know.",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "stern",
			"text_zh": "夫君，适才你神色匆匆携一女子入外斋，莫非是大家逃出之媵妾？来历不明，留之必生祸端，听妾一言，早早遣她去吧！",
			"text_en": "Husband, you secretly sheltered a strange maiden in the outer study--surely she is a noble household's runaway concubine! Keeping her invites ruin; send her away at once!",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "不过怜其孤苦，暂宿数日何妨？娘子未免多虑了……暮色渐沉，我且去市集走动一番。",
			"text_en": "She is merely pitiful and alone; a few days' shelter can bring no harm. You worry overmuch... Dusk is falling; I shall stroll out into Taiyuan Market.",
		},
	],
	"act2_daoist_warning": [
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "stern",
			"text_zh": "且慢！这位居士，方才何所遇？",
			"text_en": "Halt! Good scholar--whom did you meet of late?",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "并无所遇，道长何出此言？",
			"text_en": "No one at all. Why does the Daoist ask?",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "stern",
			"text_zh": "君身邪气萦绕，何言无？！",
			"text_en": "Foul demonic aura coils thick around your body--how dare you say no one?!",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "小生一向闭门读书，实无此事，道长切莫凭空生疑！",
			"text_en": "I keep strictly to my books--truly there is nothing! Do not conjure false dread!",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "solemn",
			"text_zh": "惑哉！世固有死将临而不悟者！",
			"text_en": "How blind! Truly there are fools in this world who stand at death's very brink and refuse to awaken!",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "那道人说话好生蹊跷……莫非借魇禳之术以猎食者？可明明如花丽人，何至于为妖……终究放心不下，还是独自回书斋瞧瞧。",
			"text_en": "Strange words... Could he merely be a charlatan peddling charms for coin? Yet a maiden fair as spring cannot be a demon... Still, my heart churns--I must return to the study and see for myself.",
		},
	],
	"window_peek_climax": [
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "书斋门内反杜，不得而入。我既逾垝垣而进，室门亦紧闭……且蹑足行至窗下，轻舐窗纸戳开一隙，往里窥之……",
			"text_en": "The study gate is bolted from within. Having scaled the crumbling garden wall, I creep on tiptoe beneath the glowing lattice, moisten the paper, and peer inside...",
		},
		{
			"speaker_id": "azure_yaksha",
			"name_zh": "青面獠牙夜叉",
			"name_en": "Azure-Fanged Yaksha",
			"mood": "sinister",
			"text_zh": "咯咯咯……眉梢添墨，唇点朱脂……这副铺在榻上的人皮终于描妥了。待老鬼振衣披上身，今夜便取那书生心肝下酒！",
			"text_en": "Heh-heh-heh... Dark ink for the brows, vermilion rouge upon the lips... This human skin spread across the couch is freshly painted. Once draped over my bones, tonight I feast on that scholar's warm heart!",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "horrified",
			"text_zh": "天呐！！榻前蹲着的竟是一头面翠色、齿巉巉如锯的恶鬼！它铺人皮于榻上、执彩笔而绘之——已而掷笔，举皮如振衣状披于身，霎时化作女子！！",
			"text_en": "Merciful Heavens!! Crouching by the couch is a green-faced, saw-toothed demon painting a flayed human skin with a crimson brush! Throwing down the brush, it shook the skin like a coat and draped it on--turning back into that fair maiden!!",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "horrified",
			"text_zh": "不可惊动此獠！快兽伏而出，立刻奔出城北荒庙古道，急寻方才那位铁冠道士救我性命！！",
			"text_en": "I must not make a sound! Crawl out on hands and knees--flee north along Desolate Temple Road and find that Iron-Crown Daoist to save my life!!",
		},
	],
	"act3_kneel_for_whisk": [
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "desperate",
			"text_zh": "道长救我！！小生有眼无珠，方才于窗下亲睹那女子乃青面锯齿厉鬼画皮所化——长跪叩首，求道长收妖救命！",
			"text_en": "Save me, Daoist!! I was blind as stone--through the lattice I beheld that maiden as a green-faced, saw-toothed fiend painting a human skin! On my knees I beg you, rid me of it!",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "solemn",
			"text_zh": "请遣除之。此物亦良苦，甫能觅代者，予亦不忍伤其生。",
			"text_en": "I shall bid it depart. Yet even such a creature suffers deeply; scarcely has it found a substitute body, and I cannot bear to slay its life outright.",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "stern",
			"text_zh": "拿去这柄【镇邪蝇拂】，归家切莫再入外斋，速将蝇拂悬于内室寝门之上。待明日天明，可往【青帝庙】来寻贫道。",
			"text_en": "Take this Exorcism Fly-Whisk. Dare not enter your outer study; return home and hang the whisk upon your inner bedroom door. Tomorrow, meet me at Qingdi Temple.",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "拜谢道长慈悲！小生这就携镇邪蝇拂赶回太原宅院，悬于寝门以度此夜！",
			"text_en": "A thousand thanks, Master Daoist! I will hurry back to Taiyuan and hang this whisk above our bedroom door before midnight!",
		},
	],
	"act3_midnight_heart_ripped": [
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "horrified",
			"text_zh": "外斋万不敢入，已将道长所赐蝇拂悬于寝门之上……已是一更许，门外怎有戢戢异响？我心胆俱裂不敢窥——夫人，劳你替我往门缝外瞧一眼！",
			"text_en": "I dare not enter the study--the Daoist's fly-whisk hangs above our bedroom door... Now at the first watch, what scratches outside? I dare not look--wife, peer out through the crack for me!",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "anxious",
			"text_zh": "门外立着的正是那红衣女子！她望见门楣上的蝇拂不敢迈步，只在暗雨中切齿瞪目……良久，终于转身离去了。",
			"text_en": "It is that crimson woman! She stares at the fly-whisk and dares not cross the threshold--standing in the dark rain gnashing her teeth... Wait--at last she turns away.",
		},
		{
			"speaker_id": "painted_beauty",
			"name_zh": "胭脂画皮",
			"name_en": "Crimson Painted Beauty",
			"mood": "furious",
			"text_zh": "道士吓我！终不然，宁入口而吐之耶！！——拿这破蝇拂碎作齑粉！！",
			"text_en": "The Daoist dares threaten me?! Would a beast spit out prey already in its jaws?! --SHATTER THIS CURSED WHISK!!",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "horrified",
			"text_zh": "呃啊——！！门扉崩裂了……救……胸口……！！",
			"text_en": "Aaaagh--!! The door is shattered--!! Help--my chest--!!",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "desperate",
			"text_zh": "夫君——！！婢子快点灯来！……天呐，夫君遭恶鬼裂腹剜心、腔血狼藉，已……已然气绝！呜咽不敢放声……我定要往荒郊寻铁冠道长，为夫君报仇雪恨！",
			"text_en": "My husband--!! Bring a candle, quick!! ...Heavens, the fiend tore open his chest and fled with his heart... He breathes no more! ...I must go alone to Desolate Road and summon the Iron-Crown Daoist!",
		},
	],
	"act4_chen_seeks_daoist": [
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "desperate",
			"text_zh": "道长！！昨夜一更，那画皮恶鬼竟折返撕碎蝇拂、破门裂我夫君之腹，掬心而去！求道长开恩擒妖！！",
			"text_en": "Master Daoist!! At the first watch that Painted Skin fiend returned, tore your whisk to shreds, burst the door, and ripped out my husband's heart! I beg you, hunt it down!!",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "furious",
			"text_zh": "我固怜之，鬼子乃敢尔！！夫人莫慌，贫道即刻提百年桃木剑随你同归查拿这厮！",
			"text_en": "I showed it mercy, and the wretched fiend dared do THIS?! Fear not, Lady Chen--I bring my Peachwood Sword at once!",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "stern",
			"text_zh": "仰首四望，阴煞未散——幸遁未远！且问二郎，南院是谁家宅舍？",
			"text_en": "Scanning the eaves, its yin miasma lingers close--thankfully it has not fled far! Tell me, Erlang, whose house stands in the South Courtyard?",
		},
		{
			"speaker_id": "erlang",
			"name_zh": "王生弟 · 二郎",
			"name_en": "Erlang (Wang's Brother)",
			"mood": "anxious",
			"text_zh": "正是小生所居之舍！方才问过内人，清晨果有一陌生老妪来佣为仆家操作，如今尚在南院堂中！",
			"text_en": "My own quarters, Master Daoist! I asked my wife just now--an unfamiliar old crone came at dawn seeking kitchen work, and she is still inside the South Courtyard!",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "resolute",
			"text_zh": "即是此物矣！夫人请持古铜照妖镜护持侧翼，随贫道直入南院讨孽！",
			"text_en": "That is the very fiend! Lady Chen, raise your Ancient Exorcism Mirror and guard the flank--into the South Courtyard!",
		},
	],
	"boss_confrontation": [
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "furious",
			"text_zh": "南院伪装老妪者，休想遁逃！孽鬼，偿我拂子来！！",
			"text_en": "You posing as an old crone in this courtyard--nowhere to flee! Vile fiend, give me back my fly-whisk!!",
		},
		{
			"speaker_id": "painted_beauty",
			"name_zh": "胭脂画皮",
			"name_en": "Crimson Painted Beauty",
			"mood": "mocking",
			"text_zh": "咯咯咯……老妪皮相既已被识破，便留你不得！区区一介道士与哭丧弱妇，也敢闯进南院拦我？",
			"text_en": "Heh-heh-heh... So you saw through my old crone disguise! Do a solitary Daoist and a weeping widow truly hope to bar my path?!",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "resolute",
			"text_zh": "古铜照妖镜——开！恶鬼，还我夫君心命来！道长，陈氏以镜光破它妖盾、以兰心护持气血！",
			"text_en": "Ancient Exorcism Mirror--shine forth! Fiend, give back my husband's heart! Master Daoist, I will expose its guard and mend our wounds!",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "stern",
			"text_zh": "好一位刚烈贤妻！桃木斩妖剑与照妖镜光齐出，击碎其护身妖盾，今夜绝不姑息！",
			"text_en": "Well spoken, brave Lady Chen! Strike together with Peachwood Sword and Mirror Light--shatter its guard and show no mercy!",
		},
	],
	"boss_phase2_bark": [
		{
			"speaker_id": "painted_beauty",
			"name_zh": "胭脂画皮",
			"name_en": "Crimson Painted Beauty",
			"mood": "furious",
			"text_zh": "啊——！！桃木剑击得我人皮划然而脱！！既然藏不住了，那就彻底现出本来面目！！",
			"text_en": "Aaaah--!! Your peachwood blade rips my painted skin clean off!! If I can hide no more, then behold my true form!!",
		},
		{
			"speaker_id": "azure_yaksha",
			"name_zh": "青面獠牙夜叉",
			"name_en": "Azure-Fanged Yaksha",
			"mood": "furious",
			"text_zh": "吼——！！青面獠牙夜叉在此！今日定将尔等道士与妇人一并撕作血食！",
			"text_en": "RAAARGH--!! Tremble before the Azure-Fanged Yaksha! Priest and widow alike, I shall tear you limb from limb!",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "resolute",
			"text_zh": "道长稳住剑阵！古铜照妖镜已锁住它真身破绽，绝不可退后半步！",
			"text_en": "Hold the formation, Master Daoist! My Exorcism Mirror has locked onto its true form--not one step back!",
		},
	],
	"act4_exorcism_gourd_scroll": [
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "triumphant",
			"text_zh": "恶鬼卧嗥如猪——受死吧！百年桃木剑，枭其首！！",
			"text_en": "The fiend rolls howling on the stones--take its head with the Peachwood Sword!!",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "solemn",
			"text_zh": "妖躯已化浓烟匝地作堆！拔开葫芦塞——飗飗然如口吸气，瞬息黑烟尽收！再拾起地上这副眉目手足俱备的人皮，卷作画轴收入囊中。",
			"text_en": "Its body collapses into dense black smoke! Uncork the gourd--whoosh, every wisp drawn inside in a breath! Now I lift the intact painted human skin, roll it like a painting scroll, and stow it away.",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "desperate",
			"text_zh": "道长且慢走！！妖鬼虽诛，然我夫君心已遭剜，敢问天地之间，可有起死回生之法？！",
			"text_en": "Wait, Master Daoist!! The demon is slain, yet my husband's heart is gone--is there any art under Heaven to bring back the dead?!",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "solemn",
			"text_zh": "我术浅，诚不能起死……然我指一人，或能之，往求必合有效。市上有疯者，时卧粪土中。试叩而哀之——倘狂辱夫人，夫人切勿怒也！",
			"text_en": "My humble arts cannot raise the dead... Yet one soul in Taiyuan Market might: a mad beggar who lies in the mire. Implore him on your knees--and though he revile or strike you, you must NOT grow angry!",
		},
	],
	"act5_beggar_trial_intro": [
		{
			"speaker_id": "mad_beggar",
			"name_zh": "市井奇丐",
			"name_en": "Mad Beggar",
			"mood": "enigmatic",
			"text_zh": "烂泥里打滚喽，涕泪三尺长……世人争皮囊，谁解生死方——哈哈！哟，佳人爱我乎？",
			"text_en": "Rolling in the mire, snot three feet long... Mortals chase painted skins, who knows life's song--hah! Well now, does the lovely lady fancy me?",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "desperate",
			"text_zh": "（鼻涕垂地、秽不可近……必是道长所指奇丐！）仙师莫笑，妾夫王生遭画皮妖鬼剜心而死，铁冠道长言唯有您能活之，妾膝行哀求您慈悲！",
			"text_en": "(Filthy beyond approach... yet this must be the sage the Daoist named!) Mock me not, Immortal--my husband's heart was stolen by a Painted Skin demon. On my knees across the mud, I beg you to save him!",
		},
		{
			"speaker_id": "mad_beggar",
			"name_zh": "市井奇丐",
			"name_en": "Mad Beggar",
			"mood": "furious",
			"text_zh": "人尽夫也，活之何为？！异哉！人死而乞活于我，我阎摩耶？！——吃我一竹杖！！",
			"text_en": "Any man could be your husband--why bring this one back?! Outrageous! Begging life from me--am I King Yama of the Underworld?! --Take my bamboo staff!!",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "resolute",
			"text_zh": "（肩头剧痛，市人渐集如堵……可道长嘱托犹在耳畔！）打得好！只要能救夫君，千杖万辱陈氏一并受了，绝不敢生半分怨怼！",
			"text_en": "(The staff bites deep, and the market crowd rings us like a wall... Yet I remember the Daoist's warning!) Strike as you will! So long as my husband lives, I endure a thousand blows without anger!",
		},
	],
	"act5_beggar_swallow_and_vanish": [
		{
			"speaker_id": "mad_beggar",
			"name_zh": "市井奇丐",
			"name_en": "Mad Beggar",
			"mood": "mocking",
			"text_zh": "呸！咯痰唾盈把，举向陈口——食之！！",
			"text_en": "Pah! A palm full of filthy phlegm thrust to your lips--EAT IT!!",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "resolute",
			"text_zh": "（双颊红涨如火，几欲作呕……然念道长之嘱，为夫君活命，强啖之！）……咕咚……噫！入喉中竟硬如团絮，格格而下，停结胸间！",
			"text_en": "(My cheeks burn scarlet with shame... yet remembering the Daoist's words, for my husband's life, I swallow it!) ...Ugh! Down my throat it feels hard as knotted cotton, grating to lodge inside my chest!",
		},
		{
			"speaker_id": "mad_beggar",
			"name_zh": "市井奇丐",
			"name_en": "Mad Beggar",
			"mood": "triumphant",
			"text_zh": "佳人爱我哉！！哈哈哈哈——！",
			"text_en": "The lovely lady TRULY loves me!! Hah-hah-hah-hah--!",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "sorrowful",
			"text_zh": "疯丐竟大笑起行不顾，直入青帝庙而去……庙前庙后冥搜无踪，殊无端兆。食唾之羞、丧夫之痛，唯有速返书斋独抱夫尸敛伤……",
			"text_en": "He rose laughing without looking back and vanished inside Qingdi Temple... Searching front and back leaves not a trace. Consumed by grief and humiliation, let me return to the study and tend my husband's body...",
		},
	],
	"ending_epilogue": [
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "desperate",
			"text_zh": "家人皆畏血秽伫望于门外，无敢近者。王郎，唯有陈氏独抱你尸，为你收理胸肠……呜啊——哭极声嘶，胸中怎的顿然翻涌欲呕……！",
			"text_en": "Every relative stands afar in terror of the blood. My husband, I alone will hold your body and tend your chest... Sob--my voice breaks, and my throat suddenly heaves--!",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "resolute",
			"text_zh": "——！！喉中硬结突奔而出，不及回首，已落夫君腔中！！……这竟是一颗活生生的人心，在腔中突突犹跃，热气腾蒸如烟然！！快以两手急合其腔，撕裂缣帛急急束紧！",
			"text_en": "--!! The hard knot burst from my throat and fell straight into his open chest!! ...It is a LIVING HUMAN HEART, throbbing warmly and steaming like incense smoke!! Quick--press his ribs shut and bind them tight with silk strips!",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "serene",
			"text_zh": "覆以暖衾守候至中夜，启视之——有鼻息矣！……晨光破晓，夫君竟真的睁眼复生了！！",
			"text_en": "Covered with warm quilts through midnight, I lift the edge to look--a warm, steady breath!! ...And as dawn breaks over Taiyuan, my husband opens his eyes alive!!",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "serene",
			"text_zh": "……恍惚若梦，只觉腹间隐隐微痛，胸口已结痂如钱，寻即痊愈。陈氏，往后余生，我再不惑于皮相虚华，唯愿与你相守白头。",
			"text_en": "...All feels like a lingering dream, save a dull ache in my chest where a coin-sized scar already heals. Lady Chen, never again shall I be blinded by painted facades; let us walk peacefully for all our days.",
		},
		{
			"speaker_id": "chronicler",
			"name_zh": "异史氏曰 · 蒲松龄",
			"name_en": "The Chronicler · Pu Songling",
			"mood": "reflective",
			"text_zh": "异史氏曰：愚哉世人！明明妖也，而以为美。迷哉愚人！明明忠也，而以为妄。然爱人之色而渔之，妻亦将食人之唾而甘之矣。天道好还，但愚而迷者不悟耳，可哀也夫！",
			"text_en": "Thus speaks the Chronicler: How foolish are mortals! Clearly a demon, yet taken for beauty. How blinded are fools! Clearly faithful counsel, yet dismissed as folly. Yet he who covets another's painted charm shall see his own wife swallow another's filth and count it sweet. Heaven's way ever turns full circle--alas, the blinded never awaken!",
		},
	],
	"brazier_banter": [
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "solemn",
			"text_zh": "荒道阴风刺骨，唯有此尊驱邪火盆尚存一丝阳火。暂歇片刻，敛息凝神，莫叫阴煞乘虚而入。",
			"text_en": "The desolate wind cuts to the bone; only this exorcism brazier holds back the yin chill. Rest a moment and steady your spirit.",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "resolute",
			"text_zh": "纵使前路妖雾漫天，只要心火不灭，便无所畏惧。",
			"text_en": "Even if demonic mist shrouds the road ahead, so long as the hearth within stays lit, I will not falter.",
		},
	],
	"specter_victory": [
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "呼……荒坟恶鬼总算暂退！不敢久留，快沿古道寻见铁冠道长！",
			"text_en": "Phew... The grave specter is repelled at last! No time to linger--I must find the Iron-Crown Daoist along this road!",
		},
	],
}

const POST_VICTORY_NPC_LINES: Dictionary = {
	"watchman_zhao": {
		"lines_zh": [
			"梆——天亮喽！太原城头的阴雾一扫而空，连巷口的大红灯笼都透着暖意！",
			"听说王相公大难不死、陈夫人贤名传遍太原，铁冠道长更在南院收了那头画皮恶鬼——老汉今儿可算能安安心心喝口热茶睡个好觉啦！"
		],
		"lines_en": [
			"Clang--dawn is here! The freezing mist over Taiyuan has lifted, and even the market lanterns glow warm again!",
			"Word has it Master Wang survived, Lady Chen's devotion moved Heaven, and the Iron-Crown Daoist sealed that Painted Skin fiend! Tonight I can finally sleep in peace!"
		],
	},
	"apothecary_zhou": {
		"lines_zh": [
			"太好了！济世堂的艾草炉火重新烧得旺旺的，城中百姓再不必提心吊胆了。",
			"王相公、陈夫人与诸位若还想在太原夜市或北郊古道走走，老夫铺里的安神定魂汤与清心朱砂茶随时为您留着！"
		],
		"lines_en": [
			"Wonderful news! The mugwort brazier in Jishitang burns bright once more, and Taiyuan's folk can breathe easy again.",
			"Whenever you and your companions wish to stroll the market or the northern road, my Soul-Calming Soup and Cinnabar Clarity Tea are always ready for you!"
		],
	},
}

const CREDITS_LINES_ZH: Array[String] = [
	"◆ 《画皮·太原诡夜》 ◆",
	"Painted Skin: Taiyuan Nocturne",
	"",
	"原著灵感 · 蒲松龄《聊斋志异·画皮》",
	"改编剧本 · 六幕双视角忠实志怪志",
	"",
	"【主要登场人物】",
	"王生 — 太原书生 · 第一至三幕主角 · 朱砂点笔与焚邪火符",
	"陈氏 — 坚毅贤妻 · 第四至六幕主角 · 古铜照妖镜与兰心回春",
	"铁冠道人 — 降魔道长 · 桃木斩妖与拂尘五雷诀",
	"市井奇丐 — 藏拙仙丐 · 试心赐丹 · 打狗竹杖与葫芦玄霜",
	"胭脂画皮 / 青面獠牙夜叉 — 千年画皮妖鬼",
	"更夫老赵 · 济世堂周掌柜 · 王生弟二郎 — 太原众生",
	"",
	"【异史氏警世铭】",
	"愚哉世人！明明妖也，而以为美。",
	"迷哉愚人！明明忠也，而以为妄。",
	"",
	"★ 已解锁终章后日谈：四杰重聚自由探索模式！",
	"感谢您游玩《画皮·太原诡夜》 HD-2D 志怪回合制 RPG！",
]

const CREDITS_LINES_EN: Array[String] = [
	"◆ Painted Skin: Taiyuan Nocturne ◆",
	"Based on Pu Songling's Liaozhai Zhiyi: The Painted Skin",
	"",
	"Six-Act Dual-POV Supernatural HD-2D Turn-Based JRPG",
	"",
	"[ Dramatis Personae ]",
	"Wang Sheng — Taiyuan Scholar (Acts I-III POV · Cinnabar Brush & Vermilion Talisman)",
	"Lady Chen — Devoted Wife (Acts IV-VI POV · Exorcism Mirror & Orchid Mend)",
	"Iron-Crown Daoist — Exorcist (Peachwood Slash & Five-Thunder Whisk)",
	"Mad Beggar — Drunken Immortal (Trial of Devotion · Bamboo Strike & Gourd Frost)",
	"Crimson Painted Beauty / Azure-Fanged Yaksha — Demon of the Painted Skin",
	"Watchman Zhao · Apothecary Zhou · Erlang — Citizens of Taiyuan",
	"",
	"[ The Chronicler's Epigram ]",
	"How foolish are mortals: clearly a demon, yet taken for beauty;",
	"clearly faithful counsel, yet dismissed as folly.",
	"",
	"★ Unlocked Post-Game Free Roam: All 4 Heroes Reunited!",
	"Thank you for playing Painted Skin: Taiyuan Nocturne!",
]


static func has_cutscene(scene_key: String) -> bool:
	return CUTSCENES.has(scene_key)


static func get_cutscene(scene_key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not CUTSCENES.has(scene_key):
		return result
	var raw_lines: Array = CUTSCENES[scene_key]
	for item in raw_lines:
		if typeof(item) == TYPE_DICTIONARY:
			result.append((item as Dictionary).duplicate(true))
	return result


static func get_scene_header(scene_key: String, locale: String = "zh") -> String:
	if SCENE_HEADERS.has(scene_key):
		var hdr: Dictionary = SCENE_HEADERS[scene_key]
		return str(hdr.get("zh" if locale == "zh" else "en", ""))
	return "◆ 画皮·太原诡夜 ◆" if locale == "zh" else "◆ Painted Skin: Taiyuan Nocturne ◆"


static func get_act_party_header(act_id: String, active_ids: Array[String], locale: String = "zh") -> String:
	if ACT_METADATA.has(act_id):
		var meta: Dictionary = ACT_METADATA[act_id]
		if act_id == "act4_chen_seeks_daoist_exorcism" and active_ids.size() >= 2:
			return str(meta.get("duo_zh" if locale == "zh" else "duo_en", ""))
		return str(meta.get("party_zh" if locale == "zh" else "party_en", ""))
	return (
		"太原驱魔一行 · 队伍状态与补给"
		if locale == "zh"
		else "TAIYUAN EXORCISTS · STATUS & SUPPLIES"
	)


static func get_mood_label(mood_key: String, locale: String = "zh") -> String:
	if MOOD_LABELS.has(mood_key):
		var entry: Dictionary = MOOD_LABELS[mood_key]
		return str(entry.get("zh" if locale == "zh" else "en", ""))
	return ""


static func get_speaker_accent_color(speaker_id: String) -> Color:
	if SPEAKER_COLORS.has(speaker_id):
		return SPEAKER_COLORS[speaker_id] as Color
	return Color(0.96, 0.84, 0.44)


static func get_credits_lines(locale: String = "zh") -> Array[String]:
	var src: Array[String] = CREDITS_LINES_ZH if locale == "zh" else CREDITS_LINES_EN
	var out: Array[String] = []
	for line in src:
		out.append(line)
	return out


static func get_portrait_path(speaker_id: String) -> String:
	if not PORTRAIT_MAP.has(speaker_id):
		return ""
	var path := str(PORTRAIT_MAP[speaker_id])
	if not path.is_empty() and ResourceLoader.exists(path):
		return path
	return ""


static func get_post_victory_npc_lines(npc_id: String) -> Dictionary:
	if POST_VICTORY_NPC_LINES.has(npc_id):
		return (POST_VICTORY_NPC_LINES[npc_id] as Dictionary).duplicate(true)
	return {}
