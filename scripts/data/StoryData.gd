class_name StoryData
extends RefCounted

# ============================================================================
# 唯一剧情依据：《七日情债：27种完美死法》剧情设定文档
# ============================================================================

const PHONE_PASSWORD := "0414"

const DEATHS := {
	1: {
		"id": 1, "name": "未曾说出口的谢意", "category": "死法", "character": "林微", "day": 1,
		"cause": "关灯时保持沉默",
		"comment": "凌晨两点的尖刀没有再犹豫。她收拾完满地碎瓷，顺便也收拾了你。",
		"deja_vu": "她关灯转身离开前，似乎在等一句哪怕最微弱的回应。"
	},
	2: {
		"id": 2, "name": "清晨的斑马线", "category": "死法", "character": "苏棠", "day": 2,
		"cause": "没能躲开冲来的轿车",
		"comment": "低头翻看暧昧聊天记录的代价，是飞出三米远的弧线。",
		"deja_vu": "走出小区大门时，右侧马路会突然传来引擎轰鸣。"
	},
	3: {
		"id": 3, "name": "苦涩的告别", "category": "死法", "character": "夏小满", "day": 2,
		"cause": "在大堂喝下黑咖啡",
		"comment": "她说现在不喜欢喝奶茶了，觉得咖啡挺好喝——尤其是加了料的。",
		"deja_vu": "这杯漆黑的咖啡散发着刺鼻怪味，绝不能入口。"
	},
	4: {
		"id": 4, "name": "下班后的盲区", "category": "死法", "character": "苏棠", "day": 2,
		"cause": "挑衅尾随的苏棠",
		"comment": "她今天明明开车上班，背包却鼓得像装了一整套厨具。",
		"deja_vu": "不要激怒尾随的苏棠，保持距离并坦承过错。"
	},
	5: {
		"id": 5, "name": "微醺断头台", "category": "死法", "character": "沈曼", "day": 2,
		"cause": "在清吧酒局贪杯醉倒",
		"comment": "你在清吧喝得不省人事，醒来时只剩冰冷的水面。",
		"deja_vu": "在酒吧里绝不能喝醉，甚至不该赴这场酒局。"
	},
	6: {
		"id": 6, "name": "午休永恒", "category": "死法", "character": "苏棠", "day": 3,
		"cause": "在工位趴桌午睡",
		"comment": "办公桌上的剪刀比想象中锋利，刚好对应她早上画的第 4 张草稿。",
		"deja_vu": "绝不要在苏棠的视线范围内趴在工位上午睡。"
	},
	7: {
		"id": 7, "name": "精准测算的“意外”", "category": "死法", "character": "沈曼", "day": 3,
		"cause": "在杂物室踩进废纸堆",
		"comment": "头、脸颊、下体——地上废纸埋着的道具位置经过了多次测试。",
		"deja_vu": "地面废纸下藏着彩带与利器，正拴着倾斜的重货架。"
	},
	8: {
		"id": 8, "name": "镜中替身", "category": "死法", "character": "裂面女鬼", "day": 3,
		"cause": "古镜异变时没能撑到援手",
		"comment": "蒙布滑落，裂面女鬼吞噬亡魂后贴上了镜面，下一张脸就是你的。",
		"deja_vu": "异变发生时必须立刻向门外呼救，撑到夕阳与援手赶来。"
	},
	9: {
		"id": 9, "name": "案板上的肉泥", "category": "死法", "character": "林微", "day": 3,
		"cause": "厨房质问时撒谎",
		"comment": "监控视频还在电视里循环，你拙劣的谎言彻底折断了最后一根稻草。",
		"deja_vu": "不要对电视监控撒谎，直视林微坦白家人高于一切。"
	},
	10: {
		"id": 10, "name": "双刃修罗场", "category": "死法", "character": "沈曼", "day": 4,
		"cause": "带苏棠同赴沈曼的私人酒局",
		"comment": "同时把女上司和病娇女下属带进同一个包厢，连死神都佩服你的勇气。",
		"deja_vu": "切勿把苏棠带去沈曼的私人酒局。"
	},
	11: {
		"id": 11, "name": "冰冷的泳池", "category": "死法", "character": "沈曼", "day": 4,
		"cause": "在豪宅靠近泳池边缘",
		"comment": "优雅的失足落水，毫无破绽的意外——这是她亲笔写进提案的死法。",
		"deja_vu": "在沈曼豪宅绝对不要靠近露天泳池边缘。"
	},
	12: {
		"id": 12, "name": "带电的温柔乡", "category": "死法", "character": "沈曼", "day": 4,
		"cause": "衬衫被泼湿后走进浴池",
		"comment": "红酒泼湿衬衫只是诱饵，浴室反锁的声音与电流火花同时响起。",
		"deja_vu": "衬衫被红酒泼湿时，千万不要进入主卧浴池洗澡。"
	},
	13: {
		"id": 13, "name": "加班至终章", "category": "死法", "character": "苏棠", "day": 4,
		"cause": "深夜在公司强闯安全门",
		"comment": "你以为安全通道能带你回家，却忘了门锁早已被她从里面反锁。",
		"deja_vu": "深夜回公司遇到苏棠不要硬闯，用游戏约定安抚她。"
	},
	14: {
		"id": 14, "name": "最后的晚餐（十等分）", "category": "死法", "character": "纪绯", "day": 5,
		"cause": "蒙眼时心神崩溃",
		"comment": "最冷漠的绯红，献上了最热烈的电锯。十把椅子，每人一份。",
		"deja_vu": "蒙眼身陷绝境时务必稳住心态，静待转机。"
	},
	15: {
		"id": 15, "name": "碎镜剥皮", "category": "死法", "character": "裂面女鬼", "day": 5,
		"cause": "午夜漏遮了一处反光面",
		"comment": "漏遮了一面反光玻璃，凌晨三点，它顺着裂纹爬出了卧室。",
		"deja_vu": "午夜前必须遮严家中全部 5 处反光物。"
	},
	16: {
		"id": 16, "name": "地下室的永恒", "category": "扭曲结局（兼死法）", "character": "苏棠", "day": 4,
		"cause": "喝下便签咖啡，或纵容她的执念",
		"comment": "最后一张纸上写着“谢谢”。醒来后她摘下眼镜笑着喂你吃饭，只是这间卧室没有门。",
		"deja_vu": "别喝咖啡，查清改造图纸，别许下独占承诺。"
	},
	17: {
		"id": 17, "name": "精致的猎犬", "category": "扭曲结局（兼死法）", "character": "白瑾", "day": 6,
		"cause": "跪地戴上宝石丝巾项圈",
		"comment": "你戴上了穿有宝石戒指的丝巾，成了白瑾最听话的藏品，也亲手葬送了家人。",
		"deja_vu": "不要向白瑾低头，直戳她只剩皮囊的死穴。"
	},
	18: {
		"id": 18, "name": "门框上的头颅", "category": "黑暗轮回（兼死法）", "character": "周晚晴", "day": 7,
		"cause": "选择让周晚晴母女消失",
		"comment": "你选择了让债主消失，却亲手重演了陆沉最血腥的惨案，冤魂永驻家门。",
		"deja_vu": "哪怕倾家荡产卖房，也必须还清 72 万人生债务。"
	},
	19: {
		"id": 19, "name": "屏息暴露", "category": "死法", "character": "林微", "day": 1,
		"cause": "凌晨装睡时惊动了她",
		"comment": "你急促的呼吸声惊动了黑暗中的她。既然醒着，就省得再演夫妻情深了。",
		"deja_vu": "凌晨两点装睡时切勿惊动黑暗中的她。"
	},
	20: {
		"id": 20, "name": "暗巷碎玻璃", "category": "死法", "character": "夏小满", "day": 2,
		"cause": "下午怒斥赶走了夏小满",
		"comment": "你在大厅把她骂得体无完肤，深夜小区拐角里，一块沾雨的碎玻璃还清了账。",
		"deja_vu": "绝不能冷酷斥责夏小满，要用长辈式边界真心安顿她。"
	},
	21: {
		"id": 21, "name": "茶几水果刀", "category": "死法", "character": "林微", "day": 2,
		"cause": "包扎时看手机或敷衍",
		"comment": "你低头包扎时手机屏幕亮起暧昧弹窗，她伸手够到了茶几边那把水果刀。",
		"deja_vu": "在林微面前保持坦诚，切勿敷衍或分心。"
	},
	22: {
		"id": 22, "name": "染血眼镜", "category": "死法", "character": "苏棠", "day": 3,
		"cause": "货车冲向苏棠时没有救她",
		"comment": "失控货车吞没了她。次日电梯门打开，碎裂镜片后那双眼睛笑着迎上了你。",
		"deja_vu": "面对冲向苏棠的失控货车绝不能袖手旁观。"
	},
	23: {
		"id": 23, "name": "玄关失控", "category": "死法", "character": "许清欢", "day": 3,
		"cause": "玄关三女对峙时应对失当",
		"comment": "三个女人堵在玄关，两只鼓鼓囊囊的背包同时拉开了拉链。",
		"deja_vu": "三女玄关碰面时迅速坦白救人掉手机并化解对峙。"
	},
	24: {
		"id": 24, "name": "醒酒毒茶", "category": "死法", "character": "沈曼", "day": 4,
		"cause": "在豪宅喝下醒酒茶",
		"comment": "沈曼亲自沏的醒酒茶温热醇香，喝完第二口，你的手指就再也抬不起来了。",
		"deja_vu": "进入沈曼豪宅，避开那杯醒酒热茶。"
	},
	25: {
		"id": 25, "name": "玄关短刀", "category": "死法", "character": "沈曼", "day": 4,
		"cause": "在豪宅玄关狡辩推卸",
		"comment": "你试图把当年的背叛推得一干二净，却听见玄关抽屉缓缓拉开的轻响。",
		"deja_vu": "坦承过去利欲熏心、愧对提携，不要狡辩。"
	},
	26: {
		"id": 26, "name": "公馆失联", "category": "死法", "character": "白瑾", "day": 6,
		"cause": "独自前往伊甸美学公馆",
		"comment": "你独自走进了伊甸美学公馆，再也没有人见过陆沉从那栋白色建筑里出来。",
		"deja_vu": "去伊甸美学公馆见白瑾务必带同事同行，切勿孤身涉险。"
	},
	27: {
		"id": 27, "name": "镜渊吞噬", "category": "终局惨败（兼死法）", "character": "裂面女鬼", "day": 7,
		"cause": "终局无人援手，或倒在最后的搏斗中",
		"comment": "异化公馆的血色餐桌上无人为你拉住锁链，无数破镜而出的黑手将你拖入深渊。",
		"deja_vu": "唯有化解更多人的仇恨、守住真心并击碎真相之镜，才能撑过第七夜。"
	}
}

