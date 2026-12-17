extends RefCounted
const Story=preload("res://core/story.gd")
const DAYS={"start":1,"breakfast":2,"draft":3,"pink":4,"saw":5,"team":6,"debt":7}
const COST={"bar":10,"extort":20,"promise":25,"skip":10,"escape":15,"demo":10,"avoid":20}
const LABELS={16:"地下室的永恒",17:"精致的猎犬",18:"门框上的头颅",27:"镜渊吞噬",28:"血色假面之家",29:"体面的退场",30:"破镜重生"}
const EPILOGUE={16:"她摘下眼镜，舀起一勺热饭。阳光每天八点准时亮起。我找了很久，这间卧室没有门。",17:"白瑾牵起丝巾。监控屏里，家门缓缓打开。我再也说不出孩子们的名字。",18:"钥匙拧不动了。抬起头，才发现门框上多了两张脸。小念还在等我带她去看病。",27:"镜面下伸出无数只手。最后一声心跳落下时，我又听见瓷盘摔碎的声音。",28:"镜子碎了。每天晚饭，一家人都会笑。只要有一个人先放下筷子，所有的笑容就一起消失。",29:"清晨，我坐在公园长椅上，看知夏给猫喂食。她没有认出我。最后一条短信发出去了。\n往前走，去更远的地方，看更多的风景，做更好的自己。",30:"早班车上，有人在谈论今早发售的《七日情债》。知夏穿着校服追上我，塞给我一份早餐。\n“爸，明天也送我吧。”\n镜子里第一次有了明天。"}
var book=Story.new()
var path="user://memory.dat"
var meta={"cards":[],"ends":[],"seen":[],"day":1,"assist":false,"quiet":false,"still":false}
var id="start"
var f={}
var days={}
var marks={}
var result=0
var retry=""
var day=1
var node:
 get: return book.nodes[id]
func fresh():
 f={}
 days={}
 marks={}
 result=0
 go("start")
func go(to):
 id=to
 if id in DAYS:
  day=DAYS[id]
  days[day]=[id,f.duplicate(),day]
  meta.day=max(meta.day,day)
 marks[id]=[id,f.duplicate(),day]
func restore(snap):
 result=0
 id=snap[0]
 f=snap[1].duplicate()
 day=snap[2]
 for k in days.keys():
  if k>day: days.erase(k)
 for k in marks.keys():
  if marks[k][2]>day: marks.erase(k)
 go(id)
# —— Day 2 语义判定 ——
# 集中定义在 state 层，供剧情文本、表现层与测试共用，避免各场景自行判读 flag。
# 救猫：必须亲自抱开猫(mop 的 cat 边)才算 catHelped；仅转账安顿(coffee)不算。
func cat_helped(): return "cat" in f
# 是否激怒夏小满：coffee 的"怒斥她离开"设置 hostile，夜里在路口结算死法 20。
func xiaoman_hostile(): return "hostile" in f
# 夜间分岔走的是哪条线：A=准时回家(cook/home)，B=清吧赴约(bar)，空=尚未分岔。
func night_line():
 if "home" in f: return "A"
 if "bar" in f: return "B"
 return ""
# 是否亲自护住陆知夏：guard 的"护住她"设置 protect；叫店员则不设。
func zhixia_protected(): return "protect" in f
# 手机是否已解锁过（用于"已解锁可直接填入"）：由表现层写入 meta。
func phone_unlocked(): return meta.get("phoneUnlocked",false)
# —— Day 3 语义判定 ——
# 货车飞扑救人：truck 的"扑过去"设置 saved，苏棠由杀转囚；袖手旁观/超时走独立眼镜女鬼线。
func su_tang_saved(): return "saved" in f
# 杂物室替沈曼留体面：rack 的"拦住苏棠"设置 discreet，大幅缓和沈曼杀机。
func shen_discreet(): return "discreet" in f
# 杂物室当众拆穿沈曼：rack 的"公开揭穿"设置 shenConfronted，彻底交恶。
func shen_confronted(): return "shenConfronted" in f
# 借机勒索：rack 的"借机勒索"设置 extort，灵魂腐蚀 +20。
func extorted(): return "extort" in f
# Day3 货车后走哪条线：救人进玄关/厨房(rescue)，否则进独立眼镜女鬼线(independent)。
func day3_rescue_line():
 return "rescue" if "saved" in f else "independent"
