extends Node2D
const INK=Color("080e17")
const BLOOD=Color("b63637")
const SKIN=Color("e6bc9c")
const CHAR={"林微":"a85b45","苏棠":"697f8d","沈曼":"623951","夏小满":"c89a43","知夏":"3e5566","安安":"c0807a","许清欢":"697451","纪绯":"8e2029","白瑾":"c1babc","周晚晴":"564c56","裂面怨影":"231721","陆沉":"354454"}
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
func box(x,y,w,h,c):
 draw_rect(Rect2(x,y,w,h),c)
func l(x,y,a,b,c,w=2):
 draw_line(Vector2(x,y),Vector2(a,b),c,w,true)
func poly(points,c):
 var vs=PackedVector2Array()
 for i in range(0,points.size(),2): vs.append(Vector2(points[i],points[i+1]))
 draw_colored_polygon(vs,c)
func dot(x,y,r,c):
 draw_circle(Vector2(x,y),r,c,true,-1,true)
func glow(x,y,r,c):
 for i in range(22,0,-1): dot(x,y,r*i/22.0,Color(c,0.018))
func mirror(x,y,w,h,closed=false):
 box(x-9,y-9,w+18,h+18,Color("5b4b42"))
 box(x,y,w,h,INK if closed else hue.lightened(.2))
 if closed:
  for i in range(6):l(x+w*i/6,y,x+w*i/6+15,y+h,Color("19202a"),7)
 else:
  poly([x,y+h*.5,x+w,y,x+w,y+h*.22,x,y+h*.72],Color(1,1,1,.13))
  if sin(clock*.7+x)>.48 or "异化" in room:
   dot(x+w*.52,y+h*.39,w*.19,INK)
   poly([x+w*.5,y+h*.4,x+w*.1,y+h,x+w*.9,y+h],INK)
   l(x+w*.48,y+h*.38,x+w*.62,y+h*.4,BLOOD,3)
func person(x,y,name_,dir,scale_,step=0.,knife=0.):
 draw_set_transform(Vector2(x,y),0,Vector2(dir*scale_,scale_))
 var color=Color(CHAR.get(name_,"354454"))
 var man=name_=="陆沉"
 var hair=Color("151621") if name_!="白瑾" else Color("81716b")
 var skin=SKIN if name_!="裂面怨影" else Color("52444d")
 var s=sin(step)*42 if step else 0.
 var h=abs(s)*.25+sin(clock*1.8+x)*2
 for j in [-1,1]:
  var dx=j*(20+s)
  var shoe=-maxf(0,j*s*.4)
  l(j*18,-190+h,dx*.6+11,-96+h,INK,35)
  l(dx*.6+11,-96+h,dx,-13+shoe,INK,25)
  poly([dx-14,-21+shoe,dx+33,-10+shoe,dx+34,shoe,dx-15,shoe],INK)
  l(dx-10,-18+shoe,dx+26,-10+shoe,color,3)
 draw_set_transform(Vector2(x,y+h*scale_),0,Vector2(dir*scale_,scale_))
 if not man:
  poly([-43,-395,6,-425,36,-378,-6,-298,-63,-231,-54,-340],hair)
  for j in 4:l(-44+j*5,-360,-70+j*8+sin(clock)*4,-236,hair,4)
 box(-16,-359,35,58,skin.darkened(.22))
 poly([-52,-305,-18,-327,7,-310,22,-324,46,-301,32,-234,49,-171,-49,-171,-38,-232],color)
 poly([-48,-300,-20,-314,-3,-246,-12,-181,-52,-176,-38,-233],color.darkened(.34))
 poly([-17,-326,9,-309,23,-325,13,-269],Color("e2dacc"))
 if man:
  poly([5,-309,16,-305,23,-233,10,-214,6,-279],INK)
 else:
  poly([-37,-232,32,-232,67,-105,-71,-105],color.darkened(.1))
  for j in 5:l(-30+j*14,-222,-57+j*25,-109,color.darkened(.26),3)
  if name_=="林微":poly([-19,-294,30,-293,44,-127,-37,-127,-23,-222],Color("c7ae8e"))
 var hand=Vector2(2-s,-161)
 if knife>0:hand=Vector2(98,-283-knife*159)
 var elbow=Vector2(-41-s*.3,-233)
 if knife>0:elbow=Vector2(21,-339)
 draw_line(Vector2(-32,-293),elbow,color.lightened(.07),31,true)
 draw_line(elbow,hand,color,24,true)
 dot(hand.x,hand.y,13,skin)
 if knife>0:
  box(hand.x+9,hand.y-36,9,63,INK)
  poly([hand.x+9,hand.y+8,hand.x+36,hand.y+9,hand.x+15,hand.y+118],Color("c7dce2"))
  l(hand.x+15,hand.y+117,hand.x+36,hand.y+9,Color.WHITE,3)
 poly([-34,-399,10,-418,42,-391,43,-367,51,-357,42,-354,36,-330,16,-326,-18,-343],skin)
 poly([-40,-349,-53,-392,-34,-424,7,-439,40,-424,52,-390,18,-398,1,-371,1,-392,-17,-351,-17,-332],hair)
 l(-42,-398,-14,-424,color.lightened(.18),3)
 if name_!="裂面怨影":
  l(20,-373,38,-371,INK,5)
  l(25,-365,34,-365,INK,3)
  l(32,-342,40,-343,BLOOD,2)
 if name_=="苏棠":
  draw_arc(Vector2(32,-364),15,0,TAU,20,INK,3)
  l(-10,-375,19,-367,INK,3)
  l(21,-355,42,-372,Color.WHITE,4)
 if name_=="纪绯":
  box(0,-181,105,57,BLOOD)
  box(100,-169,132,29,Color("998f85"))
  for j in 14:box(102+j*9,-173+int(clock*14)%2,4,38,INK)
 draw_set_transform(Vector2.ZERO)
