extends Node2D
# ---------------------------------------------------------------------------
# 程序化美术：全部由代码绘制，无外部贴图依赖。
# 设计目标：细腻的角色立绘（渐变明暗、五官、发丝、布料褶皱、呼吸与眨眼）
# 与分层氛围场景（景深楼群、体积光、粒子、雨雾、房间专属陈设）。
# 对外接口（room/who/hero/npc/mode/person()/mirror()/_draw()）保持不变，
# 以免触碰 core/game.gd 的流程与 tests/ 的状态机断言。
# ---------------------------------------------------------------------------
const INK=Color("080e17")
const BLOOD=Color("b63637")
const SKIN=Color("e6bc9c")
const GOLD=Color("d5ae72")
const PAPER=Color("f0e6d1")
# 角色主色与「发色 / 瞳色 / 配饰」身份表，保证剪影与配色各异。
const CHAR={
 "林微":  {"c":"a85b45","hair":"2a2320","eye":"5c3b2e","acc":"apron"},
 "苏棠":  {"c":"697f8d","hair":"202833","eye":"3f6f86","acc":"glass"},
 "沈曼":  {"c":"623951","hair":"241822","eye":"6d4666","acc":"bun"},
 "夏小满":{"c":"c89a43","hair":"3a2c22","eye":"7a5a2c","acc":"pony"},
 "知夏":  {"c":"3e5566","hair":"1b2530","eye":"41606f","acc":"bob"},
 "安安":  {"c":"c0807a","hair":"33251f","eye":"5a4038","acc":"kid"},
 "许清欢":{"c":"697451","hair":"26301f","eye":"5a6b3d","acc":"glass"},
 "纪绯":  {"c":"8e2029","hair":"1a1016","eye":"b0364a","acc":"long"},
 "白瑾":  {"c":"c1babc","hair":"b9b2ad","eye":"6a7b88","acc":"pale"},
 "周晚晴":{"c":"564c56","hair":"37323a","eye":"6a5d68","acc":"shawl"},
 "裂面怨影":{"c":"231721","hair":"120b11","eye":"b63637","acc":"crack"},
 "陆沉":  {"c":"354454","hair":"171c26","eye":"4a6472","acc":"suit"},
}
var room=""
var who=""
var hero=0.0
var npc=0
var clock=0.0
var walking=false
var face=1
var motion=0.0
var still=false
var mode=""
var obj=""
var phase=0.0
var covers=[]
var subtitle=""
var font
var hue=Color("446377")
var lens=0.0
var talkMode=false
# ---- AI 插画纹理（懒加载 + 缓存），替换原程序化美术 ----
const PORTRAIT={
 "林微":"res://art/portraits/linwei.png",
 "苏棠":"res://art/portraits/sutang.png",
 "沈曼":"res://art/portraits/shenman.png",
 "夏小满":"res://art/portraits/xiaoman.png",
 "知夏":"res://art/portraits/zhixia.png",
 "安安":"res://art/portraits/anan.png",
 "许清欢":"res://art/portraits/xuqinghuan.png",
 "纪绯":"res://art/portraits/jifei.png",
 "白瑾":"res://art/portraits/baijin.png",
 "周晚晴":"res://art/portraits/zhouwanqing.png",
 "裂面怨影":"res://art/portraits/wraith.png",
 "陆沉":"res://art/portraits/luchen.png",
}
const BG={
 "家":"res://art/bg/rental.png",
 "旅馆":"res://art/bg/hotel.png",
 "街":"res://art/bg/school.png",
 "伊甸":"res://art/bg/eden.png",
 "录音":"res://art/bg/studio.png",
 "餐桌":"res://art/bg/banquet.png",
 "公司":"res://art/bg/office.png",
 "长廊":"res://art/bg/corridor.png",
}
var _tex={}
func tex(path):
 if not _tex.has(path):_tex[path]=load(path)
 return _tex[path]
