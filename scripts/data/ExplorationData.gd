class_name ExplorationData
extends RefCounted

# 全 7 天自由调查环境线索（19 处）：为关键生死抉择提供自然的环境伏笔，取代生硬教程与盲猜
const STAGE_CLUES: Dictionary = {
	"day1_bedroom": [
		{
			"id": "clue_d1_soup",
			"day": 1,
			"x": 520.0,
			"prompt": "查看地上的碎瓷片与醒酒汤",
			"title": "反复热过的醒酒汤",
			"heroine": "林微",
			"detail": "碎裂的瓷碗内壁挂着三圈干涸的汤渍——这碗醒酒汤从傍晚到深夜，被反复热了至少三次。她一直在等你，直到你醉醺醺地把它打翻。"
		},
		{
			"id": "clue_d1_pills",
			"day": 1,
			"x": 760.0,
			"prompt": "翻看茶几下的空药板",
			"title": "安眠药与未寄出的协议",
			"heroine": "林微",
			"detail": "茶几底压着一板抠空的助眠药，下面垫着折皱的离婚协议草案。签字栏空白，但“林微”两个字被反复描深，几乎划破纸背。"
		}
	],
	"day2_elevator": [
		{
			"id": "clue_d2_mirror_fog",
			"day": 2,
			"x": 860.0,
			"prompt": "细看电梯镜面残留的雾气",
			"title": "电梯镜面的指印",
			"heroine": "未知",
			"detail": "清晨冷空气在镜面凝出薄雾，隐约能辨出几道细长的指痕——有人在昨晚 04:14 曾站在镜前写过什么，又匆忙抹去。"
		}
	],
	"day2_hotel_alley": [
		{
			"id": "clue_d2_sketch",
			"day": 2,
			"x": 380.0,
			"prompt": "捡起墙角揉皱的速写纸",
			"title": "被揉皱的雨夜速写",
			"heroine": "苏棠",
			"detail": "铅笔线条极细，画着你在街角蹲下喂猫的背影。纸角标着昨天的日期——苏棠早就开始在暗处画你，她最在乎你是否真的心存善意。"
		}
	],
	"day2_night_choice": [
		{
			"id": "clue_d2_ankle",
			"day": 2,
			"x": 420.0,
			"prompt": "察看茶几旁的沾血纱布",
			"title": "藏起来的脚踝伤痕",
			"heroine": "林微",
			"detail": "医药箱没合严，里面露出一截沾血的纱布。她下午收拾碎瓷片时划伤了脚踝，却一声没吭，只是等你回家。"
		}
	],
	"day3_office": [
		{
			"id": "clue_d3_tablet",
			"day": 3,
			"x": 360.0,
			"prompt": "查看苏棠工位旁的手绘笔迹",
			"title": "凌晨 03:17 的修改记录",
			"heroine": "苏棠",
			"detail": "数位板旁的草稿本上，同一张你的侧脸被涂黑了七遍，最后一页用红笔圈出了一行小字：“如果他今天也不看我一眼……”"
		}
	],
	"day3_storage": [
		{
			"id": "clue_d3_wire",
			"day": 3,
			"x": 585.0,
			"prompt": "蹲下细看废纸堆边缘",
			"title": "藏在废纸下的紧绷鱼线",
			"heroine": "沈曼",
			"detail": "手电微光下，废纸堆缝隙里绷着一根透明鱼线，另一端死死拴在摇摇欲坠的铁皮重货架支脚上——直接踩上去必被砸中，必须用长柄物件从安全距离拨开！"
		}
	],
	"day3_home_standoff": [
		{
			"id": "clue_d3_receipt",
			"day": 3,
			"x": 310.0,
			"prompt": "查看玄关柜上的药房小票",
			"title": "深夜买药的小票",
			"heroine": "林微",
			"detail": "时间印着昨晚 23:10，买的是退烧药和外伤消毒喷雾。哪怕你满身疑点，她依然第一时间担心你是不是又在外面受了伤。"
		}
	],
	"day4_office": [
		{
			"id": "clue_d4_coffee_cup",
			"day": 4,
			"x": 310.0,
			"prompt": "闻一下茶水台残留的咖啡杯",
			"title": "杯底的微苦粉末",
			"heroine": "苏棠",
			"detail": "空杯底残留着一点未完全融化的白色细粉，凑近能闻到极淡的苦杏仁与镇静剂气味——这杯特意递来的咖啡绝不能入口。"
		}
	],
	"day4_villa": [
		{
			"id": "clue_d4_villa_photo",
			"day": 4,
			"x": 360.0,
			"prompt": "端详酒柜角落的旧相框",
			"title": "半山豪宅的旧合影",
			"heroine": "沈曼",
			"detail": "照片里沈曼端着红酒站在泳池边，身旁的“陆沉”笑得张扬又冷漠。她最厌恶被人当众拆台，也最看重对方是否稳得住场面。"
		}
	],
	"day4_rainy_school": [
		{
			"id": "clue_d4_chalk",
			"day": 4,
			"x": 310.0,
			"prompt": "照亮黑板角落的粉笔刻痕",
			"title": "旧黑板的残缺提示",
			"heroine": "许清欢",
			"detail": "被雨气晕开的粉笔字写着：“前两排柜子全是废纸……真正压在最深处的，在最右侧三号柜。”"
		}
	],
	"day5_manor": [
		{
			"id": "clue_d5_oil",
			"day": 5,
			"x": 320.0,
			"prompt": "察看餐桌底下的深色油渍",
			"title": "幕布后的汽油与铁锈味",
			"heroine": "纪绯",
			"detail": "红玫瑰餐桌下的地砖渗着一滩新鲜机油，空气里夹着淡淡的二冲程汽油味——丝绒幕布后面藏着能瞬间发动的重型工具。"
		},
		{
			"id": "clue_d5_contract",
			"day": 5,
			"x": 540.0,
			"prompt": "翻看化妆台上的转账复印件",
			"title": "两周前的原始转账凭证",
			"heroine": "纪绯",
			"detail": "收款人栏写着纪绯的本名，金额与原主拖欠的片酬分毫不差。她要的从来不是敷衍的甜言蜜语，而是被认真对待的契约与尊重。"
		}
	],
	"day5_midnight_mirrors": [
		{
			"id": "clue_d5_mirror_crack",
			"day": 5,
			"x": 330.0,
			"prompt": "贴近客厅镜面边缘观察",
			"title": "多出一盏灯的倒影",
			"heroine": "未知",
			"detail": "客厅明明关了吊灯，但镜面深处的天花板上却亮着一盏惨白的灯——每一块未遮严的反光面，都在把“那个世界”引到这间屋子里。"
		}
	],
	"day6_eden_vip": [
		{
			"id": "clue_d6_chart",
			"day": 6,
			"x": 360.0,
			"prompt": "偷看茶几下的纯白病历卡",
			"title": "04/14 容器维持档案",
			"heroine": "白瑾",
			"detail": "印着伊甸美学公馆钢印的卡片上写着：“替身容器周期：7 日。第 6 日起表皮微裂、鼻血频发。04/14 零点回收。”"
		}
	],
	"day6_studio": [
		{
			"id": "clue_d6_tape_label",
			"day": 6,
			"x": 340.0,
			"prompt": "查看调音台旁的磁带手写签",
			"title": "04/14 现场母带备注",
			"heroine": "苏棠",
			"detail": "泛黄贴纸上用极仓促的字迹写着：“四轨频率对齐后，就能听见车祸当晚真正说话的人是谁。”"
		}
	],
	"day7_hotel": [
		{
			"id": "clue_d7_iou",
			"day": 7,
			"x": 330.0,
			"prompt": "查看门后夹着的医院催缴单",
			"title": "七十二万的血汗债",
			"heroine": "周晚晴",
			"detail": "厚厚一叠缴费通知单用生锈回形针别在欠条背面，每一张都盖着红章。原主欠下的不只是钱，是一条差点被拖垮的命。"
		}
	],
	"day7_rental": [
		{
			"id": "clue_d7_chair_mark",
			"day": 7,
			"x": 360.0,
			"prompt": "抚摸老旧红椅背上的刻痕",
			"title": "红椅背上的旧刻痕",
			"heroine": "林微",
			"detail": "剥落的红漆上刻着一行极浅的小字：“如果能重来一次，哪怕住最破的屋子，我也想听你好好说一次对不起。”"
		}
	]
}

