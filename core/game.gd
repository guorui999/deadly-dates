extends Node2D
const State=preload("res://core/state.gd")
const CARDS=preload("res://core/gallery.gd").CARDS
const Stage=preload("res://art/stage.gd")
const Sound=preload("res://core/sound.gd")
const PAPER=Color("f0e6d1")
const GOLD=Color("d5ae72")
const RED=Color("d55246")
const GREY=Color("9caeb3")
const DARK=Color("080e17")
const VEIL=Color("050911e9")
const SPOTS=[440,856,1302,1750,2225]
const GOALS=["玄关全身镜","玻璃茶几","黑屏电视","主卧梳妆镜","卫生间镜"]
const FAIL={"hold":19,"dodge":2,"tap":8,"calm":14,"seal":15,"soul":27,"rush":27}
const LIMIT={"hold":6.,"thank":6.,"dodge":1.2,"guard":3.,"tap":5.,"truck":2.,"calm":12.,"seal":90.,"rush":30.}
# 文档 7.1：危险声源配方向字幕；关闭闪烁与镜头震动后仍可凭字幕与图标完成操作。
const CUE={
 "drag":"身后 · 碎瓷拖行","thank":"门边 · 她的脚步","hold":"床边 · 床单收紧","peek":"门缝 · 亮屏按键",
 "dodge":"右方 · 引擎轰鸣","truck":"正前方 · 货车鸣笛","guard":"身后 · 刀锋出鞘","tap":"门后 · 拍门回响",
 "calm":"身侧 · 电锯绕桌","seal":"楼上 · 午夜钟声","rush":"脚踝 · 锁链拖地","soul":"镜中 · 残魂低语",
 "lift":"轿厢 · 楼层提示音","voices":"餐桌 · 七道刻痕","mix":"耳机 · 呼吸错位","align":"耳机 · 伤痕回放",
 "pin":"锁屏 · 按键回响","accounts":"电梯 · 提示音",
}
var s=State.new()
var art=Stage.new()
var sound=Sound.new()
var hud=Node2D.new()
var font=SystemFont.new()
var screen="title"
var previous=""
var clock=0.
var elapsed=0.
var remaining=0.
var count=0
var pick=0
var pin=""
var tries=0
var confirm_demo=false  # Day6 放弃母带需二次确认
var peek_replay=false  # 手机输错两次后，回看 Day1 门缝里的 0414 片段
var meter=50.
var held=false
var press=0.
var seen=[]
var tab=0
var phone_scroll=0  # 手机聊天记录滚动行数（长文本如隐身小号需翻页）
var moving=0.
var vel=0.0  # 横向速度：加速度/摩擦让移动跟手，可急停与微调
var e_buffer=0.0  # E 键 120ms 输入缓冲
var hero=520.
var cam=0.
var hit={}
var old_room=""
var saved=false
var message=""
var notice=0.
var card=0
var slow=0.
var freeze=0.
var stage=0
var beat=0
var near_idx=0
var test=false
var autoplay=false
var mouse=Vector2(-9999,-9999)  # 鼠标位置，用于按钮悬停反馈
var cue_text=""  # 当前限时机制的方向声源字幕（常驻，不依赖闪烁）
# —— 操作试玩（无对话的实操关卡）——
var demo_hero=340.
var demo_score=0
var demo_t=0.
var demo_press=0.
var demo_taps=0
var demo_near=-1
var demo_focus=-1
var demo_done=[]
var demo_targets=[]
func _ready():
 test="--check-dd" in OS.get_cmdline_user_args()
 if test:s.path="user://verification.dat"
 font.font_names=PackedStringArray(["Microsoft YaHei","SimHei","Noto Sans CJK SC","Arial"])
 add_child(art)
 add_child(sound)
 var canvas=CanvasLayer.new()
 add_child(canvas)
 canvas.add_child(hud)
 hud.draw.connect(paint)
 var tr=art.make_title_rig()
 tr.z_index=-1
 hud.add_child(tr)
 saved=s.resume()
 if not saved:s.fresh()
 title()
 if test:run_tests.call_deferred()
func title():
 screen="title"
 pick=0
 sound.music(false)
 art.room="异化伊甸"
 art.hero=1470
 art.npc=1080
 art.position.x=0
 cam=0
 art.who="林微"
 art.mode="hold"
 art.walking=false
 art.lens=0
 art.covers=[]
 art.set_targets([])
func flash(t):
 message=t
 notice=2.5
func enter():
 var chained=(screen=="action")  # 刚从限时机制出来：文档 7.1 要求先给一处可自由停留的安全区
 s.save()
 saved=true
 pick=0
 held=false
 press=0
 count=0
 tries=0
 elapsed=0
 freeze=0
 stage=0
 slow=0
 notice=0
 meter=50
 pin=""
 peek_replay=false
 confirm_demo=false
 tab=0
 seen=[]
 cue_text=""
 if s.result:
  screen="end"
  sound.play("death")
  sound.music(s.result>=29)
  return
 var n=s.node
 if old_room!=n.room:hero=340 if n.x>930 else 1670
 old_room=n.room
 screen="walk"
 art.room=n.room
 art.obj=n.item
 art.npc=n.x
 art.covers=[]
 art.mode=""
 art.who={"bed":"林微","light":"林微","gap":"林微","start":"林微","breakfast":"安安","guard":"知夏","truck":"苏棠","shoot":"纪绯","mirror":"裂面怨影","xia":"夏小满","debt":"周晚晴","wings":"林微","collar":"白瑾","door":"苏棠","gu":"知夏","ji":"纪绯","rush":"白瑾"}.get(s.id,n.who)
 sound.music(s.id in ["mix","listen","whisper"])
 if s.id in ["start","light","gap","bed","seal","rush"]:
  hero=n.x
  if s.id=="start":hero=450
  if s.id=="start" or not chained:begin()
 if s.id=="bed":art.npc=1090
 if s.id=="gap":art.npc=980
 if s.id=="light":hero=820
 if chained and screen=="walk" and s.id in ["light","gap","bed","seal","rush"]:
  # 连续追杀的安全区：站定后可自由停留，靠近目标长按 E 才进入下一段机制
  if absf(hero-art.npc)<200:
   var side=-1. if hero<art.npc else 1.
   art.npc=int(clampf(art.npc+side*260.,206.,2490.))
  flash("安全区  ·  可自由停留，长按 E 继续")
 if s.id=="news":flash("新闻已更新  ·  天桥口事故")
 if s.id=="listen":flash("耳鸣  ·  身体机能 30")
 if s.id=="debt":flash("耳鸣与暗角  ·  身体机能 15")
 art.set_targets([n.x])
 # 灵魂腐蚀每跨过一个 25 的倍数，在下一安全区闪现一次【00】光标（设计文档 5.1）
 if s.id in ["listen","flyer","move","whisper"] and s.corruption_tier()>s.meta.get("zeroTier",0):
  s.meta["zeroTier"]=s.corruption_tier()
  if saved:s.save()
  flash("【00】 光标在屏幕边缘闪了一下")
func begin():
 screen="talk"
 pick=0
 press=0
 elapsed=0
 held=false
 # 行动页改为场景内演出：对话对象站到主角侧边，避免两人重叠在一点。
 if absf(hero-art.npc)<200:
  var side=-1. if hero<art.npc else 1.
  art.npc=int(clampf(art.npc+side*260.,206.,2490.))
 var m=s.node.mode
 if m in ["seal","rush","drag"]:mechanic()
 elif m=="thank":mechanic()
func window_time():
 return (2.4-s.corruption()*.01)*(1.5 if s.meta.assist else 1.)
func mechanic():
 var m=s.node.mode
 screen="action"
 art.mode=m
 elapsed=0
 meter=50.
 count=0
 beat=0
 held=false
 pick=0
 press=0
 remaining=LIMIT.get(m,0.)*(1.5 if s.meta.assist else 1.)
 if m=="soul":remaining=window_time()
 if m=="accounts":
  previous="action"
  screen="phone"
  seen=[0]
  tab=0
 if m=="hold" and "silent" in s.f:remaining=6
 if m=="hold":art.pose_npc("knife",1.0)
 if m in ["dodge","truck","rush"]:art.pose_hero("scared",.6)
 cue_text=CUE.get(m,"")
 if m=="seal":art.set_targets(SPOTS)
 elif m=="rush":art.set_targets([1860,2380])
 elif m not in ["accounts","pin","peek","mix","align","calm","soul"]:art.set_targets([s.node.x])