func portrait(name_):return tex(PORTRAIT.get(name_,"res://art/portraits/luchen.png"))
func bg_texture():
 var key="家"
 if "旅馆" in room or "旅店" in room:key="旅馆"
 elif "校园" in room or "街口" in room or "巷" in room or "斑马" in room or "天桥" in room or "雨夜" in room:key="街"
 elif "伊甸美学" in room or "豪宅" in room or "急诊" in room:key="伊甸"
 elif "录音" in room or "清吧" in room:key="录音"
 elif "红玫瑰" in room:key="餐桌"
 elif "异化" in room or "电梯" in room:key="长廊"
 elif "星渊" in room or "大堂" in room or "食堂" in room or "杂物" in room:key="公司"
 return tex(BG[key])
# ---- 低层绘制（可指定画布，便于在 hud 上画半身立绘） ----
func rc(cv,x,y,w,h,c): cv.draw_rect(Rect2(x,y,w,h),c)
func ln(cv,x,y,a,b,c,w=2): cv.draw_line(Vector2(x,y),Vector2(a,b),c,w,true)
func pg(cv,points,c):
 var vs=PackedVector2Array()
 for i in range(0,points.size(),2): vs.append(Vector2(points[i],points[i+1]))
 cv.draw_colored_polygon(vs,c)
func disc(cv,x,y,r,c): cv.draw_circle(Vector2(x,y),r,c,true,-1,true)
func arc(cv,x,y,r,a,b,c,w=2): cv.draw_arc(Vector2(x,y),r,a,b,32,c,w,true)
func glow(cv,x,y,r,c):
 for i in range(16,0,-1): disc(cv,x,y,r*i/16.0,Color(c.r,c.g,c.b,0.016))
# 保留原接口名，内部转调通用实现
func box(x,y,w,h,c): rc(self,x,y,w,h,c)
func l(x,y,a,b,c,w=2): ln(self,x,y,a,b,c,w)
func poly(points,c): pg(self,points,c)
func dot(x,y,r,c): disc(self,x,y,r,c)
# 竖直渐变（多段矩形模拟，带轻微色阶抖动减少色带）
func grad(x,y,w,h,top,bottom,steps=12):
 var seg=h/float(steps)
 for i in range(steps):
  var t=float(i)/maxf(1,steps-1)
  rc(self,x,y+i*seg,w,seg+1,top.lerp(bottom,t))
# 柔和椭圆阴影
func shadow(x,y,rx,ry,c):
 var pts=[]
 for i in range(20):
  var a=TAU*i/20.0
  pts.append(x+cos(a)*rx); pts.append(y+sin(a)*ry)
 pg(self,pts,c)
# ---------------------------------------------------------------------------
# 镜面：封镜机制的可视对象，closed 表示已盖黑布。
# ---------------------------------------------------------------------------
func mirror(x,y,w,h,closed=false):
 box(x-10,y-10,w+20,h+20,Color("4a3b33"))
 box(x-5,y-5,w+10,h+10,Color("6d5a4c"))
 box(x,y,w,h,INK if closed else hue.lightened(.25))
 if closed:
  for i in range(7):
   var bx=x+w*i/7.0
   l(bx,y,bx+18,y+h,Color("1c242e"),9)
   l(bx+4,y,bx+22,y+h,Color("2a3540"),2)
  l(x,y+6,x+w,y+6,Color("8a725f"),2)
 else:
  # 斜向高光 + 镜中黑影（随时间或房间异化浮现）
  poly([x+8,y+h*.62,x+w*.86,y+8,x+w*.98,y+8,x+w*.98,y+h*.3,x+8,y+h*.86],Color(1,1,1,.10))
  poly([x+12,y+h-8,x+w-12,y+h-8,x+w*.72,y+h*.24,x+w*.3,y+h*.24],Color(1,1,1,.05))
  if sin(clock*.7+x)>.48 or "异化" in room:
   dot(x+w*.52,y+h*.4,w*.2,Color("05070b",.92))
   poly([x+w*.5,y+h*.42,x+w*.12,y+h,x+w*.88,y+h],INK)
   l(x+w*.46,y+h*.39,x+w*.63,y+h*.41,BLOOD,3)
  arc(self,x+w*.5,y+h*.5,6,0,TAU,Color("ffffff22"),2)