# 全 7 天实时手机查岗 / 可回复来信（进入关键场景后弹出，点击横幅进微信可直接二选一回复！）
const STAGE_PHONE_PINGS: Dictionary = {
	"day1_bedroom": {
		"id": "ping_d1_linwei",
		"day": 1,
		"delay": 2.4,
		"sender": "林微",
		"contact": "林微（妻子）",
		"preview": "汤凉了……你今晚怎么没有像以前那样骂我？",
		"choices": [
			{
				"label": "诚实道歉：以后不会再那样对你了",
				"player_text": "对不起，以前是我太混蛋。醒酒汤辛苦你热了那么久，以后不会再那样对你了。",
				"npc_reply": "……你今天说话的语气，真的让我有点害怕。但我愿意信你这一次。",
				"feedback": "林微深夜的戒备明显松动了",
				"positive": true
			},
			{
				"label": "冷淡敷衍：头疼，别吵我睡觉",
				"player_text": "喝多了头疼，别发消息吵我，明早再说。",
				"npc_reply": "好……原来还是和以前一样。那你睡吧，我会一直看着你。",
				"feedback": "冷淡回复让林微的执念瞬间加深",
				"positive": false
			}
		]
	},
	"day2_street": {
		"id": "ping_d2_sutang",
		"day": 2,
		"delay": 1.6,
		"sender": "苏棠",
		"contact": "糖霜（苏棠）",
		"preview": "你刚才走出公寓大门的时候，我在街对面看到你了。",
		"choices": [
			{
				"label": "坦然回应：刚出门，公司见，别在路口淋风",
				"player_text": "看到我怎么不打招呼？风大，快去公司吧，我一会儿就到。",
				"npc_reply": "学长今天居然会关心我冷不冷……那我在公司楼下等你哦。",
				"feedback": "坦然态度让苏棠暂时收起了偏执",
				"positive": true
			},
			{
				"label": "质问跟踪：你大清早蹲我家楼下干什么？",
				"player_text": "你大清早蹲在我家公寓对面干什么？别跟着我。",
				"npc_reply": "呵呵，原来学长这么讨厌被我看着呀……那我躲暗一点好了。",
				"feedback": "生硬质问激起了苏棠更强的控制欲",
				"positive": false
			}
		]
	},
	"day2_hotel_alley": {
		"id": "ping_d2_shenman",
		"day": 2,
		"delay": 1.8,
		"sender": "沈曼",
		"contact": "沈曼（曼姐）",
		"preview": "《七日情债》立项我批了。晚上别乱跑，有人在盯着你。",
		"choices": [
			{
				"label": "沉稳领情：谢曼姐，方案明天一早放你桌上",
				"player_text": "谢谢曼姐给机会。今晚处理完私事我就回去，明早把细化案放你桌上。",
				"npc_reply": "算你长进了一点。记住，别把外面的烂摊子带进星渊。",
				"feedback": "沈曼认可了你的沉稳与分寸感",
				"positive": true
			},
			{
				"label": "轻佻试探：曼姐这是在关心我吗？",
				"player_text": "曼姐大晚上发消息提醒我，这是在私下关心我吗？",
				"npc_reply": "少跟我油嘴滑舌。陆沉，你要是还分不清轻重，明天自己交辞呈。",
				"feedback": "轻浮试探触怒了沈曼的底线",
				"positive": false
			}
		]
	},
	"day3_office": {
		"id": "ping_d3_xiaoman",
		"day": 3,
		"delay": 1.8,
		"sender": "夏小满",
		"contact": "小满（夏小满）",
		"preview": "陆哥，走廊尽头杂物室的灯好像又闪了，你一个人小心点。",
		"choices": [
			{
				"label": "叮嘱避险：收到，你别往那边走，先回旅店",
				"player_text": "收到，我带上手电小心看。你别往杂物室那边去，早点回旅店休息。",
				"npc_reply": "嗯！陆哥真好，我就知道你和以前那些人不一样……我会乖乖等你消息的！",
				"feedback": "夏小满彻底放下了对你的戒心",
				"positive": true
			},
			{
				"label": "不耐烦：别大惊小怪，老电路闪一下而已",
				"player_text": "老大楼电路接触不良而已，别大惊小怪的。",
				"npc_reply": "……好吧，陆哥觉得没事就行。可我刚才明明看到货架后面有根反光的细线……",
				"feedback": "敷衍态度让你差点错过她的好心提醒",
				"positive": false
			}
		]
	},
	"day4_office": {
		"id": "ping_d4_qinghuan",
		"day": 4,
		"delay": 1.6,
		"sender": "许清欢",
		"contact": "清欢（许老师）",
		"preview": "今晚暴雨预报停电，旧教学楼档案室只剩我一个人了……",
		"choices": [
			{
				"label": "郑重承诺：锁好门等我，我今晚一定带手电来",
				"player_text": "把门反锁好，千万别一个人乱走。今晚我一定带手电过来帮你拿到 U 盘。",
				"npc_reply": "谢谢你陆沉……听到你这么说，我手终于不抖了。三号柜的钥匙我留好了。",
				"feedback": "许清欢对你重拾了信任",
				"positive": true
			},
			{
				"label": "推脱观望：雨太大了，明天再去行不行？",
				"player_text": "今晚暴雨太大，要不改天再去拿吧？",
				"npc_reply": "明天那些人就会把档案烧光……算了，本来我也没指望你会真的来。",
				"feedback": "退缩让许清欢陷入绝望",
				"positive": false
			}
		]
	},
	"day5_manor": {
		"id": "ping_d5_jifei",
		"day": 5,
		"delay": 1.8,
		"sender": "纪绯",
		"contact": "Scarlet（纪绯）",
		"preview": "红玫瑰的烛光晚餐快凉了。别让我等太久，陆沉。",
		"choices": [
			{
				"label": "正面应约：我带着欠款凭证来了，当面清算",
				"player_text": "我已经在路上了。当年欠你的片酬和账，今晚我带着凭证当面跟你清算。",
				"npc_reply": "哦？居然肯正面认账了……好，那我先让幕布后面那位安静一会儿。",
				"feedback": "纪绯对你的诚意颇感意外，杀意暂缓",
				"positive": true
			},
			{
				"label": "画饼敷衍：今晚先拍片，钱的事改天再谈",
				"player_text": "今晚先把宣传片拍完，钱的事回头走财务慢慢谈。",
				"npc_reply": "呵呵，“回头再谈”这四个字，你去年说过七遍了。希望你今晚跑得比电锯快。",
				"feedback": "画饼彻底点燃了纪绯的怒火",
				"positive": false
			}
		]
	},
	"day6_eden_vip": {
		"id": "ping_d6_baijin",
		"day": 6,
		"delay": 1.8,
		"sender": "白瑾",
		"contact": "B（白瑾）",
		"preview": "第六天了。你的镜子，今天有没有裂开一条缝？",
		"choices": [
			{
				"label": "冷硬反击：04/14 的容器骗局我已经查清了",
				"player_text": "别装神弄鬼了，白医生。你所谓的七日容器和 04/14 车祸，我已经查得一清二楚。",
				"npc_reply": "真令人惊讶……一只快到期的容器，居然开始反咬造物主了。那我们 VIP 室见。",
				"feedback": "你的强硬让白瑾露出了破绽",
				"positive": true
			},
			{
				"label": "示弱询问：我的身体到底怎么了？能救我吗？",
				"player_text": "我这几天一直流鼻血、发冷……白医生，你真的能帮我撑过第七天吗？",
				"npc_reply": "当然可以，只要你乖乖戴上那条宝石项圈，把身体还给原本的主人。",
				"feedback": "示弱正中白瑾的心理诱导下怀",
				"positive": false
			}
		]
	},
	"day7_hotel": {
		"id": "ping_d7_linwei",
		"day": 7,
		"delay": 1.6,
		"sender": "林微",
		"contact": "林微（妻子）",
		"preview": "无论今晚零点发生什么，我都不会再让你一个人面对了。",
		"choices": [
			{
				"label": "坚定回应：等我还清这笔债，就回家接你",
				"player_text": "等我把这七十二万的债还清，就立刻回去。今晚我们一起把那面镜子砸碎。",
				"npc_reply": "好，我在老屋等你。这一次，换我挡在你前面。",
				"feedback": "林微的誓言化作终局破镜的护盾",
				"positive": true
			},
			{
				"label": "独自承担：今晚太危险，你躲远一点",
				"player_text": "今晚太危险了，你和知夏找地方躲起来，别管我。",
				"npc_reply": "傻瓜，你以为躲得掉吗？门外全是镜子，但这一次我不会再松手了。",
				"feedback": "林微依然决定与你并肩面对零点",
				"positive": true
			}
		]
	}
}