func advance(i=0):
 art.pose_hero("act",.35)
 s.choose(i)
 enter()
func die(code):
 s.finish(code)
 enter()
func help_text():
 var hints={"light":1,"bed":19,"car":2,"coffee":3,"tail":4,"bar":5,"draft":6,"paper":7,"bang":8,"kitchen":9,"fruit":10,"pool":11,"wine":12,"night":13,"shoot":14,"cloth":15,"pink":16,"collar":17,"debt":18,"cook":21,"truck":22,"door":23,"tea":24,"foyer":25,"team":26,"chair":27}
 var k=hints.get(s.id,0)
 if s.id=="coffee" and 20 in s.meta.cards:k=20
 return CARDS[k-1][2] if k in s.meta.cards else ""
# 对话说话者（用于立绘）
func speaker():
 var w=s.node.who
 if w in art.CHAR:return w
 if s.id in ["gap","bed"]:
  if "安安" in w:return "安安"
  return "林微"
 if s.id=="guard" or s.id=="warn" or s.id=="daughter":return "知夏"
 if s.id=="coffee" or s.id=="cat" or s.id=="xia" or s.id=="ward":return "夏小满"
 if s.id in ["office","rack","fruit","tea","pool","wine","foyer","stay","film","team","listen","flyer"]:return "沈曼"
 if s.id in ["car","tail","draft","paper","broom","bang","truck","news","lift","pink","plan","night","cabinet","usb","mix","record"]:return "苏棠"
 if s.id in ["bar","call"]:return "沈曼"
 if s.id in ["collar","rush"]:return "白瑾"
 if s.id in ["ji","saw","shoot"]:return "纪绯"
 if s.id in ["debt","move"]:return "周晚晴"
 if s.id in ["school","class","door"]:return "许清欢"
 if s.id=="mirror" or s.id=="alley":return "裂面怨影"
 if s.id in ["gu","whisper","studio"]:return "知夏"
 return "陆沉"
# 精简旁白：每节点一句短句，取代冗长段落（状态与 flag 逻辑完全不变）
func line_text():
 var a=s.allies()
 match s.id:
  "debt":
   if s.bai_exposed():return "撕下“白医生”的面具，七十二万，一次还清。"
   if s.debt_paid():return "签下卖房协议。欠条，撕成两半。"
  "move":
   if s.debt_paid():return "红衣的顾青岚伏在陈凯肩上，替我挡下第一波反噬。"
  "gu":
   if s.gu_told():return "“是我不在病房，你没做错。”哭声慢慢平了。"
   if s.call_avoided():return "我挂断电话。那句质问，终局会来讨回。"
  "whisper":
   if s.call_avoided():return "落锁声里，第十席在玻璃深处亮起。"
   if "林微" in a:return "“不是他……”她替我盖好被角。"
   return "灯灭了。纸箱变成一把把空椅。"
  "ward":
   if not "cat" in s.f:return "“你的病……还有几天？”她塞回诊断书。"
  "rack":
   if s.shen_confronted():return "当众点破机关。她再没打算替我留余地。"
   if s.extorted():return "我压低声音开价。她像在重新给我定价。"
   if s.shen_discreet():return "替沈曼圆了场。她第一次没有算计。"
  "truck":
   if s.su_tang_saved():return "我把她推开。手机碎成蛛网，她只盯着我的伤口。"
  "team":
   if s.all_group():return "全组上车。避嫌的代价，是她暂时不站我这边。"
   if s.su_only():return "只带苏棠。玻璃门在沈曼身后合上。"
  "collar":
   if s.white_cracked():return "“拿走这张脸，你也只是普通人。”眼角裂开血线。"
  "listen":
   if s.demo_taken():return "只有试听小样的沙沙声。作品停在 3/4。"
   var t="苏棠还了眼镜盒。" if "苏棠" in a else "苏棠合上画册。"
   return t+("沈曼递来垫资合同。" if "沈曼" in a else "沈曼收起旧照。")+"血从鼻尖落下。"
  "flyer":
   if s.photo_protected():return "我把照片从泥水里捡起。那三个字揉成一团。"
  "saw":
   if s.ji_escaped():return "躲到沈曼身后。那句未读，像一根刺。"
   if s.ji_replied():return "“我过去找你。”她撤回消息，只剩电锯声。"
  "film":
   if s.film_saved():return "成片 3/4。那只手，与我腕上的旧伤贴在同一寸。"
  "ji":
   if s.ji_amends():return "签下赔偿承诺。她用本名签收，没有看镜头。"
   if s.ji_escaped():return "我转身跑了。电锯声一直响到终局。"
   if s.ji_replied():return "“原来你还记得。”她冷笑。"
  "class":
   if "evidence" in s.f:return "“知夏总说，总得有人能出去。”"
   if s.school_help():return "她把霸凌记录递给我：“知夏的事不能再等。”"
  "wings":
   if s.lin_call():return "“你帮我接一下。”她肩膀慢慢松下来。"
   return "我自己接起电话。她始终没有回头。"
  "seal":
   if s.mirrors_sealed():return "五面盖严，5/5。黑水从门缝退了回去。"
  "studio":
   if s.mirrors_sealed():return "“五面都盖上？它已经认得你了。”钟砸碎第六面镜。"
  "plan":
   if s.dungeon_broken():return "“这间没有门的房间，我不会进去。”"
  "night":
   if s.promise_made():return "“永远。”门开了，夜色却比屋里更冷。"
   if s.line_b_night():return "“只谈作品。”灯一点点亮回来。"
  "stay":
   if s.shen_man_passed():return "她说了句白瑾的旧事。第一次像普通人。"
  "usb":
   if s.evidence_found():return "“你女儿还在等你。”伞塞回我手里。"
  "pink":
   if s.obsession_critical():return "铅笔线，又比我的心跳快了半拍。"
 return BRIEF.get(s.id,s.node.line)