const ENDINGS := {
	"true_end": {
		"id": "true_end",
		"category": "隐藏真结局（True End）",
		"title": "【破镜重生】",
		"color": Color(0.95, 0.82, 0.45),
		"epilogue": "清晨的阳光洒满临港市。早班公交车上，年轻乘客戴着耳机热议着今早发售的爆款恐怖恋爱游戏《七日情债》——“恋爱养成？你先戴上耳机，这游戏绝对不能公放！”\n\n斑马线另一侧，陆知夏重新穿上了整洁的校服，背着画夹走向校门。七日倒计时与镜面循环彻底碎裂在昨晚的废墟里。你站在清晨的风中，不再是那个名叫“陆沉”的躯壳，而是以全新的自己，留在阳光与家人身边。"
	},
	"good_end": {
		"id": "good_end",
		"category": "赎罪结局（Good End）",
		"title": "【体面的退场】",
		"color": Color(0.75, 0.86, 0.92),
		"epilogue": "真相之镜已碎，七日情债也已还清，但原主留下的裂痕终究差了最后一步。\n\n清晨荒废的小公园长满杂草，几只流浪猫围在石阶旁。你坐在阳光照不到的长椅上，以陌生人的姿态最后看了一眼正蹲下喂猫的陆知夏。手机屏幕亮起，你按下发送键，替她发去最后的告别短信：\n\n“往前走，去更远的地方，看更多的风景，做更好的自己。”"
	},
	"twisted_sutang": {
		"id": "twisted_sutang",
		"category": "扭曲恋爱结局 01",
		"title": "【地下室的永恒】",
		"color": Color(0.82, 0.28, 0.42),
		"epilogue": "最后一张粉色便签上写着“谢谢”。\n\n你在温暖而陌生的被褥里醒来，空气中弥漫着淡淡的松节油和咖啡香。苏棠摘下眼镜，笑得温柔而乖巧，一勺一勺把温热的粥喂到你唇边。\n\n你环顾这间布置得精致温馨的卧室——唯独四面墙上，没有门，也没有窗。"
	},
	"twisted_baijin": {
		"id": "twisted_baijin",
		"category": "扭曲恋爱结局 02",
		"title": "【精致的猎犬】",
		"color": Color(0.72, 0.16, 0.24),
		"epilogue": "你跪在伊甸美学公馆的薄纱下，亲手系上了那条穿过宝石戒指的丝巾。\n\n白瑾俯身轻抚你的下颌，镜面里的裂痕缓缓愈合。你成了伊甸最听话、最完美的藏品，也在这一刻亲手葬送了云景公馆里的妻子与女儿。"
	},
	"twisted_linwei": {
		"id": "twisted_linwei",
		"category": "扭曲恋爱结局 03",
		"title": "【血色假面之家】",
		"color": Color(0.58, 0.45, 0.55),
		"epilogue": "你活过了第七夜，真相之镜碎成齑粉，天也终于亮了。\n\n出租屋的折叠桌上摆着热腾腾的早饭，林微平静地递来温水，没有人再提起昨晚的深渊、锁链与十把椅子。一家人维持着冰冷诡异、心照不宣的假面生活——像一面被强行粘合却布满裂纹的镜子。"
	},
	"dark_loop": {
		"id": "dark_loop",
		"category": "黑暗轮回结局",
		"title": "【门框上的头颅】",
		"color": Color(0.55, 0.05, 0.08),
		"epilogue": "为了逃避 72 万债务，你动了最卑劣的杀心。\n\n可当你推开家门时，冷风从二楼灌下，门框上方滴落温热的液体。周晚晴母女化作极凶冤魂永驻家门，你亲手重演了原主陆沉最血腥的惨案，再无逃出循环之日。"
	},
	"bad_end": {
		"id": "bad_end",
		"category": "终局惨败结局",
		"title": "【镜渊吞噬】",
		"color": Color(0.35, 0.06, 0.08),
		"epilogue": "异化的血色十人餐桌前，深渊锁链一根接一根收紧。没有人能替你稳住锁链，也没人能挡住镜中步步紧逼的原主残影。\n\n银镜背面最后一道刻痕彻底熄灭。无数破镜而出的苍白黑手抓住你的脚踝，将你拖入无尽镜渊——下一次醒来，又将是冰冷的地板与凌晨两点的刀光。"
	}
}