# 线索硬联动：收集到指定环境线索后，在关键生死对峙时解锁专属「[R] 出示线索/点破真相」破局选项！
const CLUE_COUNTERS: Dictionary = {
	"d1_thank_linwei": {
		"requires": ["clue_d1_soup", "clue_d1_pills"],
		"prompt": "出示线索：那碗醒酒汤，你热了三次吧？",
		"heroine": "林微",
		"speaker": "林微",
		"line": "……你连这个都注意到了？以前你只会嫌它烫嘴。那把刀，我本来就没打算真的落下……",
		"feedback": "点破醒酒汤细节，林微眼底冰霜彻底融化"
	},
	"d2_sutang_stalk": {
		"requires": ["clue_d2_sketch"],
		"prompt": "出示速写纸：你在街角画了我喂猫的背影",
		"heroine": "苏棠",
		"speaker": "苏棠",
		"line": "你、你怎么捡到了那张画……我只是想知道，现在的你是不是真的变温柔了。",
		"feedback": "出示速写纸直击苏棠软肋，她主动收起了背包"
	},
	"d2_cook_and_bandage": {
		"requires": ["clue_d2_ankle"],
		"prompt": "点破伤痕：下午收拾碎瓷片划伤脚踝了吧",
		"heroine": "林微",
		"speaker": "林微",
		"line": "……我把纱布藏在医药箱最下面了，你居然翻到了。好吧，今晚听你的。",
		"feedback": "精准点破脚踝暗伤，林微卸下全部防备"
	},
	"d3_disarm_shelf": {
		"requires": ["clue_d3_wire"],
		"prompt": "点破鱼线机关：直接挑断货架支脚细线",
		"heroine": "沈曼",
		"speaker": "沈曼",
		"line": "眼神够毒啊，连废纸堆里藏着的鱼线都看穿了。看来你真不是草包。",
		"feedback": "借环境线索识破机关，沈曼对你刮目相看"
	},
	"d3_foyer_resolve": {
		"requires": ["clue_d3_receipt"],
		"prompt": "出示药房小票：昨晚你去买了退烧药和消毒喷雾",
		"heroine": "林微",
		"speaker": "林微",
		"line": "……别念了。我就是嘴硬心软，行了吧？快进屋，别在玄关站着。",
		"feedback": "药房小票瞬间化解了玄关剑拔弩张的对峙"
	},
	"d4_pink_coffee": {
		"requires": ["clue_d4_coffee_cup"],
		"prompt": "点破杯底细粉：这杯咖啡里有镇静剂",
		"heroine": "苏棠",
		"speaker": "苏棠",
		"line": "被你闻出来了……我只是怕你今晚去了豪宅就不回来了。我倒掉就是了。",
		"feedback": "当场点破药粉，成功避开下药危机并稳住苏棠"
	},
	"d4_villa_exit": {
		"requires": ["clue_d4_villa_photo"],
		"prompt": "点破旧合影：当年我愧对你提携，今天不再逃避",
		"heroine": "沈曼",
		"speaker": "沈曼",
		"line": "哼，还记得那张泳池合影。能直视过去的人不多，走吧，明天公司见。",
		"feedback": "借旧合影坦诚直面过去，赢得沈曼彻底认可"
	},
	"d5_jifei_hall": {
		"requires": ["clue_d5_contract", "clue_d5_oil"],
		"prompt": "出示原始转账凭证：幕布后的电锯可以收起来了",
		"heroine": "纪绯",
		"speaker": "纪绯",
		"line": "连汽油味和旧凭证都被你翻出来了……行，算你够胆，这笔账我认你慢慢还。",
		"feedback": "出示凭证并点破幕布伏兵，纪绯收起杀心"
	},
	"d6_silver_mirror": {
		"requires": ["clue_d6_chart"],
		"prompt": "出示容器病历卡：04/14 的骗局到此为止！",
		"heroine": "白瑾",
		"speaker": "白瑾",
		"line": "你竟然偷看了机密档案……！别把那面银镜对着我的脸——！",
		"feedback": "凭容器档案当面拆穿白瑾，彻底击溃她的心理防线"
	},
	"d7_pay_debt": {
		"requires": ["clue_d7_iou"],
		"prompt": "出示医院催缴单：这七十二万救命钱我全数还清",
		"heroine": "周晚晴",
		"speaker": "周晚晴",
		"line": "你连夹在门后的催缴单都看过了……谢谢你，小念终于有救了。",
		"feedback": "催缴单让周晚晴泪目，原主最深的罪孽彻底了结"
	},
	"d7_confess_zhixia": {
		"requires": ["clue_d7_chair_mark"],
		"prompt": "抚摸红椅刻痕：把母亲与林微的心结全部坦白",
		"heroine": "陆知夏",
		"speaker": "陆知夏",
		"line": "原来嫂子在椅背上刻了这些字……哥，谢谢你终于肯把真相告诉我。",
		"feedback": "借红椅刻痕打开心结，顾青岚与知夏执念彻底消散"
	}
}