# ---------------------------------------------------------------------------
# 面部：局部坐标系以头中心为原点，dir/scale 由外层 transform 处理。
# ---------------------------------------------------------------------------
func head(cv,name_,blink=0.0):
 var info=CHAR.get(name_,{"c":"354454","hair":"171c26","eye":"4a6472","acc":"suit"})
 var hair=Color(info.hair)
 var iris=Color(info.eye)
 var skin=SKIN if name_!="裂面怨影" else Color("65545c")
 var acc=info.acc
 # 后发（长发角色更蓬松）
 if acc in ["long","pony","shawl"]:
  pg(cv,[-48,-30,-40,-58,0,-66,42,-56,50,-24,44,40,30,58,-34,58,-50,36],hair.darkened(.2))
 elif acc!="kid":
  pg(cv,[-46,-26,-36,-56,2,-62,40,-52,48,-20,42,26,-42,26],hair.darkened(.2))
 # 耳朵
 disc(cv,-42,4,9,skin.darkened(.12)); disc(cv,42,4,9,skin.darkened(.12))
 # 脸型（下颌收窄）
 pg(cv,[-40,-40,-30,-54,0,-58,30,-54,40,-40,40,-2,30,34,10,48,-10,48,-30,34,-40,-2],skin)
 # 侧面明暗
 pg(cv,[20,-54,40,-40,40,-2,30,34,10,48,6,48,18,20,24,-24],Color(0,0,0,.16))
 pg(cv,[-40,-40,-34,-50,-28,-48,-30,30,-40,6],Color(1,1,1,.05))
 # 腮红
 disc(cv,-26,20,9,Color("d98a78",.22)); disc(cv,26,20,9,Color("d98a78",.22))
 # 眼睛（眨眼时收成一条线）
 for sgn in [-1,1]:
  var ex=17*sgn
  if blink>.5:
   ln(cv,ex-11,-6,ex+11,-6,Color("2a2020"),3)
   ln(cv,ex-11,-6,ex+11,-8,Color("ffffff55"),1)
  else:
   pg(cv,[ex-12,-8,ex+12,-8,ex+9,3,ex-9,3],Color("f4ece2"))
   disc(cv,ex+2*sgn,-3,7,iris)
   disc(cv,ex+2*sgn,-3,3.4,Color("0c0e14"))
   disc(cv,ex-1,-6,2.2,Color.WHITE)
   ln(cv,ex-12,-9,ex+12,-9,Color("241c1c"),3)
   ln(cv,ex-13*sgn,-11,ex+3*sgn,-12,Color(info.hair),5)
 # 鼻影与嘴唇
 ln(cv,-2,2,-5,14,Color(0,0,0,.14),2)
 pg(cv,[-7,25,7,25,3,30,-3,30],Color("a8564f"))
 ln(cv,-6,25,6,25,Color("6f3634"),1)
 # 刘海 / 发型
 match acc:
  "long":
   pg(cv,[-46,-34,-38,-58,-6,-64,30,-58,46,-36,42,-18,20,-30,4,-14,-16,-30,-42,-16],hair)
   for j in 5: ln(cv,-40+j*16,-46,-30+j*15,-22,hair.lightened(.12),2)
  "pony":
   pg(cv,[-44,-32,-34,-56,4,-62,40,-50,46,-28,30,-24,10,-34,-18,-26,-44,-18],hair)
   pg(cv,[38,-46,64,-40,70,-6,52,10,44,-18],hair.darkened(.08))
  "bob":
   pg(cv,[-46,-30,-36,-58,4,-62,42,-52,48,-24,46,18,32,18,30,-26,-28,-26,-30,18,-46,18],hair)
  "glass":
   pg(cv,[-46,-28,-34,-56,6,-60,44,-48,48,-24,34,-20,16,-30,-8,-18,-30,-26,-48,-16],hair)
   # 圆框眼镜
   arc(cv,-17,-3,13,0,TAU,Color("1d2730"),2.5)
   arc(cv,17,-3,13,0,TAU,Color("1d2730"),2.5)
   ln(cv,-4,-4,4,-4,Color("1d2730"),2)
   ln(cv,-30,-6,-44,-9,Color("1d2730"),2)
  "bun":
   pg(cv,[-44,-30,-32,-56,6,-62,42,-50,46,-22,26,-22,6,-32,-22,-22,-46,-16],hair)
   disc(cv,4,-62,17,hair.lightened(.06))
   ln(cv,-18,-52,18,-52,Color("c8a86a"),3)
  "pale":
   pg(cv,[-48,-34,-36,-60,4,-64,42,-54,50,-26,34,-18,10,-30,-18,-20,-48,-14],hair)
   for j in 4: ln(cv,-38+j*20,-52,-30+j*20,-16,hair.lightened(.3),2)
  "kid":
   pg(cv,[-42,-26,-32,-50,2,-56,36,-48,44,-22,30,-16,0,-26,-30,-16,-44,-14],hair)
   disc(cv,-36,-40,10,hair); disc(cv,36,-40,10,hair)
  "shawl":
   pg(cv,[-46,-30,-36,-56,4,-62,42,-52,48,-20,40,10,20,2,0,-22,-24,2,-46,12],hair)
  "crack":
   pg(cv,[-48,-36,-38,-60,2,-66,42,-56,50,-20,42,30,-42,30],hair)
   ln(cv,-30,-50,-8,-6,BLOOD,2); ln(cv,6,-56,18,-14,BLOOD,2); ln(cv,26,-40,14,4,BLOOD,2)
  _:
   pg(cv,[-44,-30,-34,-56,4,-62,42,-50,48,-22,34,-20,8,-30,-20,-20,-46,-16],hair)
   for j in 4: ln(cv,-34+j*17,-48,-24+j*17,-24,hair.lightened(.14),2)
 # 轮廓光
 arc(cv,0,-6,52,-1.1,-.5,Color(GOLD.r,GOLD.g,GOLD.b,.35),2)
 if name_=="纪绯":
  ln(cv,-40,30,40,30,BLOOD,5)