const PHONE_CHATS := {
	"work": [
		{
			"contact": "沈曼（曼姐）",
			"note": "所有非公事的敏感聊天记录均已被手动清空。",
			"messages": [
				{"sender": "沈曼", "time": "昨天 18:40", "text": "一套动作方案拖这么久，明天早上九点必须给我看到进度。"},
				{"sender": "陆沉", "time": "昨天 18:42", "text": "明白，曼姐。"}
			]
		}
	],
	"family": [
		{
			"contact": "林微（妻子）",
			"note": "妻子每次发很长的关心，原主回复永远冷漠敷衍。",
			"messages": [
				{"sender": "林微", "time": "前天 17:30", "text": "今晚回来吃饭吗？我炖了汤，安安一直问你什么时候回来。"},
				{"sender": "陆沉", "time": "前天 19:15", "text": "临时有个会，不回了。"},
				{"sender": "林微", "time": "昨天 21:00", "text": "饭菜还热着，你少喝点酒，早点回来。"},
				{"sender": "陆沉", "time": "昨天 21:03", "text": "加班。"}
			]
		},
		{
			"contact": "糖霜（苏棠）",
			"note": "小三届的未婚学妹、同组女下属，表面对话看似正常。",
			"messages": [
				{"sender": "苏棠", "time": "三天前 22:10", "text": "学长，被调离《新纪元》别太难过，你在我心里永远是最有才华的设计师。"},
				{"sender": "陆沉", "time": "三天前 22:18", "text": "谢谢糖霜，公司里也就只有你懂我。"}
			]
		}
	],
	"secret": [
		{
			"contact": "小满（夏小满）",
			"note": "高中毕业后寄人篱下的年轻女孩，穿鹅黄色裙子。",
			"messages": [
				{"sender": "陆沉", "time": "两周前", "text": "别怕，等我忙完这阵就接你出来，帮你找份体面的工作。"},
				{"sender": "夏小满", "time": "昨天 14:20", "text": "继父把我赶出家门了，你为什么不回我消息？你一直在骗我吗？"},
				{"sender": "夏小满", "time": "今早 07:10", "text": "我打听到你在星渊互动上班了，今天给你带咖啡。"}
			]
		},
		{
			"contact": "Scarlet（纪绯）",
			"note": "隐藏了全部资料的神秘小号，两周前的聊天记录被刻意删光。",
			"messages": [
				{"sender": "系统", "time": "两周前", "text": "[两周前的历史记录已被手动删除]"},
				{"sender": "纪绯", "time": "Day 4 23:55", "text": "你不来找我的话，那我可就去找你了。", "min_day": 5}
			]
		},
		{
			"contact": "清欢（许老师）",
			"note": "长女陆知夏的班主任，对谎言与出轨极度痛恨。",
			"messages": [
				{"sender": "陆沉", "time": "十天前", "text": "家里每天都在吵架，那种窒息的感觉让我快喘不过气，只有跟你聊天才觉得安心。"},
				{"sender": "许清欢", "time": "三天前", "text": "陆沉，你连自己孩子都不管，你嘴里到底有哪一句是真的？"}
			]
		},
		{
			"contact": "B（白瑾）",
			"note": "语气居高临下，透着极强的掌控欲与危险感。",
			"messages": [
				{"sender": "白瑾", "time": "四天前", "text": "别忘了是谁把你捧上来的。不听话的玩具，下场通常不太好看。"}
			]
		}
	]
}

