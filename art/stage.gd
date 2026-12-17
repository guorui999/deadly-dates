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
# 完整人物：供场景调用（保持原签名）
func person(x,y,name_,dir,scale_,step=0.,knife=0.):
 body(self,name_,step,knife,Vector2(x,y),Vector2(dir*scale_,scale_))
# 半身立绘：供对话界面调用，cv 指定画布（hud），scale 放大。
func bust(cv,name_,x,y,scale_=1.0):
 var info=CHAR.get(name_,{"c":"354454","hair":"171c26","eye":"4a6472","acc":"suit"})
 var c=Color(info.c)
 var pos=Vector2(x,y)
 var sc=Vector2(scale_,scale_)
 cv.draw_set_transform(pos,0,sc)
 var bob=sin(clock*1.6)*3
 # 肩部与外套
 pg(cv,[-150,224+bob,150,224+bob,120,80+bob,58,40+bob,-58,40+bob,-120,80+bob],c.darkened(.18))
 pg(cv,[-58,40+bob,58,40+bob,44,150+bob,-44,150+bob],c.lightened(.08))
 pg(cv,[-150,224+bob,-58,40+bob,-44,150+bob,-96,224+bob],c.darkened(.3))
 pg(cv,[150,224+bob,58,40+bob,44,150+bob,96,224+bob],c.darkened(.26))
 pg(cv,[-20,44+bob,0,70+bob,20,44+bob,12,20+bob,-12,20+bob],PAPER.darkened(.06))
 pg(cv,[-6,70+bob,8,70+bob,4,164+bob,-4,164+bob],Color("8e2e34"))
 if info.acc=="apron":
  pg(cv,[-92,120+bob,92,120+bob,104,224+bob,-104,224+bob],Color("d8c8ad"))
 if info.acc=="glass":
  pg(cv,[-104,60+bob,-46,44+bob,-54,180+bob,-120,200+bob],c.darkened(.24))
 # 颈与头
 rc(cv,-24,-46+bob,48,74,skinShade(name_).darkened(.1))
 cv.draw_set_transform(pos+Vector2(0,-76+bob)*sc,0,sc*1.32)
 head(cv,name_,blinkVal(name_))
 cv.draw_set_transform(Vector2.ZERO)