func _draw():
 var outdoors="街" in room or "口" in room or "巷" in room or "斑马" in room or "校园" in room
 var red="异化" in room or "红玫瑰" in room
 var home="云景" in room
 var work="星渊" in room or "录音" in room or "大堂" in room
 var warm=home or "厨房" in room or "清吧" in room or "出租" in room
 hue=Color("79353e") if red else (Color("527991") if outdoors or work else Color("3c5366"))
 if "清晨" in room or "急诊" in room or "伊甸美学" in room:hue=Color("8e9e98")
 box(-500,-300,4000,1700,INK)
 for j in 28:box(-200,j*30,3300,31,hue.darkened(.55-j*.013))
 dot(1300+lens*.7,230,81,Color("c5caba"))
 glow(1300+lens*.7,230,280,Color("b6c8e4"))
 for j in range(-3,25):
  var x=j*142+lens*.54
  var y=320+sin(j*8.79)*115
  box(x,y,136,590,hue.darkened(.57))
  for k in 5:
   for m in 7:
    if sin(k*34+j*67+m*91)>.4:box(x+k*23+12,y+m*58+26,10,22,Color("caab78",.39))
 if not outdoors:
  for j in 6:
   var x=j*510
   box(x,0,530,137,INK)
   box(x,135,102,730,hue.darkened(.63))
   box(x,136,515,13,INK)
   box(x+299,146,10,493,INK)
   box(x+100,383,409,12,INK)
   for k in 8:box(x+99,151+k*15,415,6,Color(INK,.65))
   box(x,619,514,252,hue.darkened(.69))
   box(x,619,516,17,INK)
   box(x,808,516,26,INK)
   poly([x+103,151,x+285,151,x+622,845,x+304,845],Color(hue,.1))
 box(-200,840,3500,400,INK)
 for j in 11:box(-150,844+j*j*2,3600,2,Color(hue,.34))
 for j in 25:l(j*121,840,j*148-310,1100,Color(hue,.24))
 if outdoors:
  for j in 3:
   var x=j*980+375
   l(x,840,x,149,INK,19)
   l(x,150,x+125,150,INK,19)
   box(x+94,155,92,12,SKIN)
   glow(x+137,185,170,SKIN)
   poly([x+95,169,x+186,169,x+390,840,x-130,840],Color(SKIN,.07))
  for j in 240:
   var x=fmod(j*137.2+clock*68,2900)
   var y=fmod(j*761.1+clock*711,914)
   l(x,y,x+4,y+28,Color("badbea",.22))
  if mode in ["truck","dodge"]:
   var x=2700-phase*1140
   box(x,592,790,193,INK)
   box(x+130,490,465,109,INK)
   box(x+143,507,161,79,hue)
   dot(x+138,782,67,INK)
   glow(x,680,194,SKIN)
   poly([x,666,x,709,x-720,862,x-710,670],Color(SKIN,.23))
 elif "电梯" in room:
  for j in 3:mirror(590+j*424,174,387,643)
 elif "杂物" in room or "校园" in room:
  for j in 4:
   box(400+j*210,289,18,553,INK)
   for k in 4:
    box(404+j*210,320+k*127,188,93,Color("594534"))
    box(400+j*210,414+k*127,214,17,INK)
  mirror(1730,263,310,568)
  for j in 10:box(1090+j*32,821+sin(j)*18,53,16,Color("aa9989"))
 elif red:
  for j in 10:
   var x=227+j*227
   l(x,0,x+45,641,INK,7)
   for k in 19:draw_arc(Vector2(x+3*k,k*31),13,0,TAU,12,Color("92736a"),3)
   box(x,504,150,335,INK)
   box(x+10,521,128,140,Color("421622"))
   box(x+56,477,33,80,SKIN)
   dot(x+72,468,8,Color.ORANGE)
   glow(x+72,467,82,Color.ORANGE)
  box(195,627,2260,117,Color("761321"))
  mirror(2240,197,291,485)
 elif room=="主卧":
  box(416,499,223,343,INK)
  box(532,656,862,178,Color("51403d"))
  box(532,624,862,99,Color("8c99a1"))
  box(560,597,206,61,Color("ccc3b2"))
  mirror(1650,264,244,545)
 elif work:
  for j in 4:
   var x=258+j*626
   box(x,596,495,31,INK)
   box(x,620,49,217,INK)
   box(x+362,620,96,217,INK)
   box(x+135,405,242,165,INK)
   box(x+145,415,222,146,hue)
   for k in 8:box(x+163,440+12*k,110+sin(k)*48,3,Color.WHITE)
   box(x+234,568,28,32,INK)
 else:
  mirror(331,243,218,565,0 in covers)
  mirror(1151,361,302,198,2 in covers)
  mirror(1660,287,197,483,3 in covers)
  mirror(2104,298,247,468,4 in covers)
  box(632,589,466,181,Color("413039"))
  box(611,681,512,128,Color("614451"))
  box(704,757,346,19,Color("7e9693") if not 1 in covers else INK)
  box(723,775,27,67,INK)
  box(992,775,27,67,INK)
 if not outdoors:
  for j in 3:
   var x=710+j*892
   var light=Color("ffc177") if warm or red else Color("a4dbef")
   l(x,0,x,191,INK,5)
   poly([x-28,182,x+28,182,x+80,234,x-80,234],INK)
   box(x-58,234,116,6,light)
   glow(x,249,203,light)
   poly([x-57,241,x+57,241,x+321,840,x-331,840],Color(light,.064))
 for j in 90:
  dot(fmod(179.1*j+clock*11,2800),410+sin(j*519+clock*.34)*365,1+j%3,Color(1,.9,.7,.18))
 if who in CHAR and who!="陆沉":
  person(npc+148,838,who,-1,.65 if who=="安安" else .96,0.,.51+.49*sin(clock*3.14) if mode=="hold" else 0.)
 if mode in ["drag","hold","peek","thank"]:
  draw_set_transform(Vector2(hero-131,647),PI/2)
  box(-51,-404,96,412,Color("293444"))
  dot(0,-417,46,SKIN)
  box(-47,-467,60,81,INK)
  draw_set_transform(Vector2.ZERO)
 else:person(hero,844,"陆沉",face,1.,motion if walking else 0.)
 for j in 4:
  var x=j*983-170-lens*.18
  box(x,0,59,1100,Color(INK,.78))
  for k in 5:l(x+30,920,x+sin(k+1)*142,734+sin(k)*110,INK,17)