# —— Day 4 语义判定 ——
# 看穿并拆解地下室改造图：plan 的"当面拒绝"设置 broken（执念 -40，苏棠和解前置）。
func dungeon_broken(): return "broken" in f
# 沈曼豪宅五连考验通过：stay 的"鞠躬告辞"设置 passed（沈曼和解前置）。
func shen_man_passed(): return "passed" in f
# 线 B 折返公司是否安抚过苏棠：night 的"只承诺一起做完游戏"设置 night。
func line_b_night(): return "night" in f
# 暧昧独占承诺：night 的"许诺永远只陪她"设置 promise（执念 +35，独立触发16）。
func promise_made(): return "promise" in f
# 暴雨校园是否取证并交付：usb 的"保持距离交给她"设置 evidence。
func evidence_found(): return "evidence" in f
# 是否放弃取证：school 的"确认放弃取证"设置 skip。
func evidence_skipped(): return "skip" in f
# 是否为夏小满留院陪诊：xia 的"送急诊并留下陪诊"设置 xia（夏小满和解前置）。
func xia_stayed(): return "xia" in f
# 执念是否已达临界（设计文档 5.1：午休离开办公层及线B脱身后检查，>=75 结算16）。
func obsession_critical(): return obsession()>=75
# —— Day 5 语义判定 ——
# 纪绯长廊：交还凭证并签署赔偿承诺(ji 的赔偿边)，写入设计文档 5.1 的 jiAmends。
func ji_amends(): return "ji" in f
# 逃避纪绯：saw 的"躲到沈曼身后"与 ji 的"逃开"均记 escape，灵魂腐蚀 +15。
func ji_escaped(): return "escape" in f
# 会议室先回过隐身小号：saw 的"先回一句：我马上过去"，只影响纪绯台词，不算和解。
func ji_replied(): return "jiReply" in f
# 成片是否保存：shoot 的"喊卡，保存成片"写 p3，进度 3/4。
func film_saved(): return "p3" in f
# 第十席回放核对是否完成：film 的"核对伤痕"进入长廊支线。
func tenth_seat_checked(): return id=="ji" or "ji" in f or "escape" in f or "class" in f or "wings" in f
# 校园护女：class 的"陪知夏提交霸凌记录"写 school（schoolHelp），未取证时同样可帮。
func school_help(): return "school" in f
# 厨房来电：wings 的"我手上有油，你帮我接一下"写 linCall。
# 注意：不能复用 Day2 尾随进入 call 节点时的 call 标记，否则林微会被无条件判定和解。
func lin_call(): return "linCall" in f
# 午夜五镜是否全部遮严：seal 完成后写 sealed，随后进入画室异化镜。
func mirrors_sealed(): return "sealed" in f
# Day3 厨房坦诚：kitchen 的"有把握才救。为了家人，我愿舍弃一切"写 frank，林微和解前置。
func day3_frank(): return "frank" in f
# —— Day 6 语义判定 ——
# 避嫌：team 的"带上整个组"写 group，沈曼和解前置；仅带苏棠(suOnly)不算。
func all_group(): return "group" in f
func su_only(): return "suOnly" in f
# 以手镜反击白瑾：collar 的"抓起手镜"写 whiteCracked，撕破完美皮囊的共生裂痕。
func white_cracked(): return "whiteCracked" in f
# 母带是否确认：mix 的"保存母带"写 p4，进度 4/4；demo 为仅带走小样。
func master_done(): return "p4" in f
func demo_taken(): return "demo" in f
# 传单风暴中护住周小念照片：flyer 的"护住照片"写 photo。
func photo_protected(): return "photo" in f
# —— Day 7 语义判定 ——
# 卖房还清 72 万：debt 的"签字卖房"写 paid，"当面撕下伪装再卖房"写 exposed（两者都还清）。
func debt_paid(): return "paid" in f or "exposed" in f
# 当众揭穿白瑾"白医生"伪装（仍还清债务，影响终局周晚晴台词）。
func bai_exposed(): return "exposed" in f
# 深夜来电是否向知夏坦承：gu 的"告诉她…"写 told。
func gu_told(): return "told" in f
# 深夜来电是否挂断回避：gu 的"挂断，回避"写 avoid，灵魂腐蚀 +20。
func call_avoided(): return "avoid" in f
# 顾青岚心结是否解开：Day2 护住知夏 + Day7 坦承来电（设计文档 5.1）。
func gu_resolved(): return zhixia_protected() and gu_told()
# 灵魂对抗是否抹杀原主残魂：soul 的"打碎残影"写 crushed。
func soul_crushed(): return "crushed" in f
# 是否亲手击碎真相之镜：rush 的"击碎真相之镜"写 shattered。
func mirror_shattered(): return "shattered" in f
# 破镜存活（设计文档 5.2）：已还债 + n>=2 + 抹杀残魂 + 击碎真相之镜。
func mirror_survived(): return debt_paid() and allies().size()>=2 and soul_crushed() and mirror_shattered()
# 灵魂腐蚀跨过的 25 倍数层级，供表现层在下一安全区闪现【00】光标。
func corruption_tier(): return int(corruption() / 25)
func corruption():
 var c=0
 for k in COST:
  if k in f: c+=COST[k]
 return mini(c,100)