# 一句话旁白表（保留全部边标签与 flag 逻辑不动）
const BRIEF={
 "start":"碎瓷与冷汤。她拖我进卧室，手一直抖。",
 "light":"“下次别喝这么多了。听得见吗？”",
 "gap":"门缝蓝光一闪。看清她按下的四个数字。",
 "bed":"刀刃举起，又放下。她在等我先动。",
 "breakfast":"她把温水推来，又给二楼送了一碗饭。",
 "bowl":"画上我的脸被擦穿。“今晚……回来吃饭吗？”",
 "phone":"三面钢壁折出几个倒影，没有一张像我。",
 "accounts":"三个账号，三副面孔。我答应过多少个明天？",
 "car":"右侧引擎轰鸣，挡风玻璃后眼镜反光。",
 "alley":"碎镜里，无脸女人做了个噤声手势。",
 "office":"“迟到。你拿什么救这个项目？”",
 "coffee":"“你说等我毕业接我出来。现在我连家都没了。”",
 "cat":"纸杯滚下台阶。猫凑近那滩深褐色的水洼。",
 "mop":"画里的尸体旁，多了一只舔手掌的小猫。",
 "tail":"整条街，她背着鼓鼓的背包跟在后面。",
 "call":"“老地方。关于伊甸，你不想知道点什么？”",
 "cook":"楼上砸门。她打碎盘子，手伸向水果刀。",
 "bar":"“伊甸的金主叫白瑾。你倒是喝啊。”",
 "daughter":"她跪在泥里，死死护住同学的遗照。",
 "guard":"“别碰那张照片！”",
 "warn":"“你身后站着一个没有脸的女人。”",
 "draft":"七张死法画稿，摊得像在交作业。",
 "paper":"废纸下压着彩带，拴着倾斜的重货架。",
 "broom":"扫把能挑开彩带，再顺势假摔。",
 "rack":"货架轰然倒下。她怎么知道我会在这一秒倒下？",
 "mirror":"古镜里，空白的脸上缓缓长出轮廓。门反锁了。",
 "bang":"“里面还有人吗？”门缝透进最后一线夕阳。",
 "truck":"货车冲来。她站在车灯正中，像不打算躲。",
 "news":"黑屏电视里，多出一副染血的眼镜。",
 "lift":"楼层跳回 14、14、14。倒影里多了一个人。",
 "door":"两只背包，被同时拉开拉链。",
 "kitchen":"“你救她的时候，是不是没犹豫过？”",
 "medicine":"她替我上药。镜中的她，却没有低头。",
 "pink":"“谢谢”便签下压着图纸：卧室没有门。",
 "plan":"《地下室改造图纸》。桌历圈着四月十四。",
 "fruit":"“皱巴巴太老了。”她咬着苹果笑盈盈地说。",
 "tea":"“喝了它，醒醒酒。”杯底沉着一层东西。",
 "pool":"湿脚印通向露台，池水里浮着幽蓝的光。",
 "wine":"指尖停在纽扣上。浴池门缝闪过蓝光。",
 "foyer":"“创业时只有一副耳机。你为什么卖掉我的方案？”",
 "stay":"“今天留下，我们还能回到那时候吗？”",
 "night":"“如果我把门打开，你还会回来吗？”",
 "school":"“最后一张借阅卡上写着 414。”",
 "cabinet":"锁孔上，还沾着新的锈。",
 "usb":"“伞留给你女儿吧。”",
 "rain":"“我只想等你自己告诉我。”",
 "xia":"碎玻璃从掌心滑落。她高烧得站不起来。",
 "saw":"“你不来找我，那我就去找你了。”",
 "shoot":"黑布蒙眼。刃口贴着衣襟，电锯轰鸣绕桌。",
 "film":"沈曼报出全员身份，唯独空下第十席。",
 "ji":"“你说帮我离开伊甸，却拿走了我的全部积蓄。”",
 "class":"“知夏以前总在课桌上画窗户。”",
 "wings":"锅铲一抖。她下意识想躲开那个电话。",
 "cloth":"门缝渗出黑水。五处反光面，午夜前遮严。",
 "seal":"黑布还攥在手里，钟声将响。",
 "studio":"她用沾血的闹钟，砸碎画纸里长出的镜面。",
 "team":"“白瑾抽走了钱。你打算一个人去见她？”",
 "collar":"“跪下，当我的猎犬。”白瑾甩下宝石丝巾。",
 "record":"把七天的呼吸接进调音台，至少有人会知道。",
 "mix":"四段呼吸，停在 25、75、35、60。",
 "listen":"她画了一扇能从里面打开的门。血从鼻尖落下。",
 "flyer":"“私生女”三个字下面，是个抱画本的小女孩。",
 "debt":"七十二万，是小念一辈子的药钱。",
 "move":"一家人围着纸箱吃饭。旧房那边开了庆功宴。",
 "gu":"“那天我要是不去学校，妈妈是不是就不会死？”",
 "whisper":"灯一盏盏灭了。第十席在玻璃深处亮起。",
 "chair":"第七道刻痕熄灭。镜子拿走记忆，留下羞愧的我。",
 "soul":"“没有我的记忆，你凭什么拿走我的人生？”",
 "rush":"“你救得了谁？”黑链从餐桌四周缠来。",
}
func voices():
 var v=[]
 var texts={"林微":"她缠住锁链，喊到失声：“他不是陆沉！”","苏棠":"碎裂的旧眼镜挡在桌旁。“学长，我把门打开了。”","沈曼":"“我看过你的电脑。那个满脑子名利的陆沉，怎么可能准时回家？”","夏小满":"“那张诊断书，我替你保密到今天。”","许清欢":"她拉开铁门：“去吧，我替知夏等你。”","纪绯":"她放下电锯。“相见时一无所有，分开时亦当如此。”"}
 if s.debt_paid():
  v.append("周晚晴   /   "+("她把白瑾签名的病历拍在桌上，欠条撕得粉碎。" if s.bai_exposed() else "她撕碎欠条，把纸屑撒向白瑾。"))
 else:v.append("周晚晴   /   她还攥着欠条，没有站到任何一方。")
 if s.gu_resolved():v.append("顾青岚   /   “知夏，妈妈从没怪你。”红衣挡住镜中伸出的手。")
 for name_ in ["沈曼","夏小满","苏棠","纪绯","许清欢","林微"]:
  if name_ in s.allies() and (name_!="林微" or s.allies().size()>=2):
   # 林微未和解时，沈曼的台词止于"你不是他"（设计文档 4.7）。
   if name_=="沈曼" and "林微" not in s.allies():v.append("沈曼   /   “你不是他。”她没有再说下去。")
   else:v.append(name_+"   /   "+texts[name_])
 if s.allies().size()<2:v.append("没有人能拉住另一条锁链。")
 return v
func menu():
 match screen:
  "title":return ["操作试玩"]+(["继续游戏"] if saved else [])+["新的轮回","死亡画册","设置与操作","退出游戏"]
  "pause":return ["继续","回到某日","死亡画册","设置与操作","返回标题"]
  "days":
   var d=[]
   for i in range(1,s.day+1):d.append("第 %d 日"%i)
   return d+["取消"]
  "settings":return ["操作辅助    "+("开启" if s.meta.assist else "关闭"),"减弱动态    "+("开启" if s.meta.still else "关闭"),"静音    "+("开启" if s.meta.quiet else "关闭"),"返回"]
  "confirm":return ["取消","确认重新开始"]
  "end":return ["重试检查点","回到某日","返回标题"] if s.result<28 else ["回到某日","返回标题"]
  "demo_end":return ["再来一次","返回标题"]
 return []
var return_to="title"
func handle_menu(i):
 var label=menu()[i]
 pick=0
 sound.play()
 match label:
  "操作试玩","再来一次":demo_start()
  "继续游戏":enter()
  "新的轮回":
   if saved:screen="confirm"
   else:
    s.fresh()
    enter()
  "确认重新开始":
   s.fresh()
   enter()
  "继续":screen=previous
  "返回标题":title()
  "退出游戏":get_tree().quit()
  "回到某日":
   return_to=screen
   screen="days"
  "重试检查点":
   s.restore(s.marks[s.retry])
   old_room=""
   enter()
  "死亡画册","设置与操作":
   return_to=screen
   screen="gallery" if label=="死亡画册" else "settings"
   card=0
  "取消","返回":
   if screen=="confirm":title()
   else:screen=return_to
  _:
   if screen=="days":
    s.restore(s.days[i+1])
    old_room=""
    enter()
   else:
    var key=["assist","still","quiet"][i]
    s.meta[key]=not s.meta[key]
    pick=i
    if saved:s.save()

# —— 操作试玩：没有对话面板，靠走位与即时操作完成目标 ——
func demo_start():
 screen="demo"
 demo_hero=340.
 demo_score=0
 demo_t=0.
 demo_press=0.
 demo_taps=0
 demo_near=-1
 demo_focus=-1
 demo_targets=[[540.,"盖镜","hold",1.0],[980.,"收杯","tap",1],[1420.,"避开货架","dodge",1],[1860.,"封窗","tap",3],[2300.,"开门","hold",1.2]]
 demo_done=[]
 for _i in demo_targets.size():demo_done.append(false)
 old_room=""
 art.room="深夜 · 云景公馆"
 art.who=""
 art.npc=0
 art.covers=[]
 art.mode=""
 art.walking=false
 art.hero=int(demo_hero)
 art.position.x=0
 art.lens=0
 var demo_x=[]
 for t in demo_targets:demo_x.append(float(t[0]))
 art.set_targets(demo_x)
 sound.music(false)
 flash("A / D 移动 · E 互动 · TAB 切换重叠目标")

func demo_complete(i):
 demo_done[i]=true
 demo_score+=1
 demo_press=0.
 demo_taps=0
 sound.play()
 flash("完成  ·  "+str(demo_targets[i][1]))
 if demo_score>=demo_targets.size():screen="demo_end"