# 死后轮回记忆残影：只有真正死过对应死法后，重来该场景才会动态刷出的发光残影交互点！
const DEATH_ECHOES: Dictionary = {
	"day1_bedroom": {
		"death_id": 1,
		"id": "echo_d1_knife",
		"x": 960.0,
		"prompt": "触碰地上的寒光残影（轮回记忆）",
		"title": "【残影记忆】凌晨 02:00 的冰冷刀锋",
		"heroine": "林微",
		"detail": "地板缝隙间仿佛还残留着上一轮回的血腥气——你在沉默与呼吸失控中被她一刀划破咽喉。这一次，你绝不能在关门前一言不发，也不能在床边露出一丝破绽。"
	},
	"day2_street": {
		"death_id": 2,
		"id": "echo_d2_skid",
		"x": 420.0,
		"prompt": "凝视斑马线上的焦黑胎痕（轮回记忆）",
		"title": "【残影记忆】失控轿车的刺耳刹车",
		"heroine": "未知",
		"detail": "柏油路上凭空浮现两道刺目的黑色胎痕，耳畔回响着骨骼碎裂的闷响——上一轮你死在了这片斑马线上。听到引擎轰鸣的瞬间，必须立刻按住冲刺（Shift）擦肩躲开！"
	},
	"day2_office": {
		"death_id": 3,
		"id": "echo_d2_cup",
		"x": 1030.0,
		"prompt": "触碰大堂角落的黑咖啡残影（轮回记忆）",
		"title": "【残影记忆】苦涩发麻的喉咙",
		"heroine": "夏小满",
		"detail": "空气里飘过一阵令人作呕的苦杏仁味——上一轮喝下那杯黑咖啡后，你连大堂的门都没走出去就倒在了血泊里。"
	},
	"day3_storage": {
		"death_id": 6,
		"id": "echo_d3_shelf",
		"x": 470.0,
		"prompt": "触碰扭曲的铁架锈痕残影（轮回记忆）",
		"title": "【残影记忆】轰然砸落的铁皮重架",
		"heroine": "沈曼",
		"detail": "头顶仿佛还悬着几百斤的冰冷铁架——上一轮你一脚踩进废纸堆触发了鱼线机关。先拿左侧长柄扫把，从安全距离把架子挑翻！"
	},
	"day4_rainy_school": {
		"death_id": 8,
		"id": "echo_d4_door",
		"x": 490.0,
		"prompt": "查看铁门上的指爪抓痕残影（轮回记忆）",
		"title": "【残影记忆】停电瞬间的窒息黑暗",
		"heroine": "许清欢",
		"detail": "上一轮你在黑暗中惊慌乱撞，彻底迷失在旧教学楼的档案室里。稳住呼吸，直奔最右侧的 3 号柜拿到 U 盘。"
	},
	"day5_manor": {
		"death_id": 11,
		"id": "echo_d5_saw",
		"x": 820.0,
		"prompt": "触碰地砖上的猩红划痕残影（轮回记忆）",
		"title": "【残影记忆】丝绒幕布后的轰鸣电锯",
		"heroine": "纪绯",
		"detail": "耳边仿佛又响起二冲程锯链撕裂空气的尖啸——上一轮你试图逃跑，却被反锁在血色长廊里。这一次，正面交出转账凭证。"
	},
	"day7_hotel": {
		"death_id": 18,
		"id": "echo_d7_debt",
		"x": 540.0,
		"prompt": "拾起飘落的焦黑欠条残影（轮回记忆）",
		"title": "【残影记忆】永无止境的暗黑轮回",
		"heroine": "周晚晴",
		"detail": "上一轮你动了邪念，以为抹除债主就能逃避债务，结果反被拖入永恒的死循环。签字卖房，把这七十二万彻底还清。"
	}
}

