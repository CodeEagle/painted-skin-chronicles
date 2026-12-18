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
}

const SCENE_HEADERS: Dictionary = {
	"opening_prologue": {
		"zh": "◆ 第一幕 · 太原雨夜遇姝 ◆",
		"en": "◆ Act I · Crimson Beauty in the Taiyuan Rain ◆",
	},
	"window_peek_climax": {
		"zh": "◆ 第二幕 · 书斋窗纸窥画皮 ◆",
		"en": "◆ Act II · Peeking Through the Study Lattice ◆",
	},
	"brazier_banter": {
		"zh": "◆ 第三幕 · 荒道炉火话赤心 ◆",
		"en": "◆ Act III · Vows by the Exorcism Brazier ◆",
	},
	"specter_victory": {
		"zh": "◆ 第四幕 · 荒坟破阵得拂尘 ◆",
		"en": "◆ Act IV · The Horsetail Whisk Talisman ◆",
	},
	"boss_confrontation": {
		"zh": "◆ 第五幕 · 降魔院对决胭脂妖 ◆",
		"en": "◆ Act V · Confrontation at the Exorcism Courtyard ◆",
	},
	"boss_phase2_bark": {
		"zh": "◆ 剥皮现形 · 青面獠牙夜叉 ◆",
		"en": "◆ The Skin Is Shed · Azure-Fanged Yaksha ◆",
	},
	"ending_epilogue": {
		"zh": "◆ 终幕 · 奇丐还心与《异史氏曰》 ◆",
		"en": "◆ Epilogue · Restored Heart & The Chronicler's Word ◆",
	},
}

