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
func corruption():
 var c=0
 for k in COST:
  if k in f: c+=COST[k]
 return mini(c,100)
func obsession():
 return 20+5*int("cat" in f)+55*int("saved" in f)-40*int("broken" in f)+10*int("night" in f or "promise" in f)+35*int("promise" in f)
func allies():
 var a=[]
 if "cat" in f and "xia" in f: a.append("夏小满")
 if "ji" in f: a.append("纪绯")
 if "school" in f and "evidence" in f: a.append("许清欢")
 if "p4" in f:
  if "cat" in f and "saved" in f and "broken" in f and obsession()<60: a.append("苏棠")
  if "discreet" in f and "passed" in f: a.append("沈曼")
 if "paid" in f and "home" in f and "protect" in f and "call" in f: a.append("林微")
 return a
func finish(n):
 if result: return
 result=n
 # retry 落点：Day 2 死法显式化——02/03 回大厅(coffee)，04 回街口/tail 前，05 回清吧(bar)，20 回大厅，21 回包扎前(cook)。
 # Day 3 死法显式化——06 回工位(draft)，07 回废纸堆(paper)，08 回反锁门(bang)，
 #   09 回厨房(kitchen)，22 回货车前(truck)，23 回玄关(door)。与设计文档 7.3「07、08 回各自机关前，22 回货车前」一致。
 # 未列出的死法回触发节点本身（默认 id）。
 retry={1:"light",2:"car",3:"coffee",4:"tail",5:"bar",20:"coffee",21:"cook",22:"truck",6:"draft",7:"paper",8:"bang",9:"kitchen",23:"door",15:"cloth",27:("chair" if allies().size()<2 else id),28:"chair",29:"chair",30:"chair"}.get(n,id)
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
 if to=="end":
  var a=allies()
  if a.size()==6 and "told" in f: return finish(30)
  if "林微" in a and a.size()>=4 and "p4" in f: return finish(29)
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