# 微信「发现 -> 朋友圈」时间线矛盾推理（点击「戳穿矛盾」直接录入线索板！）
const MOMENTS_CONTRADICTIONS: Array = [
	{
		"id": "contra_0214",
		"day": 2,
		"title": "02:14 深夜行踪矛盾",
		"post_a_author": "林微（妻子）",
		"post_a_time": "昨晚 02:14",
		"post_a_text": "“家里灯早就关了，他喝完酒一直在主卧睡得很沉。”",
		"post_b_author": "糖霜（苏棠）",
		"post_b_time": "昨晚 02:14",
		"post_b_text": "“雨停了，在云景公馆楼下拍到 1402 客厅的落地灯还亮着呢。”",
		"deduction": "凌晨 02:14 客厅的灯明明亮着，说明林微当时并没有睡——她正握着刀站在客厅与主卧之间，而苏棠就站在楼下仰望这扇窗！",
		"heroine": "林微 / 苏棠"
	},
	{
		"id": "contra_0414",
		"day": 3,
		"title": "04:14 诊所值班矛盾",
		"post_a_author": "B（白瑾）",
		"post_a_time": "04/14 04:14",
		"post_a_text": "“例行通宵整理伊甸病历，今晚没有外出。”",
		"post_b_author": "手机相册 · 04/14 车祸反光",
		"post_b_time": "04/14 04:14",
		"post_b_text": "“碎裂后视镜的倒影边缘，清楚拍到一截印着伊甸徽标的纯白大褂袖口。”",
		"deduction": "白瑾在撒谎！04/14 凌晨车祸发生时她就在现场，所谓的“失忆重伤”与“七日容器”从一开始就是她精心安排的局。",
		"heroine": "白瑾"
	},
	{
		"id": "contra_day5",
		"day": 5,
		"title": "21:00 邀约时间撞车",
		"post_a_author": "Scarlet（纪绯）",
		"post_a_time": "今晚 21:00",
		"post_a_text": "“红玫瑰公馆十人长桌已备好，陆沉答应今晚只属于片场。”",
		"post_b_author": "沈曼（曼姐）",
		"post_b_time": "今晚 21:05",
		"post_b_text": "“某些人最好记住，今晚的保密协议和宣传片一样都不能少。”",
		"deduction": "纪绯与沈曼早就暗中互通了你的行程——今晚在红玫瑰公馆的任何轻佻或逃跑，都会立刻传到另一人耳中。",
		"heroine": "纪绯 / 沈曼"
	}
]