const CUTSCENES: Dictionary = {
	"opening_prologue": [
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "太原暮雨淅沥，我在城西青石巷拾得这位泪眼盈盈的红衣孤女，已将她安置在自家书斋避雨……只是不知为何，回市集一路总觉脊背发寒。",
			"text_en": "In the twilight rain of Taiyuan I found this weeping maiden in crimson along West Stone Lane and sheltered her in my study... yet a strange chill crawls down my spine.",
		},
		{
			"speaker_id": "painted_beauty",
			"name_zh": "红衣美人",
			"name_en": "Crimson Beauty",
			"mood": "alluring",
			"text_zh": "郎君莫怕，妾身只求借君书斋一盏暖烛、半席安眠。今夜风急雨紧，待郎君归来，妾身自当好生描眉相候。",
			"text_en": "Fear not, dear scholar. I ask only a single warm candle and quiet shelter in your study. When you return tonight, I shall have painted my brows anew for you.",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "stern",
			"text_zh": "且慢！这位书生请留步——贫道观君印堂发黑、邪气绕顶，祸在旦夕！你方才莫非遇上了什么不干净的东西？",
			"text_en": "Halt, scholar! Dark miasma coils above your brow--lethal demonic aura hangs over you, and doom is at hand! What unholy creature crossed your path?",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "道长休要危言耸听！书斋里不过是一位楚楚可怜的逃难女子……等等，方才更夫老赵也说她在灯下全无影子？",
			"text_en": "Good Daoist, do not speak so grimly! She is merely a helpless runaway in my study... Wait--did Night Watchman Zhao also claim she casts no shadow?",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "resolute",
			"text_zh": "夫君莫再迟疑。我已带上了祖传铜镜，无论书斋里藏着美人还是妖孽，陈氏都与你同去一看究竟，绝不让邪祟伤你分毫！",
			"text_en": "Hesitate no more, my husband. I have brought our heirloom bronze mirror. Whether beauty or fiend hides in that study, I will stand beside you and let no evil harm you!",
		},
		{
			"speaker_id": "mad_beggar",
			"name_zh": "市井奇丐",
			"name_en": "Mad Beggar",
			"mood": "enigmatic",
			"text_zh": "哈哈哈哈！皮相画得再娇艳，终究遮不住一颗吃人的夜叉心！蠢书生，你且去舔破那扇窗纸瞧瞧，老乞丐就在暗处看戏喽！",
			"text_en": "Hah-hah-hah! Paint the skin as fair as spring blossoms, it still hides a man-eating Yaksha's heart! Go on, foolish scholar--peek through that window paper while this old beggar watches!",
		},
	],
	"window_peek_climax": [
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "门扉反锁，灯烛摇曳，里头还传来沙沙的落笔声……让我轻轻沾湿窗纸，拨开一道小孔往里瞧去……",
			"text_en": "The door is bolted from within, the candle flickers, and a dry brush scrapes inside... Let me moisten the lattice paper and peer through a tiny pinhole...",
		},
		{
			"speaker_id": "azure_yaksha",
			"name_zh": "青面獠牙夜叉",
			"name_en": "Azure-Fanged Yaksha",
			"mood": "sinister",
			"text_zh": "咯咯咯……眉梢再添一笔朱砂，唇畔再点三分胭脂……这副美人画皮铺在榻上描妥了，待披上身，那书生的热心肝便是今夜佳肴！",
			"text_en": "Heh-heh-heh... One stroke of vermilion on the brow, crimson rouge upon the lips... Once this human skin laid across the couch is freshly painted, that scholar's warm heart will be tonight's feast!",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "horrified",
			"text_zh": "天呐！！那根本不是什么美人——榻前蹲着的竟是一尊青面獠牙、锯齿森然的恶鬼，正握着彩笔在描画一张剥下来的人皮！！",
			"text_en": "Merciful Heavens!! That is no maiden--crouching by the couch is a green-faced, jagged-fanged demon stroking a flayed human skin with a crimson brush!!",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "resolute",
			"text_zh": "夫君快退后！它已察觉窗外动静，化作红烟遁往城北降魔院去了！道长，我们该如何破除它的妖法？",
			"text_en": "Step back, my husband! It heard us at the lattice and fled north in crimson smoke toward the Exorcism Courtyard! Daoist, how do we break its sorcery?",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "stern",
			"text_zh": "此獠乃百年画皮鬼，已用阴煞封锁降魔院大门。须即刻沿城北荒庙古道前行，击溃守路荒坟鬼卒，取回贫道遗落的拂尘道符，方能斩草除根！",
			"text_en": "That fiend is a century-old Painted Skin demon; it has sealed the Exorcism Courtyard with yin miasma. March down Desolate Temple Road, defeat the Grave Specter, and recover my Horsetail Whisk Talisman!",
		},
	],
	"brazier_banter": [
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "anxious",
			"text_zh": "荒道寒风刺骨，唯有这尊驱邪火盆尚存一丝阳气……陈氏，全怪我一时色迷心窍引狼入室，连累你陪我走这趟鬼门关。",
			"text_en": "The desolate wind cuts to the bone; only this exorcism brazier holds back the chill... Lady Chen, my foolish infatuation brought this nightmare upon us. I have dragged you into peril.",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "resolute",
			"text_zh": "夫妻本是一体，此时说甚连累不连累？只要你我同心，纵使前方是刀山阴风、画皮恶鬼，我也绝不松开你的手。",
			"text_en": "Husband and wife share one fate--why speak of blame now? So long as our hearts remain steadfast, I will not let go of your hand, even before blades and skin-stealing fiends.",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "solemn",
			"text_zh": "好一位刚烈贤妻！贫道云游三十载，曾立誓见妖必诛，可世间最坚韧的护身符，往往不是朱砂黄纸，而是不离不弃的真情。",
			"text_en": "What a fierce and devoted wife! In thirty years of wandering I swore never to spare a demon--yet the strongest ward against darkness is seldom vermilion paper, but unwavering love.",
		},
		{
			"speaker_id": "mad_beggar",
			"name_zh": "市井奇丐",
			"name_en": "Mad Beggar",
			"mood": "enigmatic",
			"text_zh": "嘿嘿，小娘子这番话老乞丐记在酒葫芦里了！记住喽：皮囊破了能重画，人心碎了可难补——唯有甘受屈辱的赤诚之念，方能叫死心复生！",
			"text_en": "Heh-heh, this old beggar will seal those words inside his gourd! Mark me: a torn skin can be repainted, yet a shattered heart can only be mended by selfless devotion!",
		},
	],
	"specter_victory": [
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "triumphant",
			"text_zh": "无量天尊！荒坟鬼卒既已伏诛，这枚浸润雷法阳气的【拂尘道符】终于重归掌中。",
			"text_en": "Praise the Heavens! With the Grave Specter vanquished, my thunder-blessed Horsetail Whisk Talisman is back in our hands.",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "resolute",
			"text_zh": "符光耀目，前方降魔院的血雾结界已在动摇！快走，绝不能再让那妖鬼害了太原百姓！",
			"text_en": "Its golden seal shines bright--the crimson ward over the Exorcism Courtyard is already cracking! Hurry, before that demon claims another soul in Taiyuan!",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "solemn",
			"text_zh": "昔日是我贪恋虚幻皮相，今夜便由我亲手执朱砂笔，与诸位共斩画皮妖邪！",
			"text_en": "Once I was blinded by a painted illusion. Tonight I raise my cinnabar brush beside you all to end this nightmare!",
		},
	],
	"boss_confrontation": [
		{
			"speaker_id": "painted_beauty",
			"name_zh": "胭脂画皮",
			"name_en": "Crimson Painted Beauty",
			"mood": "mocking",
			"text_zh": "咯咯咯……王郎，窗纸外那一眼还没看够么？世人皆爱画卷上的如花美眷，怎的见了奴家真容，倒反拿桃木剑相向了？",
			"text_en": "Heh-heh-heh... Dear Wang Sheng, was one peek through the lattice not enough? Mortals adore a painted scroll of beauty--why raise peachwood blades the moment you see beneath the silk?",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "stern",
			"text_zh": "住口！你以恶鬼之躯披美人画皮，专诱凡人剜心噬魂！今日拂尘道符在此，休想再以幻相惑我！",
			"text_en": "Silence! You cloak a ghoul's body in painted human skin to devour mortal hearts! With the Whisk Talisman in hand, your illusions hold no sway over me!",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "resolute",
			"text_zh": "古铜照妖镜——开！妖孽，在清光之下收起你那副假面皮囊吧！",
			"text_en": "Ancient Exorcism Mirror--shine forth! Fiend, let pure light strip away your stolen mask!",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "stern",
			"text_zh": "众人当心！此妖画皮未破之时阴寒诡谲，须借剑、光、火、霜击碎其护身妖盾，再一鼓作气镇杀！",
			"text_en": "Stay sharp, everyone! Shatter her demonic shield with Sword, Light, Fire, and Frost, then strike with full resolve!",
		},
		{
			"speaker_id": "painted_beauty",
			"name_zh": "胭脂画皮",
			"name_en": "Crimson Painted Beauty",
			"mood": "alluring",
			"text_zh": "好一个痴情娘子、多事道士！那就让你们亲眼瞧瞧，这太原城里究竟是谁剥谁的皮、谁夺谁的心！",
			"text_en": "A stubborn wife and a meddlesome priest! Come then--let us see whose skin is torn and whose heart is claimed tonight!",
		},
	],
	"boss_phase2_bark": [
		{
			"speaker_id": "painted_beauty",
			"name_zh": "胭脂画皮",
			"name_en": "Crimson Painted Beauty",
			"mood": "furious",
			"text_zh": "啊——！！镜光灼碎了我的画皮！既然你们如此厌恶这张美人脸……那就彻底撕了它！！",
			"text_en": "Aaaah--!! Your mirror light burns through my painted skin! If you despise this fair face so much... then I shall TEAR IT OFF!!",
		},
		{
			"speaker_id": "azure_yaksha",
			"name_zh": "青面獠牙夜叉",
			"name_en": "Azure-Fanged Yaksha",
			"mood": "furious",
			"text_zh": "剥皮现形！！吼——！凡夫俗子，跪伏在青面夜叉的利爪与血焰之下颤抖吧！",
			"text_en": "THE SKIN IS SHED!! RAAARGH--! Tremble, mortals, before the claws and blood-flame of the Azure-Fanged Yaksha!",
		},
		{
			"speaker_id": "mad_beggar",
			"name_zh": "市井奇丐",
			"name_en": "Mad Beggar",
			"mood": "resolute",
			"text_zh": "哈哈！总算露出本来面目了！诸位稳住阵脚，破它真身妖盾，今夜定叫它魂飞魄散！",
			"text_en": "Hah! Now its true face shows at last! Hold fast, friends--break its true form and scatter it to ash!",
		},
	],
	"ending_epilogue": [
		{
			"speaker_id": "azure_yaksha",
			"name_zh": "青面獠牙夜叉",
			"name_en": "Azure-Fanged Yaksha",
			"mood": "horrified",
			"text_zh": "不……不可能……千年修为竟毁于一介书生与凡妇之手……画皮化烟……我心不甘……",
			"text_en": "No... impossible... centuries of dark sorcery undone by a scholar and a mortal wife... my painted skin turns to smoke...",
		},
		{
			"speaker_id": "lady_chen",
			"name_zh": "陈氏",
			"name_en": "Lady Chen",
			"mood": "anxious",
			"text_zh": "夫君！方才恶鬼临死反扑伤及你心脉……奇丐前辈，求您显露仙法，无论要我吞咽何等苦涩污秽，只求救回我夫君性命！",
			"text_en": "My husband! The fiend's dying strike pierced your chest... Venerable Beggar, I implore your immortal mercy--whatever bitter trial I must endure, please save his life!",
		},
		{
			"speaker_id": "mad_beggar",
			"name_zh": "市井奇丐",
			"name_en": "Mad Beggar",
			"mood": "serene",
			"text_zh": "痴人啊痴人，真是个至诚贤妇！老丐葫芦里这枚金丹化作温热心泉，早已感念你的赤诚——去吧，令王生心脉复跳，沉疴尽除！",
			"text_en": "Ah, what a steadfast and loving soul! Moved by your devotion, the golden elixir within my gourd restores his torn heart--rise, Wang Sheng, whole once more!",
		},
		{
			"speaker_id": "wang_sheng",
			"name_zh": "王生",
			"name_en": "Wang Sheng",
			"mood": "serene",
			"text_zh": "胸口暖意回流……天亮了。陈氏，往后余生，我再不惑于皮相虚华，唯愿与你粗茶淡饭、相守白头。",
			"text_en": "Warmth returns to my chest... and dawn breaks over Taiyuan. Lady Chen, never again shall I be deceived by painted facades; let us walk peacefully together for all our days.",
		},
		{
			"speaker_id": "iron_daoist",
			"name_zh": "铁冠道人",
			"name_en": "Iron-Crown Daoist",
			"mood": "solemn",
			"text_zh": "画皮散作轻烟，太原晨钟已鸣。奇丐仙师飘然远去，贫道亦该云游四海了——愿世人常怀明镜，不堕妖妄。",
			"text_en": "The painted skin has vanished into dawn mist, and Taiyuan's morning bell rings clear. The Immortal Beggar has slipped away, and I too must wander on--may mortals keep a clear mirror in their hearts.",
		},
		{
			"speaker_id": "chronicler",
			"name_zh": "异史氏曰 · 蒲松龄",
			"name_en": "The Chronicler · Pu Songling",
			"mood": "reflective",
			"text_zh": "异史氏曰：愚哉世人！明明妖也，而以为美。迷哉愚人！明明忠也，而以为妄。然爱人之色而渔之，妻亦将食人之唾而甘之矣。天道好还，但愚而迷者不悟耳！",
			"text_en": "Thus speaks the Chronicler: How foolish are mortals! Clearly a demon, yet taken for beauty; clearly faithful counsel, yet dismissed as folly. Heaven's justice ever turns full circle--if only the blinded would awaken!",
		},
	],
}