func demo_update(dt):
 demo_t+=dt
 var direction=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
 var speed=760 if Input.is_key_pressed(KEY_SHIFT) else 520
 # 试玩同样用加速度/摩擦，起步与急停跟手；动作相位按真实速度推进
 vel=move_toward(vel,direction*speed,(6200.0 if direction else 9000.0)*dt)
 if absf(vel)>1.0:
  art.walking=true
  if direction:art.face=direction
  demo_hero=clampf(demo_hero+vel*dt,206,2490)
  var prev=int(art.motion/PI)
  art.motion+=dt*absf(vel)*.025
  if int(art.motion/PI)!=prev:sound.play("step",art.room)
 else:
  art.walking=false
  vel=0.0
 demo_near=-1
 var best=1e9
 if demo_focus>=0 and demo_focus<demo_targets.size() and not demo_done[demo_focus]:
  demo_near=demo_focus
  best=absf(demo_hero-float(demo_targets[demo_focus][0]))
 else:
  demo_focus=-1
  for i in demo_targets.size():
   if not demo_done[i]:
    var dd=absf(demo_hero-float(demo_targets[i][0]))
    if dd<best:
     best=dd
     demo_near=i
 if demo_near>=0 and best<150:
  var t=demo_targets[demo_near]
  # 输入缓冲：提前 ≤120ms 按下 E，进入目标范围时自动兑现（连击类交互更宽容）
  if e_buffer>0.0 and t[2]=="tap":
   e_buffer=0.0
   demo_taps+=1
   sound.play()
   if demo_taps>=int(t[3]):demo_complete(demo_near)
  if t[2]=="hold":
   if Input.is_key_pressed(KEY_E):
    demo_press+=dt
    if demo_press>=float(t[3]):demo_complete(demo_near)
   else:demo_press=0.
 else:
  demo_press=0.
  demo_taps=0
 cam=clampf(demo_hero-940,0,732)
 art.lens=int(cam)
 art.hero=int(demo_hero)

func demo_key(k,ok):
 if screen!="demo":return
 if k==KEY_TAB:
  var base=demo_focus if demo_focus>=0 else demo_near
  for j in range(1,demo_targets.size()+1):
   var idx=posmod(base+j,demo_targets.size())
   if not demo_done[idx]:
    demo_focus=idx
    flash("目标  ·  "+str(demo_targets[idx][1]))
    break
  return
 if demo_near<0:return
 var t=demo_targets[demo_near]
 if absf(demo_hero-float(t[0]))>150:return
 if t[2]=="tap" and k==KEY_E:
  demo_taps+=1
  sound.play()
  if demo_taps>=int(t[3]):demo_complete(demo_near)
 elif t[2]=="dodge" and k in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
  demo_complete(demo_near)

func _input(e):
 if e is InputEventMouseMotion:
  mouse=e.position
  return
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_WHEEL_DOWN and screen=="phone":
  phone_scroll+=1; return
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_WHEEL_UP and screen=="phone":
  phone_scroll=maxi(0,phone_scroll-1); return
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
  held=e.pressed
  if e.pressed:
   for rect in hit:
    if rect.has_point(e.position):
     var idx=hit[rect]
     if screen=="phone":phone_tab(idx)
     elif screen=="action" and s.node.mode=="pin":digit(str(idx))
     elif screen=="talk":choose(idx)
     elif screen=="gallery":card=idx
     elif screen=="demo":demo_key(KEY_D if demo_targets[idx][2]=="dodge" else KEY_E,true)
     elif screen=="demo_end":handle_menu(idx)
     elif screen=="walk" and idx==-1:
      if abs(hero-s.node.x)<160:begin()
      else:flash("再靠近一些")
     elif idx<menu().size():handle_menu(idx)
     return
  return
 if not e is InputEventKey or e.echo:return
 var k=e.keycode
 if k==KEY_SPACE:held=e.pressed
 if k==KEY_E:e_buffer=.12
 if not e.pressed:return
 var ok=k in [KEY_E,KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]
 var d=int(k in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D])-int(k in [KEY_UP,KEY_W,KEY_LEFT,KEY_A])
 if screen=="phone":
  # ↑↓/←→ 切换账号，W/S 滚动长文本，Home 回到顶部
  if k in [KEY_W]:phone_scroll=maxi(0,phone_scroll-1)
  elif k in [KEY_S]:phone_scroll+=1
  elif k==KEY_HOME:phone_scroll=0
  elif d:phone_tab(posmod(tab+d,5))
  if k in [KEY_ESCAPE,KEY_P] or ok:
   if previous=="action":
    if seen.has(0) and seen.has(1) and seen.has(2):advance()
    else:flash("依次查看前三个账号")
   else:screen=previous
  return
 if screen=="gallery":
  if k==KEY_ESCAPE:screen=return_to
  else:card=posmod(card+d,27)
  return
 if screen=="demo" or screen=="demo_end":
  if k==KEY_ESCAPE:title()
  elif menu().size():
   pick=posmod(pick+d,menu().size())
   if ok:handle_menu(pick)
  else:demo_key(k,ok)
  return
 if k==KEY_ESCAPE:
  if screen in ["settings","days"]:screen=return_to
  elif screen=="confirm":title()
  elif screen=="pause":screen=previous
  elif screen in ["action","talk","walk"]:
   previous=screen
   screen="pause"
   held=false
  elif screen=="end":title()
  pick=0
  return
 if k==KEY_P and screen=="walk" and s.day>1 and "phone" in s.meta.seen:
  previous=screen
  screen="phone"
  tab=0
  return
 if menu().size():
  pick=posmod(pick+d,menu().size())
  if ok:handle_menu(pick)
 elif screen=="walk":
  if k in [KEY_W,KEY_ENTER] and abs(hero-s.node.x)<120:begin()
 elif screen=="talk":
  var size=s.node.edges.size() if s.node.mode=="" else 1
  if k>=KEY_1 and k<=KEY_9:
   var quick=k-KEY_1
   if quick<size:choose(quick)
   return
  pick=posmod(pick+d,size)
  if ok:choose(pick)
 elif screen=="action":action_key(k,ok)
func phone_tab(i):
 if i!=tab:phone_scroll=0
 tab=i
 if not i in seen:seen.append(i)
 sound.play()
func choose(i):
 sound.play()
 # 放弃母带需二次确认：第一次只提示作品将停在 3/4，第二次才真正走边。
 # 状态机测试直接调用 State.choose()，不受表现层确认影响。
 if s.id=="record" and s.node.edges[i][1]=="listen" and "demo" in s.node.edges[i][2] and not confirm_demo:
  confirm_demo=true
  flash("放弃正式母带？作品将停在 3/4，再按一次确认")
  return
 if s.node.mode=="":advance(i)
 else:mechanic()
func digit(t):
 if pin.length()>=4:pin=""
 pin+=t
 sound.play()
 if pin=="0414":
  s.meta["phoneUnlocked"]=true
  if saved:s.save()
  peek_replay=false
  advance()
 elif pin.length()==4:
  tries+=1
  if tries>=2:
   peek_replay=true  # 回看门缝片段：04:00 她按下的四个数字
   flash("门缝里的光   0  4  1  4")
  else:flash("密码错误")
func action_key(k,ok):
 match s.node.mode:
  "drag":
   if ok:advance()
  "thank":
   if ok:advance()
  "pin":
   if k>=KEY_0 and k<=KEY_9:digit(str(k-KEY_0))
   if k>=KEY_KP_0 and k<=KEY_KP_9:digit(str(k-KEY_KP_0))
   if k==KEY_BACKSPACE:pin=pin.left(-1)
   # 已解锁过的玩家可直接填入门缝里记住的密码
   if ok and s.phone_unlocked() and pin=="":
    flash("已记住门缝里的密码")
    for ch in "0414":digit(ch)
  "dodge":
   if k in [KEY_A,KEY_LEFT]:advance()
  "truck":
   if ok:advance()
  "guard":
   if ok:
    if abs(remaining-(2. if count==0 else .7)*(1.5 if s.meta.assist else 1.))<=.4:
     count+=1
     sound.play()
     if count==2:advance()
    else:advance(1)
  "lift","tap","voices":
   if ok:
    count+=1
    sound.play("heart")
    if count>=({"lift":3,"tap":6,"voices":voices().size()}[s.node.mode]):advance()
  "mix","align":
   if ok:
    if abs(meter-[25,75,35,60][count])<=5:
     count+=1
     sound.play()
     if count>=(4 if s.node.mode=="mix" else 1):advance()
    else:flash("还没有对齐")
  "soul":
   if k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
    if (k in [KEY_LEFT,KEY_A])==(count%2==0):
     count+=1
     remaining=window_time()
     if count==3:advance()
    else:die(27)
  "rush":
   if k==KEY_SPACE:slow=.55