# ---------------------------------------------------------------------------
# 场景：分层景深 + 房间专属陈设 + 体积光/粒子。
# ---------------------------------------------------------------------------
func _draw():
 var outdoors="街" in room or "口" in room or "巷" in room or "斑马" in room or "校园" in room or "网吧" in room or "旅馆" in room or "出租" in room
 var red="异化" in room or "红玫瑰" in room
 var home="云景" in room or "厨房" in room or "出租" in room
 var work="星渊" in room or "录音" in room or "大堂" in room
 var warm=home or "清吧" in room or "急诊" in room
 var cold="清晨" in room or "急诊" in room or "伊甸美学" in room
 var sky_top=Color("0a1018")
 var sky_bot=Color("1a2634")
 if red: sky_top=Color("1c0c12"); sky_bot=Color("3a1620")
 elif outdoors: sky_top=Color("0b1420"); sky_bot=Color("203246")
 elif work: sky_top=Color("0b111a"); sky_bot=Color("1d2c3b")
 elif cold: sky_top=Color("10191c"); sky_bot=Color("2c3b3d")
 hue=Color("79353e") if red else (Color("527991") if outdoors or work else Color("3c5366"))
 # 天空渐变与顶部噪点
 grad(-600,-300,4400,1700,sky_top,sky_bot,18)
 # 月 / 光源
 var moonx=1300+lens*.7
 for i in range(9,0,-1):dot(moonx,230,84+i*30,Color("c5caba",.012))
 dot(moonx,230,80,Color("c9cebe"))
 dot(moonx+18,214,72,sky_top.lerp(sky_bot,.4))
 for j in 5:
  var r=96+j*26
  arc(self,moonx,230,r,-.4,3.2,Color(GOLD.r,GOLD.g,GOLD.b,.05),2)
 # 远景楼群（两层视差）
 for layer in 2:
  var depth=0 if layer==0 else 1
  var mul=.34 if layer==0 else .6
  for j in range(-3,26):
   var x=j*146-lens*mul
   var y=330+sin(j*8.79+layer*3)*105+layer*36
   var col=hue.darkened(.62 if layer==0 else .5)
   box(x,y,140,620,col)
   box(x+4,y+4,132,8,Color(col.r+.03,col.g+.04,col.b+.05))
   for k in 5:
    for m in 8:
     if sin(k*33+j*67+m*91+layer*11)>.4:
      var lit=Color("caab78",.30) if sin(j*5+k+m+layer)>.3 else Color("9fc3d6",.16)
      box(x+k*24+14,y+m*54+26,11,24,lit)
 # 中景：室内墙板 / 街道立面
 if not outdoors:
  for j in 7:
   var x=j*500-lens*.2
   box(x,0,530,142,Color("060a11"))
   box(x,136,102,730,hue.darkened(.66))
   box(x,136,515,13,Color("03060a"))
   box(x+300,146,10,492,Color("03060a"))
   box(x+100,382,408,12,Color("03060a"))
   for k in 8:box(x+100,152+k*15,408,5,Color("03060a",.6))
   box(x,618,514,252,hue.darkened(.72))
   box(x,618,516,16,Color("03060a"))
   box(x,808,516,24,Color("03060a"))
   poly([x+103,151,x+286,151,x+622,845,x+304,845],Color(hue.r,hue.g,hue.b,.08))
 else:
  # 街面、斑马线、护栏
  grad(-200,838,3600,420,Color("10151c"),Color("05080d"),6)
  for j in 9:poly([-160+j*270,842,-40+j*270,842,-200+j*270,1100,-360+j*270,1100],Color("c9c6b7",.035))
  for j in 20:l(j*121,840,j*148-310,1100,Color(hue.r,hue.g,hue.b,.22))
 # 地面反光
 box(-200,840,3500,400,Color("05080d"))
 for j in 10:box(-150,844+j*j*2,3600,2,Color(hue.r,hue.g,hue.b,.30))
 # 房间专属陈设
 if outdoors:
  for j in 3:
   var x=j*980+375
   l(x,840,x,149,Color("0a0e14"),20)
   l(x,150,x+126,150,Color("0a0e14"),20)
   box(x+94,155,94,12,SKIN)
   glow(self,x+141,187,180,SKIN)
   poly([x+96,169,x+186,169,x+394,840,x-132,840],Color(SKIN.r,SKIN.g,SKIN.b,.07))
  if mode in ["truck","dodge"]:
   var tx=2700-phase*1140
   box(tx,592,790,193,Color("080b10"))
   box(tx+130,490,465,109,Color("080b10"))
   box(tx+143,507,161,79,hue)
   for k in 4:box(tx+322+k*66,514,54,64,Color("d8c7a0",.5))
   dot(tx+138,782,67,Color("080b10"))
   glow(self,tx,680,200,SKIN)
   poly([tx,666,tx,709,tx-720,862,tx-710,670],Color(SKIN.r,SKIN.g,SKIN.b,.24))
  if "雨" in room or "暴雨" in room:
   for j in 260:
    var rx=fmod(j*137.2+clock*68,2900)
    var ry=fmod(j*761.1+clock*711,914)
    l(rx,ry,rx+4,ry+30,Color("badbea",.24))
 elif "电梯" in room:
  for j in 3:mirror(590+j*424,174,387,643)
  for j in 4:dot(1740+(j%2)*30,470+(j/2)*40,8,Color("d5ae72",.7))
 elif "杂物" in room or "档案" in room:
  for j in 4:
   var sx=400+j*210
   box(sx,289,18,553,Color("070a0f"))
   for k in 4:
    box(sx+4,320+k*127,188,93,Color("594534"))
    box(sx,414+k*127,214,17,Color("070a0f"))
    box(sx+8,324+k*127,176,6,Color("806449",.5))
  mirror(1730,263,310,568)
  for j in 10:box(1090+j*32,821+sin(j)*18,53,16,Color("aa9989"))
 elif red:
  for j in 10:
   var cx=227+j*227
   l(cx,0,cx+45,641,Color("0a0608"),7)
   for k in 19:arc(self,cx+3*k,k*31,13,0,TAU,Color("92736a"),3)
   box(cx,504,150,335,Color("0b0709"))
   box(cx+10,521,128,140,Color("421622"))
   box(cx+56,477,33,80,SKIN)
   dot(cx+72,468,8,Color.ORANGE)
   glow(self,cx+72,467,90,Color.ORANGE)
  box(195,627,2260,117,Color("761321"))
  box(195,627,2260,10,Color("a8363a"))
  for j in 10:
   var ch=230+j*225
   box(ch,520,150,110,Color("3a1420"))
   l(ch+75,520,ch+75,470,Color("9a7f6a"),3)
  mirror(2240,197,291,485)
 elif "主卧" in room:
  box(416,499,223,343,Color("0a0d12"))
  box(532,656,862,178,Color("51403d"))
  box(532,624,862,99,Color("8c99a1"))
  box(560,597,206,61,Color("ccc3b2"))
  mirror(1650,264,244,545)
 elif work:
  for j in 4:
   var dx=258+j*626
   box(dx,596,495,31,Color("070a0f"))
   box(dx,620,49,217,Color("070a0f"))
   box(dx+362,620,96,217,Color("070a0f"))
   box(dx+135,405,242,165,Color("070a0f"))
   box(dx+145,415,222,146,hue)
   for k in 8:box(dx+163,440+12*k,110+sin(k)*48,3,Color("ffffff",.85))
   box(dx+234,568,28,32,Color("070a0f"))
   box(dx+168,636,118,8,Color("9aa4a8",.6))
 elif "旅馆" in room:
  box(500,470,520,34,Color("2a211c"))
  box(540,504,440,200,Color("3a2f28"))
  box(560,520,400,60,Color("4c3e33"))
  box(700,540,180,120,Color("d8cbb0"))
  l(720,570,860,570,Color("6a5b4a"),2); l(720,600,820,600,Color("6a5b4a"),2)
  mirror(1780,250,260,540)
 elif "清吧" in room:
  box(300,560,1320,60,Color("2a1c18"))
  for j in 6:
   var gx=360+j*210
   box(gx,436,44,124,Color("141a1c"))
   box(gx+6,420,32,18,Color("7a5a3a"))
   glow(self,gx+22,438,58,Color("d59a55"))
  mirror(1720,250,280,520)
 else:
  mirror(331,243,218,565,0 in covers)
  mirror(1151,361,302,198,2 in covers)
  mirror(1660,287,197,483,3 in covers)
  mirror(2104,298,247,468,4 in covers)
  box(632,589,466,181,Color("413039"))
  box(611,681,512,128,Color("614451"))
  box(704,757,346,19,Color("7e9693") if not 1 in covers else Color("080e17"))
  box(723,775,27,67,Color("080e17"))
  box(992,775,27,67,Color("080e17"))
  box(680,600,120,8,Color("ffffff",.07))
 # 吊灯与体积光
 if not outdoors:
  for j in 3:
   var lx=710+j*892
   var light=Color("ffc177") if warm or red else Color("a4dbef")
   l(lx,0,lx,191,Color("070a0f"),5)
   poly([lx-28,182,lx+28,182,lx+80,234,lx-80,234],Color("070a0f"))
   box(lx-58,234,116,6,light)
   glow(self,lx,249,210,light)
   poly([lx-57,241,lx+57,241,lx+321,840,lx-331,840],Color(light.r,light.g,light.b,.062))
 # 浮尘
 for j in 70:
  var dx=fmod(179.1*j+clock*11,2800)
  var dy=410+sin(j*519+clock*.34)*365
  dot(dx,dy,1+j%3,Color(1,.9,.7,.16))
 # 前景暗角柱
 for j in 4:
  var fx=j*983-170-lens*.18
  box(fx,0,59,1100,Color(INK.r,INK.g,INK.b,.80))
  for k in 5:l(fx+30,920,fx+sin(k+1)*142,734+sin(k)*110,Color("05070b"),17)
 # 人物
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