const POST_VICTORY_NPC_LINES: Dictionary = {
	"watchman_zhao": {
		"lines_zh": [
			"梆——天亮喽！太原城头的阴雾一扫而空，连巷口的大红灯笼都透着暖意！",
			"听说王相公、陈夫人同铁冠道长在降魔院斩了那头画皮恶鬼——老汉巡夜三十年，今儿可算能安安心心喝口热茶睡个好觉啦！"
		],
		"lines_en": [
			"Clang--dawn is here! The freezing mist over Taiyuan has lifted, and even the market lanterns glow warm again!",
			"Word has it you, Lady Chen, and the Iron-Crown Daoist vanquished that Painted Skin fiend! Thirty years on the night watch, and today I can finally sleep in peace!"
		],
	},
	"apothecary_zhou": {
		"lines_zh": [
			"太好了！济世堂的艾草炉火重新烧得旺旺的，城中百姓再不必提心吊胆了。",
			"王相公与陈夫人若还想在太原夜市或北郊古道走走，老夫铺里的安神定魂汤与清心朱砂茶随时为您留着！"
		],
		"lines_en": [
			"Wonderful news! The mugwort brazier in Jishitang burns bright once more, and Taiyuan's folk can breathe easy again.",
			"Whenever you and Lady Chen wish to stroll the market or the northern road, my Soul-Calming Soup and Cinnabar Clarity Tea are always ready for you!"
		],
	},
}