static func get_total_clues() -> int:
	var n := 0
	for st in STAGE_CLUES:
		n += (STAGE_CLUES[st] as Array).size()
	return n + MOMENTS_CONTRADICTIONS.size()

static func get_pings_for_contact(contact_name: String, max_day: int) -> Array:
	var res: Array = []
	for st_id in STAGE_PHONE_PINGS:
		var p: Dictionary = STAGE_PHONE_PINGS[st_id]
		if str(p.get("contact", "")) == contact_name and int(p.get("day", 1)) <= max_day:
			res.append(p)
	res.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("day", 1)) < int(b.get("day", 1))
	)
	return res

static func get_unlocked_counter(interact_id: String, discovered_clues: Dictionary) -> Dictionary:
	if not CLUE_COUNTERS.has(interact_id):
		return {}
	var cfg: Dictionary = CLUE_COUNTERS[interact_id]
	var reqs: Array = cfg.get("requires", [])
	for cid in reqs:
		if discovered_clues.has(str(cid)):
			return cfg
	return {}

# ============================================================================
# 随身物理道具链（真正可拾取、显示在背包栏、带到目标点使用的实体解谜闭环）
# ============================================================================
const STAGE_PICKUPS: Dictionary = {
	"day1_bedroom": [
		{
			"id": "item_d1_key",
			"x": 430.0,
			"day": 1,
			"name": "黄铜暗格钥匙",
			"icon": "🔑",
			"prompt": "拾取茶几底的黄铜暗格钥匙",
			"desc": "沾着茶渍的小铜钥匙，能打开客厅电视柜最下层的反锁暗格。"
		}
	],
	"day2_office": [
		{
			"id": "item_d2_idcard",
			"x": 290.0,
			"day": 2,
			"name": "星渊高权限工牌",
			"icon": "🪪",
			"prompt": "拾取前台遗落的高权限工牌",
			"desc": "印着沈曼签发编号的磁卡，可刷开办公层右侧的加密项目档案柜。"
		}
	],
	"day3_office": [
		{
			"id": "item_d3_fuse",
			"x": 920.0,
			"day": 3,
			"name": "备用陶瓷保险丝",
			"icon": "⚡",
			"prompt": "从维修工具箱拾取备用保险丝",
			"desc": "15A 工业保险丝，可带进杂物室修复老化电路，削弱暗影压迫。"
		}
	],
	"day4_rainy_school": [
		{
			"id": "item_d4_cabinet_key",
			"x": 220.0,
			"day": 4,
			"name": "三号柜铜钥匙",
			"icon": "🗝️",
			"prompt": "拾取讲台抽屉里的三号柜铜钥匙",
			"desc": "许清欢偷偷留下的老式钥匙，可无声开启最右侧三号档案柜，免惊动怨灵。"
		}
	],
	"day5_midnight_mirrors": [
		{
			"id": "item_d5_tape",
			"x": 240.0,
			"day": 5,
			"name": "黑色遮光胶带",
			"icon": "📼",
			"prompt": "拾取玄关工具袋里的黑色遮光胶带",
			"desc": "加厚哑光工业胶带，可迅速封死客厅反光镜面，压制镜中剥皮影。"
		}
	],
	"day6_eden_vip": [
		{
			"id": "item_d6_vial",
			"x": 260.0,
			"day": 6,
			"name": "空镇静剂安瓿瓶",
			"icon": "🧪",
			"prompt": "拾取角落推车上的空镇静剂安瓿瓶",
			"desc": "标签写着“04/14 容器维持剂”，可用来净化白瑾释放的神经迷雾或当面质证。"
		}
	],
	"day7_hotel": [
		{
			"id": "item_d7_shard",
			"x": 460.0,
			"day": 7,
			"name": "04/14 银镜碎片",
			"icon": "🪞",
			"prompt": "拾取窗台缝隙里的 04/14 银镜碎片",
			"desc": "残留着真实倒影的古银镜片，在深渊终局可直接击碎镜中陆沉一道护盾。"
		}
	]
}