func _process(delta):
 clock+=delta
 notice-=delta
 e_buffer=maxf(0.0,e_buffer-delta)
 if not screen in ["walk","action","demo"]:vel=0.0
 AudioServer.set_bus_mute(0,s.meta.quiet)
 art.still=s.meta.still
 art.clock=clock if not s.meta.still else floor(clock*4)/4.
 art.walking=false
 if screen=="demo":
  demo_update(delta)
 elif screen in ["walk","action","talk"]:
  elapsed+=delta
  if screen=="walk" or (screen=="action" and s.node.mode in ["seal","rush"]):walk(delta)
  if screen=="action":update_action(delta)
  cam=clampf(hero-940,0,732)
  art.lens=cam
  art.hero=hero
  if s.node.mode=="drag" and screen=="action":
   # 拖动演出：她在主角前方约一臂距离牵引，避免两具骨架交叠
   art.npc=int(hero-330)
  if s.node.mode in ["hold","peek"] and screen=="talk":art.mode=s.node.mode
 art.talkMode=not (screen in ["walk","action","talk","demo"])
 # 真实节点世界：CharacterBody2D 物理、Camera2D 跟随、五层视差、骨架与光照逐帧同步
 var hx=demo_hero if screen=="demo" else hero
 var acting=(demo_press>0.) if screen=="demo" else (press>0. and screen in ["walk","action"])
 var danger=0.
 if screen=="action" and (freeze>0 or s.node.mode in ["dodge","truck","rush"]):danger=clampf(freeze/2.+.35,0,1)
 art.sync_world(hx,cam,delta,acting,danger)
 art.queue_redraw()
 hud.queue_redraw()
func walk(dt):
 var direction=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
 slow-=dt
 freeze-=dt
 # 起步 ~0.08s 达全速、松手 ~0.06s 停住：跟手但保留惯性手感
 var speed=555 if Input.is_key_pressed(KEY_SHIFT) or screen=="action" else 337
 var target=direction*speed if direction and freeze<=0 else 0.0
 vel=move_toward(vel,target,(4200.0 if direction else 6200.0)*dt)
 if absf(vel)>1.0:
  art.walking=true
  if direction:art.face=direction
  hero=clampf(hero+vel*dt,206,2490)
  var prev=int(art.motion/PI)
  art.motion+=dt*absf(vel)*.025
  if int(art.motion/PI)!=prev:sound.play("step",art.room)
 else:vel=0.0
 var goal=s.node.x
 var duration=.8
 if screen=="action" and s.node.mode=="seal":
  near_idx=0
  for j in 5:
   if abs(hero-SPOTS[j])<abs(hero-SPOTS[near_idx]):near_idx=j
  goal=SPOTS[near_idx]
  duration=1.
 elif screen=="action":
  goal=1860 if stage==0 else 2380
  if count<6-s.allies().size() and hero>725+count*245:
   count+=1
   if slow<=0:
    freeze=2
    flash("被锁链缠住")
    art.pose_hero("down",.8)
    sound.play("death")
 if abs(hero-goal)<136 and Input.is_key_pressed(KEY_E) and freeze<=0:
  press+=dt
  if press>=duration:
   press=0
   if screen=="walk":begin()
   elif s.node.mode=="seal":
    if not near_idx in art.covers:
     art.covers.append(near_idx)
     sound.play()
     if art.covers.size()==5:advance()
   elif stage==0:stage=1
   else:advance()
 else:press=0
func update_action(dt):
 var m=s.node.mode
 remaining-=dt
 if m in ["dodge","truck"]:art.phase=clampf(1-remaining/LIMIT[m],0,1)
 match m:
  "drag":
   hero=450+minf(elapsed*91,400)
   if elapsed>5:advance()
  "peek":
   # 文档 7.2：移动视线对准亮屏，停留 1 秒看完密码。
   meter=clampf(meter+dt*45*(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))),0,100)
   if abs(meter-72)<10:press+=dt
   else:press=0
   if press>=1.:advance()
  "hold":
   if "silent" in s.f:
    if remaining<=0:die(1)
    return
   if held:count=1
   # 文档 7.2：三次心跳共 6 秒，1.5 秒内必须按住。
   if beat<3 and elapsed>=2.*(beat+1):
    beat+=1
    sound.play("heart")
   if elapsed>1.5 and count==0 or count and not held and not s.meta.assist:die(19)
   elif remaining<=0:advance()
  "tap":
   if s.meta.assist and held and elapsed>2:advance()
   elif remaining<=0:die(8)
  "calm":
   meter+=dt*(-12 if held else 12)*(.7 if s.meta.assist else 1.)
   press=press+dt if meter<20 or meter>80 else 0.
   if press>=2:die(14)
   elif remaining<=0:advance()
  "mix","align":
   # 文档 7.2：左右移动波形，偏差进入 ±5 格（约 0.2 秒窗口）时按 E 锁定。
   var dir=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
   meter=clampf(meter+dt*60*dir,0,100)
  "thank","guard","truck":
   if remaining<=0:advance(1)
  _:
   if remaining<=0 and m in FAIL:die(FAIL[m])
func rect(x,y,w,h,c):
 hud.draw_rect(Rect2(x,y,w,h),c)
# 屏幕空间底部渐变压暗：成熟 2D 叙事游戏的标准字幕遮罩。
# 上半段几乎透明、下半段平滑加深，人物小腿自然沉入地面暗部，不产生硬切线。
func bottom_fade(y0:float,y1:float,peak:float):
 var col=Color("050910")
 var n=44
 var hh=(y1-y0)/n
 for i in n:
  var u=(float(i)+.5)/float(n)
  var a=peak*u*u*(3.0-2.0*u)
  rect(0,y0+i*hh,1920,hh+1.2,Color(col.r,col.g,col.b,a))
 rect(0,y1,1920,1080-y1,Color(col.r,col.g,col.b,peak))
func shadow_text(t,x,y,size=32,c=PAPER,width=1740):
 text_at(t,x+2,y+2,size,Color(0,0,0,.70),width)
 text_at(t,x,y,size,c,width)
func text_at(t,x,y,size=32,c=PAPER,width=1740,center=false):
 hud.draw_string(font,Vector2(x,y),str(t),HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width,size,c)
