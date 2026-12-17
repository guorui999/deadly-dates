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
const LIMIT={"hold":7.5,"thank":6.,"dodge":1.2,"guard":3.,"tap":5.,"truck":2.,"calm":12.,"seal":90.,"rush":30.}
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
 art.who="林微"
 art.mode="hold"
 art.walking=false
 art.lens=0
 art.covers=[]
func flash(t):
 message=t
 notice=2.5
func enter():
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
  begin()
 if s.id=="bed":art.npc=1090
 if s.id=="gap":art.npc=980
 if s.id=="light":hero=820
 if s.id=="news":flash("新闻已更新  ·  天桥口事故")
 if s.id=="listen":flash("耳鸣  ·  身体机能 30")
 if s.id=="debt":flash("耳鸣与暗角  ·  身体机能 15")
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
func advance(i=0):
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
func line_text():
 var a=s.allies()
 match s.id:
  "debt":
   if s.bai_exposed():return "我当着周晚晴的面撕下“白医生”的面具，病历上的签名白瑾再也抵赖不掉。随后签下卖房协议，七十二万一次性还清。"
   if s.debt_paid():return "笔尖落在卖房协议上，云景公馆 1402 易主。七十二万还清，周晚晴把欠条推到我面前，撕成两半。"
  "move":
   if s.debt_paid():return "纸箱里是全家仅剩的东西。旧房那边陈凯的庆功宴闹到深夜——照片里，一身红衣的顾青岚坐在他肩上，替我挡下了白瑾的第一波反噬。"
  "gu":
   if s.gu_told():return "我握着电话告诉知夏：那天是我不在病房，她去上学没有错。听筒那头，哭笑声慢慢平了下来。"
   if s.call_avoided():return "我挂断了电话，把那句质问留在黑屏里。耳膜一阵嗡鸣——有些话躲过去，也会在终局被讨回来。"
  "whisper":
   if s.call_avoided():return "卧室传来落锁声。23:59，手机黑屏里的纸箱变成一把把空椅，第十席在玻璃深处亮起。"
   if "林微" in a:return "林微轻轻躺在地铺另一侧。我替她盖好被角。黑暗里，她低声说：“不是他……”"
   return "卧室传来落锁声。23:59，手机黑屏里的纸箱变成一把把空椅。"
  "ward":
   if not "cat" in s.f:return "她看完诊断书，把它塞进枕头下面。“我不会告诉她们。”"
  "rack":
   if s.shen_confronted():return "我当众点破货架的机关。沈曼的脸色沉下去——从这一刻起，她再没打算替我留任何余地。"
   if s.extorted():return "我压低声音开价。她盯着我，像在重新给一个人定价。"
   if s.shen_discreet():return "我拦住要冲进来的苏棠，替沈曼圆了场。她隔着人群看了我一眼，第一次没有算计。"
  "truck":
   if s.su_tang_saved():return "我把她推向路边，后背撞上车门。手机摔在柏油路上，屏幕碎成蛛网——她没有看手机，只盯着我的伤口。"
  "team":
   if s.all_group():return "我让全组一起上车，苏棠抱着画稿坐最前排。沈曼从后视镜里看了我一眼，没说话——避嫌让她暂时站不到我这边。"
   if s.su_only():return "我只带苏棠去。沈曼留在公司，玻璃门在她身后合上——她没有追出来。"
  "collar":
   if s.white_cracked():return "我抓起手镜抵住她。“拿走这张脸，你也只是普通人。”皮囊下，一条极细的血线从眼角爬开。"
  "listen":
   if s.demo_taken():
    return "耳机里只有试听小样的沙沙声。苏棠画了门，沈曼把旧照片收回口袋。作品停在 3/4。"
   var t="苏棠交还了眼镜盒。" if "苏棠" in a else "苏棠关上画册。"
   return t+("沈曼递来垫资合同：“没赚回来，就好好活着慢慢还。”" if "沈曼" in a else "沈曼收起创业旧照，只递来一张纸巾。")+"血从鼻尖落下。"
  "flyer":
   if s.photo_protected():return "我把照片从泥水里捡起来，护在怀里。传单落满肩头，那三个字被我揉成一团。"
  "saw":
   if s.ji_escaped():return "我把手机反扣在桌上，躲到沈曼身后。隐身小号那句未读像一根刺——她已经看见我了。"
   if s.ji_replied():return "我回了一句“我过去找你”。三秒后她撤回消息，只剩会议室门外越来越近的电锯声。"
  "film":
   if s.film_saved():return "成片存盘，进度 3/4。倒放画面里，第十席那只手与我腕上的旧伤贴在同一寸皮肤上。"
  "ji":
   if s.ji_amends():return "我把凭证推回去，在赔偿承诺上签了字。她卸下妆，用本名签收——这一次，她没有看镜头。"
   if s.ji_escaped():return "我转身跑了。身后电锯没有追上来，却在我心里一直响到终局那一夜。"
   if s.ji_replied():return "她听见我回过那句消息，冷笑一声：“原来你还记得。”"
  "class":
   if "evidence" in s.f:return "复查通过了。许老师把教案翻到画满窗户的那一页：“知夏以前总说，总得有人能出去。”"
   if s.school_help():return "没有平反通知，许老师仍把霸凌记录递给我：“我爸的事以后再说，知夏的事不能再等。”"
  "wings":
   if s.lin_call():return "“我手上有油，你帮我接一下。”她把锅铲交给我，接起电话时肩膀慢慢松下来——记者在表扬我协助破案。她把修好的全家福摆回桌上，给我留了一把椅子。"
   return "我自己接起电话。她站在灶台前，始终没有回头。"
  "seal":
   if s.mirrors_sealed():return "五处反光面已经盖严，计数停在 5/5。楼上的钟敲了一声，黑水从门缝里退了回去。"
  "studio":
   if s.mirrors_sealed():return "“五面都盖上了？那它已经认得你了。”她用沾血的闹钟砸碎画室里第六面镜子。"
  "plan":
   if s.dungeon_broken():return "我合上图纸，当面告诉她：这间没有门的房间，我不会进去。她的笔停住了。"
  "night":
   if s.promise_made():return "“永远。”我说出口的瞬间，安全门开了——门外的夜色却比屋里更冷。"
   if s.line_b_night():return "“只谈作品。”我隔着门说完，灯一点点亮回来。她没有靠近，但也没有离开。"
  "stay":
   if s.shen_man_passed():return "我鞠了一躬。她没有挽留，只低声说了句白瑾的旧事——那是我第一次看见她像个普通人。"
  "usb":
   if s.evidence_found():return "她在路灯下接过 U 盘，把伞塞回我手里：“你女儿还在等你。”雨点落在她肩上。"
  "pink":
   if s.obsession_critical():return "咖啡的苦味在舌尖散不开。屏幕里的铅笔线，又比我的心跳快了半拍——有什么正在逼近。"
 return s.node.line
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
  "title":return (["继续游戏"] if saved else [])+["新的轮回","死亡画册","设置与操作","退出游戏"]
  "pause":return ["继续","回到某日","死亡画册","设置与操作","返回标题"]
  "days":
   var d=[]
   for i in range(1,s.day+1):d.append("第 %d 日"%i)
   return d+["取消"]
  "settings":return ["操作辅助    "+("开启" if s.meta.assist else "关闭"),"减弱动态    "+("开启" if s.meta.still else "关闭"),"静音    "+("开启" if s.meta.quiet else "关闭"),"返回"]
  "confirm":return ["取消","确认重新开始"]
  "end":return ["重试检查点","回到某日","返回标题"] if s.result<28 else ["回到某日","返回标题"]
 return []