const STAGE_ITEM_TARGETS: Dictionary = {
	"day1_bedroom": [
		{
			"id": "use_d1_drawer",
			"x": 1030.0,
			"requires_item": "item_d1_key",
			"locked_prompt": "查看反锁的客厅电视柜暗格（需要钥匙）",
			"unlocked_prompt": "用黄铜暗格钥匙打开反锁暗格",
			"locked_hint": "电视柜最下层锁得很死，缝隙里似乎卡着账本——也许茶几附近能找到钥匙。",
			"reward_title": "暗格里的秘密账本",
			"reward_detail": "暗格里藏着原主陆沉的私人流水：过去半年他把家里的积蓄全转进了一个代号“EDEN-0414”的匿名账户，难怪林微彻底崩溃。",
			"reward_heroine": "林微",
			"reward_clue_id": "clue_d1_ledger",
			"day": 1
		}
	],
	"day2_office": [
		{
			"id": "use_d2_archive",
			"x": 920.0,
			"requires_item": "item_d2_idcard",
			"locked_prompt": "查看星渊加密项目档案柜（需高权限工牌）",
			"unlocked_prompt": "刷高权限工牌打开加密项目档案柜",
			"locked_hint": "电子锁亮着红灯，需要管理层工牌才能刷开——前台附近或许有人落下过。",
			"reward_title": "《0414》立项加密档案",
			"reward_detail": "档案袋里夹着苏棠半年前提交的原画签名，以及一张被撕去一半的伊甸美学公馆合作邀约。公司里有人一直在替白瑾物色“完美容器”。",
			"reward_heroine": "沈曼 / 苏棠",
			"reward_clue_id": "clue_d2_archive",
			"day": 2
		}
	],
	"day3_storage": [
		{
			"id": "use_d3_fusebox",
			"x": 270.0,
			"requires_item": "item_d3_fuse",
			"locked_prompt": "检查烧焦的杂物室老电箱（缺保险丝）",
			"unlocked_prompt": "装入备用保险丝修复杂物室应急照明",
			"locked_hint": "保险丝管已经烧黑发脆，必须从办公层找一根备用保险丝来换上。",
			"reward_title": "应急照明恢复",
			"reward_detail": "咔哒一声，昏黄应急灯重新亮起，杂物室里的畏光黑影发出尖锐嘶鸣并大幅退缩，房间内的暗影压迫显著减弱！",
			"reward_heroine": "未知",
			"reward_clue_id": "clue_d3_fuse_fixed",
			"day": 3
		}
	],
	"day4_rainy_school": [
		{
			"id": "use_d4_lockbox",
			"x": 1120.0,
			"requires_item": "item_d4_cabinet_key",
			"locked_prompt": "检查反锁的旧教务铁盒（需铜钥匙）",
			"unlocked_prompt": "用铜钥匙无声打开旧教务铁盒",
			"locked_hint": "铁盒挂着老式铜锁，强撬会发出巨响引来怨灵——讲台抽屉里或许留着钥匙。",
			"reward_title": "04/14 霸凌真相证词",
			"reward_detail": "铁盒里完整保存着当年目击者的签名证词与监控编号，证明原主陆沉当年不仅袖手旁观，还收了钱删掉了原始记录。",
			"reward_heroine": "许清欢",
			"reward_clue_id": "clue_d4_testimony",
			"day": 4
		}
	],
	"day5_midnight_mirrors": [
		{
			"id": "use_d5_ward_mirror",
			"x": 580.0,
			"requires_item": "item_d5_tape",
			"locked_prompt": "察看渗出黑雾的客厅穿衣镜（需遮光胶带）",
			"unlocked_prompt": "用黑色遮光胶带彻底封死镜面裂隙",
			"locked_hint": "镜面泛起水波纹，徒手根本挡不住镜中剥皮影——玄关工具袋里应该有遮光胶带。",
			"reward_title": "镜面裂隙封印",
			"reward_detail": "哑光黑胶带交叉封死镜面的瞬间，镜中剥皮影发出刺耳尖啸，行动速度大幅减缓，为你争取了宝贵的封镜喘息时间！",
			"reward_heroine": "未知",
			"reward_clue_id": "clue_d5_ward",
			"day": 5
		}
	],
	"day6_eden_vip": [
		{
			"id": "use_d6_purifier",
			"x": 620.0,
			"requires_item": "item_d6_vial",
			"locked_prompt": "查看香薰雾化器（需核对镇静剂配方）",
			"unlocked_prompt": "对照空安瓿瓶切断 VIP 室致幻雾化器",
			"locked_hint": "雾化器正悄悄喷出淡紫色致幻甜香，需要对照药瓶编号才能安全关闭。",
			"reward_title": "致幻迷雾已切断",
			"reward_detail": "对照安瓿瓶编号拨下红色安全阀，VIP 室内的神经迷雾迅速消散，白瑾的幻觉干扰被大幅削弱！",
			"reward_heroine": "白瑾",
			"reward_clue_id": "clue_d6_mist_cut",
			"day": 6
		}
	],
	"day7_abyss_boss": [
		{
			"id": "use_d7_altar",
			"x": 560.0,
			"requires_item": "item_d7_shard",
			"locked_prompt": "触碰深渊镜阵基座（缺 04/14 银镜碎片）",
			"unlocked_prompt": "嵌入 04/14 银镜碎片击裂深渊护盾",
			"locked_hint": "基座缺了一块古银镜片，嵌入真镜碎片就能直接削弱镜中陆沉的本体护盾。",
			"reward_title": "深渊护盾碎裂",
			"reward_detail": "真镜碎片归位刹那，炽白裂纹贯穿整个深渊镜阵！镜中陆沉的护盾当场崩裂一格，巡影也陷入剧烈震荡！",
			"reward_heroine": "未知",
			"reward_clue_id": "clue_d7_shield_broken",
			"day": 7
		}
	]
}