static func get_news_for_day(day: int, saved_sutang: bool, found_usb: bool) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	if day >= 2:
		items.append({
			"day": "Day 2 · 临港早报",
			"title": "伊甸美学公馆再推高端抗衰疗程，引发名流圈追捧"
		})
	if day >= 3:
		if saved_sutang:
			items.append({
				"day": "Day 3 · 临港晚报",
				"title": "无名英雄天桥口飞扑救下女子，监控视频全城热传！"
			})
		else:
			items.append({
				"day": "Day 3 · 临港晚报",
				"title": "天桥口货车事故致一名女子身亡，警方寻找目击者"
			})
	if day >= 5:
		items.append({
			"day": "Day 5 · 热点追踪",
			"title": "红玫瑰废弃艺术公馆五年前悬案再度引发网友热议"
		})
	if day >= 6 and found_usb:
		items.append({
			"day": "Day 6 · 教育速报",
			"title": "多年前校园冤案迎来铁证平反，涉事旧校长已被带走调查"
		})
	if day >= 7:
		items.append({
			"day": "Day 7 · 突发简讯",
			"title": "气象预警：今夜临港市将迎强雷暴天气"
		})
	return items

static func get_contact_00_message(death_count: int, max_day: int) -> String:
	if death_count >= 27:
		return "【27/27 全部收录】镜面彻底碎裂了。你比原主更懂她们每一道伤疤。"
	if death_count >= 15:
		return "【15/27 密文解锁】你在十五次死亡里拼出了白瑾的真名——别信任何镜子里的自己。"
	if death_count >= 5 or max_day >= 7:
		return "第十把椅子不是留给别人的，那是留给没能赎清罪孽的‘陆沉’的。"
	if death_count >= 1 or max_day >= 5:
		return "你终于开始怀疑自己为什么会在这具躯壳里醒来了吗？"
	return "对方正在输入中……"