# ---------------------------------------------------------------------------
# 身体：局部坐标原点在两脚之间，向上为负 y。
# ---------------------------------------------------------------------------
func body(cv,name_,s=0.0,knife=0.0,pos=Vector2.ZERO,sc=Vector2.ONE):
 cv.draw_set_transform(pos,0,sc)
 var info=CHAR.get(name_,{"c":"354454","hair":"171c26","eye":"4a6472","acc":"suit"})
 var c=Color(info.c)
 var acc=info.acc
 var swing=sin(s)*36 if s else 0.
 var bob=abs(sin(s))*4
 # 落地阴影（跟随身体轻微缩放）
 shadow(0,-2,64,11,Color(0,0,0,.34))
 # 双腿
 for j in [-1,1]:
  var dx=j*(18+swing)
  var shoe=-maxf(0.,j*swing*.45)
  # 裤腿明暗
  pg(cv,[j*16-13,-196,dx-14,-92,dx+14,-92,j*16+13,-196],c.darkened(.42))
  pg(cv,[j*16-13,-196,dx-14,-92,dx-2,-92,j*16-2,-196],c.darkened(.24))
  ln(cv,j*16+9,-192,dx+10,-96,c.darkened(.56),2)
  # 鞋
  pg(cv,[dx-16,-20+shoe,dx+28,-12+shoe,dx+34,shoe,dx-18,shoe],Color("14161d"))
  ln(cv,dx-14,-18+shoe,dx+26,-10+shoe,c.lightened(.18),2)
 # 躯干
 pg(cv,[-46,-330+bob,46,-330+bob,60,-196,54,-182,-54,-182,-60,-196],c)
 pg(cv,[-46,-330+bob,46,-330+bob,50,-196,6,-196,2,-330],c.lightened(.10))
 pg(cv,[2,-330+bob,46,-330+bob,50,-196,6,-196],c.darkened(.16))
 # 衣领与纽扣
 pg(cv,[-18,-326+bob,0,-306+bob,18,-326+bob,10,-286+bob,-10,-286+bob],PAPER.darkened(.08))
 for j in 4: disc(cv,0,-266+bob+j*22,2.6,Color("d9c9a6",.8))
 # 服饰身份
 match acc:
  "apron":
   pg(cv,[-38,-250,38,-250,46,-184,-46,-184],Color("d8c8ad"))
   ln(cv,-30,-238,30,-238,Color("b6a488"),2)
   ln(cv,-30,-238,0,-214,Color("b6a488"),2); ln(cv,30,-238,0,-214,Color("b6a488"),2)
  "suit":
   pg(cv,[-46,-326,0,-300,-8,-192,-54,-182],c.darkened(.3))
   pg(cv,[46,-326,0,-300,8,-192,54,-182],c.darkened(.3))
   pg(cv,[-6,-300,8,-300,4,-228,-4,-228],Color("8e2e34"))
  "glass":
   pg(cv,[-50,-322,-18,-330,-24,-190,-56,-186],c.darkened(.22))
   ln(cv,30,-320,26,-196,PAPER.darkened(.2),2)
  "bun":
   pg(cv,[-46,-326,0,-296,46,-326,52,-190,-52,-190],c.darkened(.2))
   disc(cv,0,-238,5,Color("c8a86a"))
  "pony":
   pg(cv,[-46,-324,46,-324,54,-190,-54,-190],c.lightened(.06))
   ln(cv,-40,-312,40,-312,Color("e8d9a8"),3)
  "shawl":
   pg(cv,[-50,-322,50,-322,58,-224,-58,-224],Color("b9aeb6"))
   for j in 6: ln(cv,-48+j*18,-316,-52+j*20,-228,Color("8f8590"),2)
  "kid":
   pg(cv,[-42,-320,42,-320,48,-196,-48,-196],c.lightened(.08))
   pg(cv,[-20,-320,20,-320,16,-292,-16,-292],Color("e7ddc8"))
  "long","pale":
   pg(cv,[-48,-326,48,-326,54,-186,-54,-186],c.darkened(.12))
   for j in 7: ln(cv,-42+j*14,-318,-46+j*15,-196,c.lightened(.1),2)
  _:
   pg(cv,[-48,-326,48,-326,54,-188,-54,-188],c.darkened(.1))
 # 手臂（持刀时抬起）
 var elbow=Vector2(-44,-252)
 var hand=Vector2(-8-s*.5,-172)
 if knife>0:
  elbow=Vector2(28,-330); hand=Vector2(104,-300-knife*140)
 ln(cv,-38,-314,elbow.x,elbow.y,c.lightened(.06),30)
 ln(cv,elbow.x,elbow.y,hand.x,hand.y,c,24)
 ln(cv,elbow.x+8,elbow.y,hand.x+8,hand.y,c.darkened(.2),3)
 disc(cv,hand.x,hand.y,12,skinShade(name_))
 if knife>0:
  rc(cv,hand.x+8,hand.y-40,10,66,Color("12161c"))
  pg(cv,[hand.x+8,hand.y+6,hand.x+40,hand.y+8,hand.x+14,hand.y+126],Color("cfe2e8"))
  ln(cv,hand.x+14,hand.y+124,hand.x+39,hand.y+9,Color.WHITE,3)
 # 颈部
 rc(cv,-15,-350+bob,30,28,skinShade(name_).darkened(.12))
 # 头部（独立 transform）
 cv.draw_set_transform(pos+Vector2(0,-356+bob)*sc,0,sc)
 head(cv,name_,blinkVal(name_))
 cv.draw_set_transform(Vector2.ZERO)