var return_to="title"
func handle_menu(i):
 var label=menu()[i]
 pick=0
 sound.play()
 match label:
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
func _input(e):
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
     elif idx<menu().size():handle_menu(idx)
     return
  return
 if not e is InputEventKey or e.echo:return
 var k=e.keycode
 if k==KEY_SPACE:held=e.pressed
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
   if k in [KEY_A,KEY_LEFT]:meter-=5
   if k in [KEY_D,KEY_RIGHT]:meter+=5
   meter=clampf(meter,0,100)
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
 AudioServer.set_bus_mute(0,s.meta.quiet)
 art.clock=clock if not s.meta.still else floor(clock*4)/4.
 art.walking=false
 if screen in ["walk","action","talk"]:
  elapsed+=delta
  if screen=="walk" or (screen=="action" and s.node.mode in ["seal","rush"]):walk(delta)
  if screen=="action":update_action(delta)
  cam=clampf(hero-940,0,732)
  art.position.x=-cam
  art.lens=cam
  art.hero=hero
  if s.node.mode=="drag" and screen=="action":
   art.npc=int(hero-216)
  if s.node.mode in ["hold","peek"] and screen=="talk":art.mode=s.node.mode
 art.queue_redraw()
 hud.queue_redraw()
func walk(dt):
 var direction=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
 slow-=dt
 freeze-=dt
 if direction and freeze<=0:
  art.walking=true
  art.face=direction
  var speed=555 if Input.is_key_pressed(KEY_SHIFT) or screen=="action" else 337
  hero=clampf(hero+direction*speed*dt,206,2490)
  var prev=int(art.motion/PI)
  art.motion+=dt*speed*.025
  if int(art.motion/PI)!=prev:sound.play("step")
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
    sound.play("death")
 if abs(hero-goal)<120 and Input.is_key_pressed(KEY_E) and freeze<=0:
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
   meter=clampf(meter+dt*45*(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))),0,100)
   if abs(meter-72)<10:press+=dt
   else:press=0
   if press>3:advance()
  "hold":
   if "silent" in s.f:
    if remaining<=0:die(1)
    return
   if held:count=1
   if int(elapsed/2)>beat:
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
  "thank","guard","truck":
   if remaining<=0:advance(1)
  _:
   if remaining<=0 and m in FAIL:die(FAIL[m])