static func get_contact_00_milestone_logs(death_count: int, max_day: int) -> Array[Dictionary]:
	var logs: Array[Dictionary] = [
		{"sender": "00", "time": "刚刚", "text": get_contact_00_message(death_count, max_day)}
	]
	if death_count >= 5:
		logs.append({"sender": "00", "time": "里程碑 5/27", "text": "【既视感档案 #01】原主陆沉在 4 月 14 日当晚并非单纯失忆，他在镜前签下了一份“七日替身契约”。"})
	if death_count >= 15:
		logs.append({"sender": "00", "time": "里程碑 15/27", "text": "【既视感档案 #02】六位女主并非天生疯狂，她们的执念都被白瑾的古镜放大了十倍。只要还清 72 万并逐一坦诚，诅咒就能逆转。"})
	if death_count >= 27:
		logs.append({"sender": "00", "time": "里程碑 27/27", "text": "【终极密文】全部 27 种死法已被你亲手踏破。苏棠的画册合上了最后一页——现在，你是唯一能打破轮回的人。"})
	return logs

const FLOWCHART_DAYS := [
	{
		"day": 1, "title": "Day 1 · 碎瓷与凌晨两点",
		"deaths": [1, 19],
		"stages": [["day1_bedroom", "1402 客厅→主卧"]]
	},
	{
		"day": 2, "title": "Day 2 · 电梯、斑马线与暗巷",
		"deaths": [2, 3, 4, 5, 20],
		"stages": [
			["day2_elevator", "电梯解锁手机"],
			["day2_street", "斑马线躲车"],
			["day2_office", "公司大堂"],
			["day2_hotel_alley", "酒店后巷"],
			["day2_night_choice", "深夜清吧抉择"]
		]
	},
	{
		"day": 3, "title": "Day 3 · 杂物室、天桥与厨房对峙",
		"deaths": [6, 7, 8, 9, 21, 22],
		"stages": [
			["day3_office", "星渊办公区"],
			["day3_storage", "杂物储藏室"],
			["day3_overpass", "高架天桥"],
			["day3_home_standoff", "1402 厨房对峙"]
		]
	},
	{
		"day": 4, "title": "Day 4 · 地下室图纸、豪宅与暴雨校门",
		"deaths": [10, 11, 12, 13, 16, 23],
		"stages": [
			["day4_office", "苏棠工位电脑"],
			["day4_villa", "沈曼豪宅酒局"],
			["day4_rainy_school", "暴雨旧校门"]
		]
	},
	{
		"day": 5, "title": "Day 5 · 红玫瑰电锯与午夜封镜",
		"deaths": [14, 15, 24],
		"stages": [
			["day5_manor", "红玫瑰十人餐桌"],
			["day5_midnight_mirrors", "1402 午夜封五镜"]
		]
	},
	{
		"day": 6, "title": "Day 6 · 伊甸美学与诅咒母带",
		"deaths": [17, 25],
		"stages": [
			["day6_office", "星渊筹备"],
			["day6_eden_vip", "伊甸贵宾室"],
			["day6_studio", "录音棚母带混音"]
		]
	},
	{
		"day": 7, "title": "Day 7 · 72万人生债与深渊终局",
		"deaths": [18, 26, 27],
		"stages": [
			["day7_hotel", "破旧旅馆"],
			["day7_rental", "周晚晴出租屋"],
			["day7_abyss_boss", "伊甸深渊决战"]
		]
	}
]