func obsession():
 return clampi(20+5*int("cat" in f)+55*int("saved" in f)-40*int("broken" in f)+10*int("night" in f or "promise" in f)+35*int("promise" in f),0,100)
func allies():
 var a=[]
 if "cat" in f and "xia" in f: a.append("夏小满")
 if ji_amends(): a.append("纪绯")
 if school_help() and "evidence" in f: a.append("许清欢")
 if master_done():
  if "cat" in f and "saved" in f and "broken" in f and obsession()<60: a.append("苏棠")
  # 沈曼和解必须带全组同行（设计文档 5.1），单独去或只带苏棠都不算避嫌。
  if shen_discreet() and shen_man_passed() and all_group(): a.append("沈曼")
 # 林微和解严格取设计文档 5.1：Day2 包扎(home) + 护女(protect) + Day3 厨房坦诚(frank)
 # + Day5 厨房来电(linCall) + Day7 还清债务(paid)。此前误用 Day2 尾随的 call 标记。
 if debt_paid() and "home" in f and "protect" in f and day3_frank() and lin_call(): a.append("林微")
 return a
func finish(n):
 if result: return
 result=n
 # retry 落点：Day 2 死法显式化——02/03 回大厅(coffee)，04 回街口/tail 前，05 回清吧(bar)，20 回大厅，21 回包扎前(cook)。
 # Day 3 死法显式化——06 回工位(draft)，07 回废纸堆(paper)，08 回反锁门(bang)，
 #   09 回厨房(kitchen)，22 回货车前(truck)，23 回玄关(door)。与设计文档 7.3「07、08 回各自机关前，22 回货车前」一致。
 # Day 4 死法显式化——10 回食堂(fruit)，11 回泳池(pool)，12 回浴池(wine)，13 回安全门(night)，
 #   24 回醒酒茶(tea)，25 回玄关(foyer)；16 按原因回便签(pink)/图纸(plan)/承诺(night)前，默认回触发节点。
 # Day 5 死法显式化——14 回餐桌(shoot)，15 回取布前(cloth)，与文档 7.3「14 回蒙眼前，15 回取布前」一致。
 # Day 6 死法显式化——17 回项圈前(collar)，26 回撤资通知前(team)。
 # Day 7 死法显式化——18 回旅馆决策前(debt)；人数不足的 27 回第十席前(chair)，
 #   终局操作失败的 27 回本段(soul/rush)；普通结局 28/29/30 回终局前(chair)。
 # 未列出的死法回触发节点本身（默认 id）。
 retry={1:"light",2:"car",3:"coffee",4:"tail",5:"bar",20:"coffee",21:"cook",22:"truck",6:"draft",7:"paper",8:"bang",9:"kitchen",23:"door",10:"fruit",11:"pool",12:"wine",13:"night",24:"tea",25:"foyer",14:"shoot",15:"cloth",17:"collar",26:"team",18:"debt",27:("chair" if allies().size()<2 else id),28:"chair",29:"chair",30:"chair"}.get(n,id)
 if n<=27 and not n in meta.cards: meta.cards.append(n)
 if n in LABELS and not n in meta.ends: meta.ends.append(n)