func para(t,x,y,width,size=32,c=PAPER):
 var line=""
 var py=y
 for letter in t:
  if letter=="\n" or font.get_string_size(line+letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
   text_at(line,x,py,size,c,width+6)
   line=""
   py+=size+15
  if letter!="\n":line+=letter
 text_at(line,x,py,size,c,width+6)
# 把文本按 \n 与宽度排版为显示行数组（与 para 的换行规则一致），供手机滚动裁剪用。
func layout_lines(t,width,size=32):
 var out=[]
 var line=""
 for letter in t:
  if letter=="\n" or font.get_string_size(line+letter,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
   out.append(line)
   line="" if letter=="\n" else str(letter)
  else:line+=letter
 out.append(line)
 return out
func btn(i,label,x,y,w,h,on):
 var area=Rect2(x,y,w,h)
 hit[area]=i
 var hover=area.has_point(mouse)
 var bg=Color("743331") if on else (Color("233544") if hover else Color("14202af5"))
 rect(x,y,w,h,bg)
 rect(x,y,5,h,GOLD if on else (Color("6d8794") if hover else Color("3c4951")))
 rect(x,y+h-2,w,2,Color("d5ae72",.5) if on else Color("ffffff10"))
 text_at(label,x+25,y+h*.69,28 if label.length()<29 else 24,PAPER,w-32)
# 对话选项：序号徽章 + 视觉卡片 + 悬停反馈
func choicebtn(i,label,x,y,w,h,on):
 var area=Rect2(x,y,w,h)
 hit[area]=i
 var hover=area.has_point(mouse)
 rect(x,y,w,h,Color("743331e0") if on else (Color("223442c4") if hover else Color("0e1822a8")))
 rect(x,y,5,h,GOLD if on else (Color("7d97a4") if hover else Color("374750")))
 rect(x,y+h-2,w,2,Color("d5ae72",.5) if on else Color("ffffff10"))
 rect(x+70,y+14,1,h-28,Color("9fb6c4",.16))
 text_at("%02d"%(i+1),x+16,y+h*.68,26,GOLD,48,true)
 var shown=label
 if shown.length()>30:shown=shown.substr(0,29)+"…"
 text_at(shown,x+78,y+h*.68,27 if shown.length()<24 else 23,PAPER,w-96)
 if on or hover:
  hud.draw_line(Vector2(x+w-26,y+h*.5),Vector2(x+w-12,y+h*.5),GOLD,3)
  hud.draw_line(Vector2(x+w-19,y+h*.5-7),Vector2(x+w-12,y+h*.5),GOLD,3)
  hud.draw_line(Vector2(x+w-19,y+h*.5+7),Vector2(x+w-12,y+h*.5),GOLD,3)
func logo():
 rect(0,0,1920,1080,Color("09091447"))
 # 右侧是会呼吸、会眨眼的主角骨架（真实节点，非立绘贴片）
 rect(0,0,1920,1080,Color("08060a",.62))
 for j in 30:rect(0,0,1070-j*32,1080,Color(INK2,.12))
 # 装饰竖线与角标
 rect(92,150,2,880,Color("d5ae72",.28))
 rect(88,150,10,10,GOLD); rect(88,1028,10,10,GOLD)
 text_at("D E A D L Y    D A T E S    /    0 7",136,161,26,GOLD)
 text_at("七日情债",116,341,148)
 rect(130,378,88,4,RED)
 text_at("27 种 完 美 死 法",249,397,34,RED)
 rect(136,470,360,2,Color("d5ae72",.3))
 text_at("七天 · 七个她 · 二十七种死法",136,500,22,GREY,440)
 text_at("↑ ↓  选择     /     ENTER  确认",133,1004,22,GREY)
const INK2=Color("040810")
func paint():
 hit={}
 art.talkMode=not (screen in ["walk","action","talk","demo"])
 if art.title_rig:art.title_rig.visible=(screen=="title")
 if screen=="title":
  logo()
  var items=menu()
  for i in items.size():btn(i,items[i],133,516+i*79,448,61,i==pick)
 elif screen=="end":paint_result()
 elif screen=="gallery":paint_gallery()
 elif screen=="phone":paint_phone()
 elif screen=="demo":paint_demo()
 elif screen=="demo_end":paint_demo_end()
 elif screen in ["days","pause","settings","confirm"]:
  rect(0,0,1920,1080,VEIL)
  rect(150,120,560,900,Color("0a111be8"))
  rect(150,120,560,3,GOLD)
  rect(150,120,3,900,Color("d5ae72",.35))
  text_at({"days":"回溯  /  此后的本轮进度将撤销","pause":"暂停","settings":"设置与操作","confirm":"覆盖当前轮回？永久画册会保留。"}[screen],217,194,44)
  rect(217,258,420,2,Color("d5ae72",.3))
  var items=menu()
  for i in items.size():btn(i,items[i],219,282+i*85,548,68,i==pick)
  if screen=="settings":
   para("A / D　左右移动\nShift　快走　　长按 E　调查\nW / 回车　进入互动\n方向键选择　空格确认\nP　手机　　Esc　暂停\n\n操作辅助延长限时窗口\n减弱动态降低环境动画",892,302,760,30)
  if screen=="pause":
   para("第 %d 日　·　%s\n\n已和解　%d / 6\n%s\n\n作品　%d / 4　　侵蚀　%d\n执念　%d　　画稿　%d / 27"%[s.day,s.node.room,s.allies().size(),"　".join(s.allies()),progress(),s.corruption(),s.obsession(),s.meta.cards.size()],894,302,809,32)
 else:
  var n=s.node
  rect(0,0,1920,109,Color("050910dd"))
  rect(0,109,1920,1,Color("d5ae72",.20))
  for i in 10:rect(0,109+i*3,1920,3,Color("050910",.16*(1.0-i/10.0)))
  text_at("DAY   0%d"%s.day,71,69,34,GOLD)
  text_at(n.room,279,69,34)
  text_at("机能  %d     /     画稿  %02d     /     ESC  暂停"%[[100,88,74,60,45,30,15][s.day-1],s.meta.cards.size()],1260,65,26,GREY)
  if screen=="talk":
   # 场景内行动：无对话面板、无横贯黑条，只留底部渐变上的一行现场提示 + 动作卡。
   bottom_fade(690,900,.74)
   var brief=line_text()
   if brief.length()>52:brief=brief.substr(0,51)+"…"
   rect(70,762,4,74,RED)
   shadow_text("现场  ·  "+speaker(),96,790,20,GOLD,700)
   shadow_text(brief,96,828,26,PAPER,1710)
   var labels=n.edges if n.mode=="" else [["开始操作  /  E"]]
   var gap=18
   var ww=minf(560,(1780-gap*(labels.size()-1))/labels.size())
   var total=ww*labels.size()+gap*(labels.size()-1)
   var x0=(1920-total)/2.
   for i in labels.size():choicebtn(i,labels[i][0],x0+i*(ww+gap),866,ww,76,pick==i)
   shadow_text("%d 项行动     1-%d / A D 选择     E 或点击执行"%[labels.size(),labels.size()],70,1039,20,GREY,1100)
   if help_text()!="":shadow_text("线索  ·  "+help_text(),1400,1039,20,GOLD,470)
  elif screen=="action":paint_action()
  else:
   objective(n.x,n.item)
   text_at("A / D   移动       SHIFT   快走       长按 E   调查       P   手机",70,1029,25,GREY)
 if notice>0:
  rect(560,116,800,52,VEIL)
  text_at(message,560,148,26,GOLD,800,true)
func paint_demo():
 rect(0,0,1920,109,Color("050910dd"))
 text_at("操作试玩",71,69,34,GOLD)
 text_at("完成  %d / %d      用时  %.1f 秒"%[demo_score,demo_targets.size(),demo_t],430,69,27,PAPER,820)
 text_at("ESC  返回",1665,69,24,GREY,200)
 if demo_near>=0 and not demo_done[demo_near]:
  var t=demo_targets[demo_near]
  var verb="长按 E  "+str(t[1]) if t[2]=="hold" else ("连按 E  "+str(t[1])+"  %d/%d"%[mini(demo_taps,int(t[3])),int(t[3])] if t[2]=="tap" else "A / D  "+str(t[1]))
  text_at(verb,650,232,32,GOLD,620,true)
 for i in demo_targets.size():
  if demo_done[i]:continue
  var a=float(demo_targets[i][0])-cam
  if a<-120 or a>2040:continue
  var t=demo_targets[i]
  var lab="长按 E  "+str(t[1]) if t[2]=="hold" else ("连按 E  "+str(t[1]) if t[2]=="tap" else "A / D  "+str(t[1]))
  rect(a-100,596,200,78,VEIL)
  rect(a-100,596,5,78,GOLD if i==demo_near else Color("6d8794"))
  text_at(lab,a-94,635,23,PAPER if i!=demo_near else GOLD,188,true)
  hud.draw_line(Vector2(a,674),Vector2(a,768),GOLD if i==demo_near else Color("6d8794",.45),2)
  hud.draw_circle(Vector2(a,774),7,GOLD if i==demo_near else GREY)
  if i==demo_near and t[2]=="hold":
   rect(a-92,790,184*clampf(demo_press/float(t[3]),0,1),8,RED)
  hit[Rect2(a-116,580,232,216)]=i
 text_at("A / D 移动      SHIFT 快走      E 互动      TAB 切目标      ESC 返回",70,1029,25,GREY)
func paint_demo_end():
 rect(0,0,1920,1080,VEIL)
 text_at("操作完成",520,292,68,GOLD,880,true)
 text_at("目标  %d / %d      用时  %.1f 秒"%[demo_score,demo_targets.size(),demo_t],520,404,36,PAPER,880,true)
 text_at("无对白  ·  全靠走位与即时操作",520,476,27,GREY,880,true)
 for i in menu().size():btn(i,menu()[i],700,590+i*88,520,72,i==pick)
func progress():
 var p=0
 for i in range(1,5):
  if "p"+str(i) in s.f:p+=1
 return p
func objective(x,t):
 var a=clampf(x-cam,231,1680)
 var near=abs(hero-x)<120
 var label=("E   " if near else ("←  " if hero>x else "→  "))+t
 rect(a-219,260,438,66,VEIL)
 text_at(label,a-216,304,27,GOLD if near else PAPER,432,true)
 var hold_dur=1.0 if screen=="action" and s.node.mode=="seal" else 0.8
 rect(a-216,325,432*minf(press/hold_dur,1),5,RED)
 hud.draw_line(Vector2(a,335),Vector2(a,400),GOLD,2)
 hud.draw_circle(Vector2(a,406),6,GOLD)
 hit[Rect2(a-230,250,460,90)]=-1
 if Rect2(a-230,250,460,90).has_point(mouse):
  hud.draw_circle(Vector2(a,406),11,Color("d5ae72",.25))
func paint_action():
 var m=s.node.mode
 # 常驻方向字幕：不依赖闪烁/震动，减弱动态设置下依然可读
 if cue_text!="":
  rect(70,118,510,44,Color("050910d8"))
  rect(70,118,4,44,GOLD)
  text_at("♪   "+cue_text,95,149,24,GOLD,470)
 var tip=""
 if m=="pin":
  rect(0,109,1920,971,VEIL)
  text_at("输入四位密码",660,276,42,PAPER,600,true)
  text_at(pin+"·".repeat(4-pin.length()),665,400,57,GOLD,590,true)
  for j in 10:btn(j,str(j),713+((j-1)%3 if j else 1)*178,464+(int((j-1)/3.) if j else 3)*98,144,78,false)
  if peek_replay:
   # 回看 Day1 门缝片段：蓝光下四个数字格依次亮起
   rect(1080,268,700,300,Color("050910f2"))
   text_at("回看  ·  01:00 门缝",1104,292,24,GOLD,650)
   for j in 4:
    rect(1120+j*158,344,132,150,Color("263948"))
    if tries>=1:text_at("0414"[j],1124+j*158,372,86,GOLD,124,true)
   text_at("0  4  1  4",1104,526,30,PAPER,650)
  if s.phone_unlocked():
   text_at("已记住门缝密码   /   E 或回车 直接填入",640,912,25,GOLD,780,true)
  else:
   text_at("键盘或点击输入   /   退格删除",680,966,25,GREY,560,true)
  return
 if m=="seal":
  objective(SPOTS[near_idx],GOALS[near_idx]+("  ✓" if near_idx in art.covers else ""))
  tip="长按 E 覆盖反光面    %d / 5    ·    A / D 移动"%art.covers.size()
 elif m=="rush":
  objective(1860 if stage==0 else 2380,"破坏神像" if stage==0 else "击碎真相之镜")
  if count<6-s.allies().size():rect(725+count*245-cam,171,18,680,RED)
  tip="向右移动    /    空格闪避红链    /    长按 E 破坏"
 elif m=="drag":
  tip="23:45    /    "+s.node.line
 elif m=="thank":
  tip="林微    “听得见吗？”         E   说声谢谢    /    沉默"
 elif m=="peek":
  rect(0,110,1920,765,Color("050910c9"))
  rect(1260,290,235,403,DARK)
  for j in 4:
   rect(1294,312+j*90,164,78,GOLD if press>.4+j*.55 else Color("263948"))
   if press>.05+j*.22:text_at("0414"[j],1297,372+j*90,48,DARK,152,true)
  rect(meter*18,230,5,536,PAPER)
  tip="A / D 移动视线，对准亮屏停留 1 秒看完数字"
 elif m=="hold":
  tip="她已经听见了沉默。" if "silent" in s.f else "按住空格或鼠标左键   /   屏息至刀落下     %d / 3"%mini(3,1+beat)
  rect(597,800,722,17,DARK)
  rect(597,800,(.28 if held else .85)*710+sin(clock*11)*12,17,GOLD if held else RED)
 elif m=="truck":tip="货车从右侧逼近！    E   扑救    /    等待"
 elif m=="dodge":tip="引擎声 · 右方       ← 或 A   向左闪避"
 elif m=="tap":tip="连续按 E 拍门     %d / 6"%count
 elif m=="guard":
  var diff=remaining-(2. if count==0 else .7)*(1.5 if s.meta.assist else 1.)
  hud.draw_arc(Vector2(960,480),120,0,TAU,90,GOLD,5)
  hud.draw_arc(Vector2(960,480),maxf(12,120+diff*120),0,TAU,90,PAPER,8)
  tip="白圈靠近金圈时按 E    %d / 2"%count
 elif m=="lift":tip="按 E 前往一楼      /      "+"14   ".repeat(count+1)
 elif m=="calm":
  rect(0,110,1920,750,Color("040309ed"))
  rect(460,553,1000,18,RED)
  rect(660,553,600,18,GOLD)
  rect(460+meter*10,530,10,66,PAPER)
  tip="保持在金色区域    /    按住空格下降，松开上升"
 elif m in ["align","mix"]:
  rect(230,300,1460,376,VEIL)
  for i in 210:
   var x=391+i*5
   var y=sin(i*.15)*38+sin(i*.43)*11
   rect(x+[25,75,35,60][count]*1.7,407+y,5,6,GOLD)
   rect(x+meter*1.7,520+y,5,6,PAPER)
  rect(460+[25,75,35,60][count]*10,618,12,47,GOLD)
  rect(460+meter*10,641,12,36,PAPER)
  tip="A / D 左右移动波形，对齐金线后按 E 锁定    %d / %d%s"%[count,4 if m=="mix" else 1,"   ·   错拍保留重试" if m=="mix" else ""]
 elif m=="voices":tip=voices()[count]+"    [E]"
 elif m=="soul":
  text_at("→" if count%2==0 else "←",600,546,145,RED,720,true)
  tip="按镜像的反方向键   /   抵抗夺舍    %d / 3"%count
 rect(0,883,1920,197,VEIL)
 rect(0,883,1920,2,Color("d5ae72",.35))
 rect(55,930,6,84,GOLD)
 text_at(tip,81,976,29,PAPER,1760,true)
 if remaining>0:
  var total=window_time() if m=="soul" else LIMIT.get(m,1)*(1.5 if s.meta.assist else 1.)
  rect(265,1011,1390*clampf(remaining/total,0,1),6,RED)
  text_at("%.1f"%remaining,1690,1023,24,GOLD)
func paint_phone():
 rect(0,0,1920,1080,Color("03040bd9"))
 rect(378,78,1164,918,Color("16232d"))
 rect(378,78,1164,3,GOLD)
 rect(378,78,3,918,Color("d5ae72",.4))
 text_at("陆沉    /    星渊互动   ·   设计组组长",456,177,36)
 var names=["工作账号","家人与同事","隐身小号","临港新闻","相册"]
 for j in 5:btn(j,names[j],461,240+j*100,266,77,j==tab)
 var news="临港早报：伊甸美学公馆再推高端抗衰疗程，引发名流圈追捧。"
 if s.day>=3:news+="\n"+("临港晚报：无名英雄天桥口飞扑救下女子，监控视频全城热传！" if "saved" in s.f else "临港晚报：天桥口货车事故致一名女子身亡，警方寻找目击者。")
 if s.day>=5:news+="\n热点追踪：红玫瑰废弃艺术公馆五年前悬案再度引发网友热议。"
 if s.day>=6 and "evidence" in s.f:news+="\n教育速报：多年前校园冤案迎来铁证平反，涉事旧校长已被带走调查。"
 if s.day>=7:news+="\n突发简讯：气象预警今夜将迎强雷暴天气。"
 var zero="对方正在输入中……"
 if s.meta.day>=5 or s.meta.cards.size()>=3:zero="你为什么在这具躯壳里醒来？"
 if s.meta.day>=7 or s.meta.cards.size()>=8:zero="第十把椅子是留给陆沉自己的。"
 # 三大账号对齐设计文档 6.2：工作号(沈曼)、家人同事号(林微/糖霜)、隐身小号(小满/Scarlet/清欢/B/【00】)
 var chats=[
  "【工作账号】  陆沉  ·  星渊互动  ·  设计组组长\n\n沈曼（曼姐）  昨天 18:40\n“一套动作方案拖这么久，明早九点必须给我看到进度。”\n陆沉  18:42\n“明白，曼姐。”\n\n线索：所有非公事的敏感聊天记录均已被手动清空。",
  "【家人与同事号】\n\n林微（妻子）  前天 17:30\n“今晚回来吃饭吗？我炖了汤，安安一直问你。”\n陆沉  19:15\n“临时有个会，不回了。”\n林微  昨天 21:00\n“饭菜还热着，你少喝点酒，早点回来。”\n陆沉  21:03\n“加班。”\n\n糖霜（苏棠）  三天前 22:10\n“学长，被调离《新纪元》别太难过，你永远是最有才华的设计师。”\n陆沉  22:18\n“谢谢糖霜，公司里也就只有你懂我。”",
  "【隐身小号】\n\n小满（夏小满）  昨天 14:20\n“继父把我赶出家门了，你为什么不回我消息？你一直在骗我吗？”\n今早 07:10\n“我打听到你在星渊互动上班了，今天给你带咖啡。”\n\nScarlet（纪绯）  两周前的记录已被删光\n"+("“你不来找我，那我可就去找你了。”" if s.day>=5 else "（两周前的记录已被手动删除）")+"\n\n清欢（许老师）  三天前\n“陆沉，你连自己孩子都不管，你嘴里到底有哪一句是真的？”\n\nB（白瑾）  四天前\n“别忘了是谁把你捧上来的。不听话的玩具，下场通常不太好看。”\n\n【00】   "+zero,
  news,
  "04 / 14    伊甸美学公馆\n\n照片里只有一把空椅子。玻璃上看得见拍照人的袖口，却没有脸。"
 ]
 # 长文本滚动：先精确排版成显示行(含自动换行)，再裁剪到面板可视区，避免溢出边界
 var lines=layout_lines(chats[tab],655,30)
 var line_h=45
 var visible=13
 var max_scroll=maxi(0,lines.size()-visible)
 phone_scroll=clampi(phone_scroll,0,max_scroll)
 for i in range(phone_scroll,mini(phone_scroll+visible,lines.size())):
  text_at(lines[i],801,294+(i-phone_scroll)*line_h,30,PAPER,661)
 if max_scroll>0:
  text_at("W / S 或滚轮翻阅  %d/%d" % [mini(phone_scroll+1,max_scroll+1),max_scroll+1],801,884,20,GREY,655)
 text_at("↑ ↓ 切换    /    E 返回    ·    "+("请查看前三个账号" if previous=="action" else "已解锁"),462,911,27,GOLD)
func sketch(idx):
 rect(165,156,612,745,Color("ceb896"))
 var rng=RandomNumberGenerator.new()
 rng.seed=idx*139
 for i in 420:
  var x=rng.randf_range(174,738)
  var y=rng.randf_range(171,895)
  hud.draw_line(Vector2(x,y),Vector2(x+21,y-6),Color(INK2,.1),1)
 for i in 40:
  var o=Vector2(rng.randfn(0,4),rng.randfn(0,5))
  hud.draw_arc(Vector2(478,440)+o,123+i%5,.2,5.9,57,Color(INK2,.31),1.5)
  for j in [-1,1]:
   hud.draw_line(Vector2(474+j*70,543)+o,Vector2(472+j*196,794)+o,Color(INK2,.4),1)
   hud.draw_line(Vector2(475+j*28,453)+o,Vector2(477+j*82,435)+o,Color(INK2,.6),1)
  var angle=idx*.7+rng.randfn(0,.06)
  hud.draw_line(Vector2(478,441)+Vector2.from_angle(angle)*231,Vector2(478,440)-Vector2.from_angle(angle)*235,Color("8d19194a"),2)
 text_at("Nº %02d"%idx,210,243,44,DARK)
 text_at(CARDS[idx-1][0],189,860,31,DARK,553,true)
func paint_result():
 rect(0,0,1920,1080,VEIL)
 var n=s.result
 if n<=27:sketch(n)
 else:
  rect(0,0,798,1080,Color("99714a36"))
  text_at("终",81,638,280,GOLD,639,true)
 text_at("结局    /    END" if n in State.LABELS else "死亡画稿    /    %02d"%n,898,233,30,RED)
 text_at(State.LABELS[n] if n in State.LABELS else CARDS[n-1][0],891,341,59)
 para(State.EPILOGUE[n] if n in State.LABELS else CARDS[n-1][1],896,430,864,30)
 if n<=27:para(CARDS[n-1][2],896,596,878,25,GOLD)
 for i in menu().size():btn(i,menu()[i],899,710+i*83,488,65,pick==i)
func paint_gallery():
 rect(0,0,1920,1080,VEIL)
 if card+1 in s.meta.cards:sketch(card+1)
 else:text_at("未曾经历",160,555,51,GREY,611,true)
 text_at("苏棠的画册    %d / 27"%s.meta.cards.size(),858,187,48)
 for j in 27:btn(j,"%02d"%(j+1) if j+1 in s.meta.cards else "·",862+j%9*99,249+int(j/9.)*99,85,81,card==j)
 if card+1 in s.meta.cards:para(CARDS[card][1],863,623,870,29)
 var endings=[]
 for k in s.meta.ends:endings.append(State.LABELS[k])
 para("结局   %d / 7    "%endings.size()+"  ".join(endings),863,790,855,27,GOLD)
 text_at("← →  翻阅      /      ESC  返回",871,948,24,GREY)
func run_tests():
  # 核心自检：验证状态机结局判定与关键 flag 解析正确性。
  # 完整回归见 tests/suite.gd（--script tests/suite.gd 运行）。
  # 注意：tests/ 目录在导出时被排除，这里用 load() 仅在测试模式运行时加载。
  var kit = load("res://tests/testkit.gd").new() if ResourceLoader.exists("res://tests/testkit.gd") else null
  if kit == null:
    print("SELF-CHECK: testkit missing")
    get_tree().quit(1)
    return
  var fails=0
  kit.fresh()
  kit.run(kit.path_true_end())
  if kit.s.result!=30: fails+=1; print("FAIL 真结局 result=",kit.s.result)
  kit.fresh()
  var coffee_cat=false
  for e in kit.s.book.nodes["coffee"].edges:
    if e[0]=="转账三千，帮她找住处" and e[2]=="cat": coffee_cat=true
  if coffee_cat: fails+=1; print("FAIL coffee 误设 cat")
  var mop_cat=false
  for e in kit.s.book.nodes["mop"].edges:
    if e[0]=="收好拖把" and e[2]=="cat": mop_cat=true
  if not mop_cat: fails+=1; print("FAIL mop 未设 cat")
  if preload("res://core/gallery.gd").CARDS.size()!=27: fails+=1; print("FAIL CARDS != 27")
  var covered=0
  for i in range(1,28):
    var hit=false
    for id in kit.s.book.nodes:
      for e in kit.s.book.nodes[id].edges:
        if e[1].is_valid_int() and int(e[1])==i: hit=true
    if hit or i in [1,2,8,14,15,19,20,27]: covered+=1
  if covered!=27: fails+=1; print("FAIL 死法覆盖 ",covered)
  print("SELF-CHECK: ", "PASS" if fails==0 else "%d FAILS"%fails)
  get_tree().quit(1 if fails>0 else 0)