func rect(x,y,w,h,c):
 hud.draw_rect(Rect2(x,y,w,h),c)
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
 rect(x,y,w,h,Color("743331") if on else Color("14202af5"))
 rect(x,y,5,h,GOLD if on else Color("3c4951"))
 text_at(label,x+25,y+h*.69,28 if label.length()<29 else 24,PAPER,w-32)
func logo():
 rect(0,0,1920,1080,Color("09091447"))
 for j in 30:rect(0,0,1070-j*32,1080,Color(INK2,.12))
 text_at("D E A D L Y    D A T E S    /    0 7",136,161,26,GOLD)
 text_at("七日情债",116,341,148)
 rect(130,378,88,4,RED)
 text_at("27 种 完 美 死 法",249,397,34,RED)
 text_at("↑ ↓   选择     /     ENTER   确认",133,1004,22,GREY)
const INK2=Color("040810")
func paint():
 hit={}
 if screen=="title":
  logo()
  var items=menu()
  for i in items.size():btn(i,items[i],133,516+i*79,448,61,i==pick)
 elif screen=="end":paint_result()
 elif screen=="gallery":paint_gallery()
 elif screen=="phone":paint_phone()
 elif screen in ["days","pause","settings","confirm"]:
  rect(0,0,1920,1080,VEIL)
  text_at({"days":"回溯  /  此后的本轮进度将撤销","pause":"暂停","settings":"设置与操作","confirm":"覆盖当前轮回？永久画册会保留。"}[screen],217,194,48)
  var items=menu()
  for i in items.size():btn(i,items[i],219,265+i*85,548,68,i==pick)
  if screen=="settings":
   para("A / D 或方向键　左右移动\nShift　快走　　　长按 E　调查\nW 或回车　快速进入互动\n方向键选择，空格或回车确认\nP　手机　　　　Esc　暂停 / 返回\n\n操作辅助延长下一次限时窗口，拍门可按住空格。\n减弱动态降低环境动画频率。",892,302,800,30)
  if screen=="pause":
   para("第 %d 日　·　%s\n\n已和解　%d / 6\n%s\n\n作品　%d / 4　　侵蚀　%d\n执念　%d　　画稿　%d / 27"%[s.day,s.node.room,s.allies().size(),"　".join(s.allies()),progress(),s.corruption(),s.obsession(),s.meta.cards.size()],894,302,809,32)
 else:
  var n=s.node
  rect(0,0,1920,109,Color("050910dd"))
  text_at("DAY   0%d"%s.day,71,69,34,GOLD)
  text_at(n.room,279,69,34)
  text_at("机能  %d     /     画稿  %02d     /     ESC  暂停"%[[100,88,74,60,45,30,15][s.day-1],s.meta.cards.size()],1260,65,26,GREY)
  if screen=="talk":
   rect(0,694,1920,386,VEIL)
   rect(94,730,7,40,RED)
   text_at(n.who,125,766,34,GOLD)
   para(line_text(),105,827,820,32)
   var labels=n.edges if n.mode=="" else [["进入操作   /   E"]]
   for i in labels.size():btn(i,labels[i][0],1000,754+i*88,838,69,pick==i)
   text_at(help_text(),105,1042,22,GOLD)
  elif screen=="action":paint_action()
  else:
   objective(n.x,n.item)
   text_at("A / D   移动       SHIFT   快走       长按 E   调查       P   手机",70,1029,25,GREY)
 if notice>0:
  rect(510,130,900,70,VEIL)
  text_at(message,510,176,28,GOLD,900,true)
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
 rect(a-216,325,432*minf(press/.8,1),5,RED)
 hud.draw_line(Vector2(a,335),Vector2(a,400),GOLD,2)
 hud.draw_circle(Vector2(a,406),6,GOLD)
func paint_action():
 var m=s.node.mode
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
   if press>.4+j*.55:text_at("0414"[j],1297,372+j*90,48,DARK,152,true)
  rect(meter*18,230,5,536,PAPER)
  tip="A / D 移动视线，将白线停在屏幕内三秒"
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
  tip="A / D 移动白色标记与金色对齐   ·   E 锁定    %d / %d%s"%[count,4 if m=="mix" else 1,"   ·   错拍保留重试" if m=="mix" else ""]
 elif m=="voices":tip=voices()[count]+"    [E]"
 elif m=="soul":
  text_at("→" if count%2==0 else "←",600,546,145,RED,720,true)
  tip="按镜像的反方向键   /   抵抗夺舍    %d / 3"%count
 rect(0,883,1920,197,VEIL)
 text_at(tip,55,976,30,PAPER,1810,true)
 if remaining>0:
  var total=window_time() if m=="soul" else LIMIT.get(m,1)*(1.5 if s.meta.assist else 1.)
  rect(265,1011,1390*clampf(remaining/total,0,1),6,RED)
  text_at("%.1f"%remaining,1690,1023,24,GOLD)
func paint_phone():
 rect(0,0,1920,1080,Color("03040bd9"))
 rect(378,78,1164,918,Color("16232d"))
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