const CREDITS_LINES_ZH: Array[String] = [
	"◆ 《画皮·太原诡夜》 ◆",
	"Painted Skin: Taiyuan Nocturne",
	"",
	"原著灵感 · 蒲松龄《聊斋志异·画皮》",
	"改编剧本 · 太原诡夜六幕志怪志",
	"",
	"【主要登场人物】",
	"王生 — 太原书生 · 朱砂点笔与焚邪火符",
	"陈氏 — 坚毅贤妻 · 古铜照妖镜与兰心回春",
	"铁冠道人 — 降魔道长 · 桃木斩妖与拂尘五雷诀",
	"市井奇丐 — 藏拙仙丐 · 打狗竹杖与葫芦玄霜",
	"胭脂画皮 / 青面獠牙夜叉 — 千年画皮妖鬼",
	"更夫老赵 · 济世堂周掌柜 — 太原夜市众生",
	"",
	"【异史氏警世铭】",
	"愚哉世人！明明妖也，而以为美。",
	"迷哉愚人！明明忠也，而以为妄。",
	"",
	"感谢您游玩《画皮·太原诡夜》 HD-2D 志怪回合制 RPG！",
]

const CREDITS_LINES_EN: Array[String] = [
	"◆ Painted Skin: Taiyuan Nocturne ◆",
	"Based on Pu Songling's Liaozhai Zhiyi: The Painted Skin",
	"",
	"Six-Act Supernatural HD-2D Turn-Based JRPG",
	"",
	"[ Dramatis Personae ]",
	"Wang Sheng — Taiyuan Scholar (Cinnabar Brush & Vermilion Talisman)",
	"Lady Chen — Devoted Wife (Exorcism Mirror & Orchid Mend)",
	"Iron-Crown Daoist — Exorcist (Peachwood Slash & Five-Thunder Whisk)",
	"Mad Beggar — Drunken Immortal (Bamboo Strike & Gourd Frost)",
	"Crimson Painted Beauty / Azure-Fanged Yaksha — Demon of the Painted Skin",
	"Night Watchman Zhao & Apothecary Zhou — Citizens of Taiyuan Market",
	"",
	"[ The Chronicler's Epigram ]",
	"How foolish are mortals: clearly a demon, yet taken for beauty;",
	"clearly faithful counsel, yet dismissed as folly.",
	"",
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