func choose(i=0):
 if result: return
 var e=node.edges[i]
 var to=e[1]
 if e[2]!="": f[e[2]]=true
 if not id in meta.seen: meta.seen.append(id)
 if to=="call" and "hostile" in f: return finish(20)
 if to=="soul" and allies().size()<2: return finish(27)
 # 执念检查点（设计文档 5.1）：午休确认离开办公层(pink 的 checkObsession 边)与线B脱身后(night→school:night)
 #   达到 75 立即结算 16；喝便签咖啡为独立触发，不走检查点。这里的 flag 在上方已写入 f。
 if ("checkObsession" in f and id=="pink") or ("night" in f and id=="night"):
  if obsession_critical(): return finish(16)
 if to=="end":
  # 设计文档 5.2 精确判定：先判破镜存活（还债 + n>=2 + 抹杀残魂 + 碎镜），再按 n 与心结分流。
  # 人数不足 2 已在 to=="soul" 时结算 27；终局两段操作失败由 game 层 die(27) 处理。
  var a=allies()
  var n=a.size()
  if not mirror_survived(): return finish(27)
  # 真结局：n=6 + 完成母带 + 顾青岚心结解（护女 + 坦承来电）。
  if n==6 and master_done() and gu_resolved(): return finish(30)
  # 赎罪结局：破镜存活 + 林微和解 + n>=4 + 完成母带。
  if "林微" in a and n>=4 and master_done(): return finish(29)
  # 血色假面之家：破镜存活但林微未和解 / n<4 / 母带未完成。
  return finish(28)
 if to.is_valid_int(): return finish(int(to))
 go(to)
func save():
 if path=="": return
 var bytes=var_to_bytes([1,meta,id,f,days,marks,result,retry,day])
 var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if not file: return
 file.store_var([bytes,Marshalls.raw_to_base64(bytes).sha256_text()])
 file.close()
 if read_one(path+".tmp")==null: return
 if read_one(path)!=null: DirAccess.copy_absolute(path,path+".bak")
 DirAccess.rename_absolute(path+".tmp",path)
func read_one(p):
 if not FileAccess.file_exists(p): return null
 var file=FileAccess.open(p,FileAccess.READ)
 if not file or file.get_length()<8: return null
 var wrap=file.get_var()
 if wrap is Array and wrap.size()==2 and wrap[0] is PackedByteArray and Marshalls.raw_to_base64(wrap[0]).sha256_text()==wrap[1]:
  var data=bytes_to_var(wrap[0])
  if data is Array and data.size()==9 and data[0]==1 and data[2] in book.nodes: return data
 return null
func resume():
 var d:Variant=read_one(path)
 if d==null: d=read_one(path+".bak")
 if d==null: return false
 meta=d[1]
 id=d[2]
 f=d[3]
 days=d[4]
 marks=d[5]
 result=d[6]
 retry=d[7]
 day=d[8]
 return true