func skinShade(name_):
 return SKIN if name_!="裂面怨影" else Color("65545c")
func blinkVal(name_):
 var seed=0.0
 for i in name_.length():seed+=name_.unicode_at(i)*0.7
 var cyc=fmod(clock*0.5+seed,4.2)
 return 1.0 if cyc<0.14 else 0.0
# 完整人物：用 AI 插画立绘，脚底对齐 y，dir 控制水平翻转。保持原签名。
func person(x,y,name_,dir,scale_,step=0.,knife=0.):
 var t=portrait(name_)
 if t==null:return
 var src=Rect2(0,0,t.get_width(),t.get_height()-70)
 var h=440.0*scale_
 var w=h*(src.size.x/src.size.y)
 draw_set_transform(Vector2(x,y+40),0,Vector2(dir,1))
 draw_texture_rect_region(t,Rect2(-w/2,-h,w,h),src)
 draw_set_transform(Vector2.ZERO)
# 裸立绘：以当前 transform 原点为中心绘制，供标题/结局等自定义布局调用。
func bust_raw(cv,name_):
 var t=portrait(name_)
 if t==null:return
 var src=Rect2(0,0,t.get_width(),t.get_height()-70)
 var h=1000.0
 var w=h*(src.size.x/src.size.y)
 cv.draw_texture_rect_region(t,Rect2(-w/2,-h/2,w,h),src)