static func build_horror_theme() -> Theme:
	var theme := Theme.new()
	var font: Font = null
	for fpath: String in ["res://assets/fonts/zh_cn.ttf", "res://assets/fonts/zh_cn.ttc", "res://assets/fonts/zh_cn.otf"]:
		if ResourceLoader.exists(fpath):
			var r: Resource = load(fpath)
			if r is Font:
				font = r as Font
				break
		if FileAccess.file_exists(fpath):
			var ff := FontFile.new()
			ff.data = FileAccess.get_file_as_bytes(fpath)
			if not ff.data.is_empty():
				ff.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
				font = ff
				break
	if font == null:
		var sfont := SystemFont.new()
		sfont.font_names = PackedStringArray([
			"Microsoft YaHei", "SimHei", "Noto Sans CJK SC", "PingFang SC", "Arial"
		])
		sfont.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		font = sfont

	# 挂载符号/箭头/图标回退字体（彻底解决网页端 ▸ ▾ ◀ ▶ ⚠ ★ ✓ ● ◆ 等图标显示方块问题）
	var sym_font: Font = null
	for spath: String in ["res://assets/fonts/symbols.ttf", "res://assets/fonts/symbols.otf"]:
		if ResourceLoader.exists(spath):
			var sr: Resource = load(spath)
			if sr is Font:
				sym_font = sr as Font
				break
		if FileAccess.file_exists(spath):
			var sff := FontFile.new()
			sff.data = FileAccess.get_file_as_bytes(spath)
			if not sff.data.is_empty():
				sff.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
				sym_font = sff
				break
	if sym_font != null and font is FontFile:
		(font as FontFile).fallbacks = [sym_font]

	theme.default_font = font
	theme.default_font_size = 18

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.11, 0.13, 0.16, 0.92)
	btn_normal.border_color = Color(0.42, 0.14, 0.16, 0.85)
	btn_normal.set_border_width_all(1)
	btn_normal.set_corner_radius_all(3)
	btn_normal.set_content_margin_all(10)

	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = Color(0.22, 0.10, 0.12, 0.96)
	btn_hover.border_color = Color(0.85, 0.24, 0.26, 1.0)
	btn_hover.set_border_width_all(1)
	btn_hover.set_corner_radius_all(3)
	btn_hover.set_content_margin_all(10)

	var btn_pressed := StyleBoxFlat.new()
	btn_pressed.bg_color = Color(0.32, 0.08, 0.10, 1.0)
	btn_pressed.border_color = Color(0.95, 0.45, 0.42, 1.0)
	btn_pressed.set_border_width_all(1)
	btn_pressed.set_corner_radius_all(3)
	btn_pressed.set_content_margin_all(10)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_color("font_color", "Button", Color(0.92, 0.89, 0.84))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.9))

	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.06, 0.07, 0.09, 0.93)
	panel_sb.border_color = Color(0.38, 0.18, 0.18, 0.8)
	panel_sb.set_border_width_all(1)
	panel_sb.set_corner_radius_all(4)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)
	theme.set_stylebox("panel", "Panel", panel_sb)

	return theme