# 半身立绘：画在 hud（屏幕坐标）左侧固定区域，供对话界面调用。
func bust(cv,name_,x,y,scale_=1.0):
 var t=portrait(name_)
 if t==null:return
 var src=Rect2(0,0,t.get_width(),t.get_height()-70)
 var h=930.0
 var w=h*(src.size.x/src.size.y)
 cv.draw_texture_rect_region(t,Rect2(370-w/2,150,w,h),src)
# ---------------------------------------------------------------------------
# 场景：分层景深 + 房间专属陈设 + 体积光/粒子。
# ---------------------------------------------------------------------------
func draw_bg():
 var t=bg_texture()
 if t==null:return
 var src=Rect2(0,0,t.get_width(),t.get_height()-70)
 draw_texture_rect_region(t,Rect2(-120,-280,3000,1450),src)
 draw_rect(Rect2(-600,-300,4400,1700),Color("05070c",.36))
func _draw():
 draw_bg()
 var outdoors="街" in room or "口" in room or "巷" in room or "斑马" in room or "校园" in room or "网吧" in room or "旅馆" in room or "出租" in room
 var red="异化" in room or "红玫瑰" in room
 # 货车 QTE（机制保留）
 if mode in ["truck","dodge"]:
  var tx=2700-phase*1140
  box(tx,592,790,193,Color("080b10"))
  box(tx+130,490,465,109,Color("080b10"))
  box(tx+143,507,161,79,hue)
  for k in 4:box(tx+322+k*66,514,54,64,Color("d8c7a0",.5))
  dot(tx+138,782,67,Color("080b10"))
  glow(self,tx,680,200,SKIN)
 # 雨（氛围保留）
 if "雨" in room or "暴雨" in room:
  for j in 180:
   var rx=fmod(j*137.2+clock*68,2900)
   var ry=fmod(j*761.1+clock*711,914)
   l(rx,ry,rx+4,ry+30,Color("badbea",.20))
 # 镜面封印机制（仅非对话页显示；对话页用纯净插画背景）
 if not talkMode:
  if "电梯" in room:
   for j in 3:mirror(590+j*424,174,387,643)
  elif "杂物" in room or "档案" in room:
   mirror(1730,263,310,568)
  elif red and "红玫瑰" in room:
   mirror(2240,197,291,485)
  elif "主卧" in room:
   mirror(1650,264,244,545)
  elif "旅馆" in room:
   mirror(1780,250,260,540)
  elif "清吧" in room:
   mirror(1720,250,280,520)
  elif not outdoors:
   mirror(331,243,218,565,0 in covers)
   mirror(1151,361,302,198,2 in covers)
   mirror(1660,287,197,483,3 in covers)
   mirror(2104,298,247,468,4 in covers)
   box(632,589,466,181,Color("413039"))
   box(611,681,512,128,Color("614451"))
   box(704,757,346,19,Color("7e9693") if not 1 in covers else Color("080e17"))
 # 前景暗角
 for j in 4:
  var fx=j*983-170-lens*.18
  box(fx,0,59,1100,Color(INK.r,INK.g,INK.b,.72))
 # 人物（对话页立绘已占据画面，跳过场景小人避免透出剪影）
 if not talkMode:
  if who in CHAR and who!="陆沉":
   person(npc+148,838,who,-1,.66 if who=="安安" else 1.,0.,.51+.49*sin(clock*3.14) if mode=="hold" else 0.)
  if mode in ["drag","hold","peek","thank"]:
   draw_set_transform(Vector2(hero-131,647),PI/2,Vector2(1,1))
   box(-51,-404,96,412,Color("293444"))
   box(-47,-404,20,412,Color("35465a"))
   dot(0,-417,46,SKIN)
   box(-47,-467,60,81,Color("111722"))
   draw_set_transform(Vector2.ZERO)
  else:
   person(hero,844,"陆沉",face,1.,motion if walking else 0.)
 # 画面边缘晕影
 for j in 6:
  var a=Color(0,0,0,.05)
  box(-600,-300+j*20,4400,20,Color(0,0,0,.05))
  box(-600,1040-j*20,4400,20,Color(0,0,0,.05))
