extends Node2D
# ---------------------------------------------------------------------------
# 实时骨架角色（不是立绘贴片）
# 头 / 颈 / 躯干 / 上臂 / 前臂 / 大腿 / 小腿 / 手 / 鞋 / 衣摆 / 发丝
# 均为独立部件，按关节角每帧重算位置与形状；12 名角色共用同一套骨架，
# 由身份表提供发色、瞳色、衣色与配饰，保证轮廓与配色各不相同。
#
# 姿态由 tick(dt, state) 显式驱动（而非 _process），使逐帧回放可复现。
# ---------------------------------------------------------------------------
const SKIN=Color("e6bc9c")
const PAPER=Color("f0e6d1")
const GOLD=Color("d5ae72")
const BLOOD=Color("b63637")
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
# 骨架尺寸（脚底为原点，向上为负），站高约 486 ≈ 1080 的 45%（文档 7.1）
const HIP_Y=-190.0
const SHOULDER_Y=-326.0
const THIGH=98.0
const SHIN=96.0
const UPPER_ARM=64.0
const FOREARM=58.0
const HEAD_Y=-414.0

var who="陆沉"
var t=0.0
var phase=0.0
var speed=0.0
var face=1
var walking=false
var pose_name="idle"
var pose_t=0.0
var pose_weight=0.0
var startle=0.0
var height_scale=1.0
var blink=0.0
var talk=0.0
var mirror_lag=0.0   # 镜像角色异常时的延迟/反向
# 关节角（弧度，相对竖直向下）；供测试读取 joint_signature()
var leg_f=0.0
var leg_b=0.0
var shin_f=0.0
var shin_b=0.0
var arm_f=0.0
var arm_b=0.0
var fore_f=0.0
var fore_b=0.0
var lean=0.0
var head_tilt=0.0
var bob=0.0
var breath=0.0
var flip=1.0

func setup(name_: String, sc=1.0):
	who=name_ if name_ in CHAR else "陆沉"
	height_scale=sc
	return self

func pose(p: String, dur=0.7):
	pose_name=p
	pose_t=dur
	pose_weight=1.0

func tick(dt: float, move_speed: float, is_walking: bool, dir: int, external_phase := -1.0, lag := 0.0):
	t+=dt
	mirror_lag=lag
	if external_phase>=0:
		phase=external_phase
	elif is_walking:
		phase+=dt*move_speed*.025
	speed=move_speed
	walking=is_walking
	if dir!=0 and dir!=face:
		face=dir
		flip=0.62   # 转身时挤压，随后弹回，形成转身过渡
	flip=move_toward(flip,1.0,dt*3.4)
	pose_t=maxf(0.0,pose_t-dt)
	pose_weight=move_toward(pose_weight,1.0 if pose_t>0 else 0.0,dt*4.0)
	startle=maxf(0.0,startle-dt)
	# 眨眼：按角色名散列错峰，每 4.2 秒一次
	var seed=0.0
	for i in who.length():seed+=who.unicode_at(i)*.7
	blink=1.0 if fmod(t*1.2+seed,3.6)<.14 else 0.0
	talk=maxf(0.0,talk-dt)
	_compute_pose()

func _compute_pose():
	var w=clampf(speed/337.0,0.0,1.6) if walking else 0.0
	var sw=sin(phase)
	breath=sin(t*1.7)*2.2
	bob=abs(sin(phase))*5.0*w
	leg_f=sw*.58*w
	leg_b=-sw*.58*w
	shin_f=maxf(0.0,-sw)*.75*w
	shin_b=maxf(0.0,sw)*.75*w
	arm_f=-sw*.52*w
	arm_b=sw*.52*w
	fore_f=-.18-maxf(0.0,-sw)*.42*w
	fore_b=-.18-maxf(0.0,sw)*.42*w
	lean=sin(t*.75)*.012+sw*.035*w
	head_tilt=sin(t*.9)*.035-sw*.025*w
	var p=pose_weight
	match pose_name:
		"act":  # 长按 E：探身伸手，前臂前举
			arm_f=lerpf(arm_f,-.95,p); fore_f=lerpf(fore_f,-1.25,p)
			lean=lerpf(lean,.13,p); head_tilt=lerpf(head_tilt,.08,p)
		"knife":  # 举刀：右臂高举过头
			arm_f=lerpf(arm_f,-2.55,p); fore_f=lerpf(fore_f,-2.1,p)
			lean=lerpf(lean,-.06,p)
		"scared":  # 受惊：后仰 + 双手护脸
			lean=lerpf(lean,-.24,p); head_tilt=lerpf(head_tilt,-.16,p)
			arm_f=lerpf(arm_f,-1.95,p); arm_b=lerpf(arm_b,-1.75,p)
			fore_f=lerpf(fore_f,1.15,p); fore_b=lerpf(fore_b,1.35,p)
			bob-=p*5
		"dodge":  # 闪避：侧倾跨步
			lean=lerpf(lean,.38*face,p); leg_f=lerpf(leg_f,.8,p)
			arm_b=lerpf(arm_b,-1.0,p); head_tilt=lerpf(head_tilt,.2,p)
		"down":  # 倒地
			lean=lerpf(lean,1.28*face,p); bob+=p*86
			leg_f=lerpf(leg_f,.55,p); leg_b=lerpf(leg_b,-.5,p)
			arm_f=lerpf(arm_f,-.9,p)
		"talk":  # 对话手势 + 头部轻点
			arm_f=lerpf(arm_f,-.55,p); fore_f=lerpf(fore_f,-.9,p)
			head_tilt=lerpf(head_tilt,sin(t*4.2)*.06,p)
	if startle>0:
		lean-=.1*startle
		head_tilt+=.12*startle

func joint_signature() -> Array:
	return [leg_f,leg_b,shin_f,shin_b,arm_f,arm_b,fore_f,fore_b,lean,head_tilt,bob,breath,flip,pose_weight]

# ---- 低层绘制 ----
func rc(cv,x,y,w,h,c):cv.draw_rect(Rect2(x,y,w,h),c)
func ln(cv,x,y,a,b,c,w=2):cv.draw_line(Vector2(x,y),Vector2(a,b),c,w,true)
func pg(cv,points,c):
	var vs=PackedVector2Array()
	for i in range(0,points.size(),2):vs.append(Vector2(points[i],points[i+1]))
	cv.draw_colored_polygon(vs,c)
func disc(cv,x,y,r,c):cv.draw_circle(Vector2(x,y),r,c,true,-1,true)
func arc(cv,x,y,r,a,b,c,w=2):cv.draw_arc(Vector2(x,y),r,a,b,32,c,w,true)
func limb(cv,a: Vector2,b: Vector2,width: float,c: Color,hi: Color):
	ln(cv,a.x,a.y,b.x,b.y,c,width)
	ln(cv,a.x+width*.18,a.y,b.x+width*.18,b.y,hi,maxf(2,width*.22))
	disc(cv,b.x,b.y,width*.48,c)
	disc(cv,a.x,a.y,width*.5,c)
func quad(cv,a: Vector2,b: Vector2,w1: float,w2: float,c: Color):
	var d=(b-a).normalized()
	var n=Vector2(-d.y,d.x)
	var p=[a+n*w1/2,a-n*w1/2,b-n*w2/2,b+n*w2/2]
	cv.draw_colored_polygon(PackedVector2Array(p),c)

func skin_shade():return SKIN if who!="裂面怨影" else Color("65545c")
func hair_color():return Color(CHAR[who].hair)
func cloth():return Color(CHAR[who].c)
func acc():return CHAR[who].acc

# ---- 头部（分部件；独立 transform 支持点头/转头） ----
func head(cv,base_pos: Vector2,base_rot: float,base_scale: Vector2,local_center: Vector2,tilt: float):
	# 头部变换与躯干骨架合成：点头/倾斜叠加在身体后仰与朝向之上
	var center=base_pos+(local_center*base_scale).rotated(base_rot)
	cv.draw_set_transform(center,base_rot+tilt,base_scale)
	var hair=hair_color()
	var iris=Color(CHAR[who].eye)
	var skin=skin_shade()
	var a=acc()
	# 后发（长发 / 马尾 / 披肩更蓬松），随时间轻微飘动
	var sway=sin(t*1.6)*3.0+sin(phase)*2.0*clampf(speed/500,0,1)
	if a in ["long","pony","shawl"]:
		pg(cv,[-48,-30,-40,-58,0,-66,42,-56,50,-24,44+sway,40,30+sway,58,-34+sway,58,-50,36],hair.darkened(.2))
	elif a!="kid":
		pg(cv,[-46,-26,-36,-56,2,-62,40,-52,48,-20,42+sway*.4,26,-42+sway*.4,26],hair.darkened(.2))
	disc(cv,-42,4,9,skin.darkened(.12));disc(cv,42,4,9,skin.darkened(.12))
	pg(cv,[-40,-40,-30,-54,0,-58,30,-54,40,-40,40,-2,30,34,10,48,-10,48,-30,34,-40,-2],skin)
	pg(cv,[20,-54,40,-40,40,-2,30,34,10,48,6,48,18,20,24,-24],Color(0,0,0,.16))
	pg(cv,[-40,-40,-34,-50,-28,-48,-30,30,-40,6],Color(1,1,1,.05))
	disc(cv,-26,20,9,Color("d98a78",.22));disc(cv,26,20,9,Color("d98a78",.22))
	# 眼睛：眨眼 / 受惊睁大 / 说话时视线微动
	var open=1.0+pose_weight*(.35 if pose_name=="scared" else 0.0)
	for sgn in [-1,1]:
		var ex=17*sgn
		if blink>.5:
			ln(cv,ex-11,-6,ex+11,-6,Color("2a2020"),3)
			ln(cv,ex-11,-8,ex+11,-10,Color("ffffff55"),1)
		else:
			pg(cv,[ex-12,-8*open,ex+12,-8*open,ex+9,3*open,ex-9,3*open],Color("f4ece2"))
			disc(cv,ex+2*sgn+sin(t*.6)*1.2,-3,7*open,iris)
			disc(cv,ex+2*sgn,-3,3.4,Color("0c0e14"))
			disc(cv,ex-1,-6,2.2,Color.WHITE)
			ln(cv,ex-12,-9*open,ex+12,-9*open,Color("241c1c"),3)
			ln(cv,ex-13*sgn,-11,ex+3*sgn,-12,hair,5)
	ln(cv,-2,2,-5,14,Color(0,0,0,.14),2)
	var mouth=1.0+absf(sin(t*5.5))*.8 if talk>0 else 1.0
	pg(cv,[-7,25,7,25,3,30*mouth,-3,30*mouth],Color("a8564f"))
	ln(cv,-6,25,6,25,Color("6f3634"),1)
	match a:
		"long":
			pg(cv,[-46,-34,-38,-58,-6,-64,30,-58,46,-36,42,-18,20,-30,4,-14,-16,-30,-42,-16],hair)
			for j in 5:ln(cv,-40+j*16,-46,-30+j*15,-22,hair.lightened(.12),2)
		"pony":
			pg(cv,[-44,-32,-34,-56,4,-62,40,-50,46,-28,30,-24,10,-34,-18,-26,-44,-18],hair)
			pg(cv,[38,-46,64+sway,-40,70+sway,-6,52,10,44,-18],hair.darkened(.08))
		"bob":
			pg(cv,[-46,-30,-36,-58,4,-62,42,-52,48,-24,46,18,32,18,30,-26,-28,-26,-30,18,-46,18],hair)
		"glass":
			pg(cv,[-46,-28,-34,-56,6,-60,44,-48,48,-24,34,-20,16,-30,-8,-18,-30,-26,-48,-16],hair)
			arc(cv,-17,-3,13,0,TAU,Color("1d2730"),2.5);arc(cv,17,-3,13,0,TAU,Color("1d2730"),2.5)
			ln(cv,-4,-4,4,-4,Color("1d2730"),2);ln(cv,-30,-6,-44,-9,Color("1d2730"),2)
		"bun":
			pg(cv,[-44,-30,-32,-56,6,-62,42,-50,46,-22,26,-22,6,-32,-22,-22,-46,-16],hair)
			disc(cv,4,-62,17,hair.lightened(.06));ln(cv,-18,-52,18,-52,Color("c8a86a"),3)
		"pale":
			pg(cv,[-48,-34,-36,-60,4,-64,42,-54,50,-26,34,-18,10,-30,-18,-20,-48,-14],hair)
			for j in 4:ln(cv,-38+j*20,-52,-30+j*20,-16,hair.lightened(.3),2)
		"kid":
			pg(cv,[-42,-26,-32,-50,2,-56,36,-48,44,-22,30,-16,0,-26,-30,-16,-44,-14],hair)
			disc(cv,-36,-40,10,hair);disc(cv,36,-40,10,hair)
		"shawl":
			pg(cv,[-46,-30,-36,-56,4,-62,42,-52,48,-20,40,10,20,2,0,-22,-24,2,-46,12],hair)
		"crack":
			pg(cv,[-48,-36,-38,-60,2,-66,42,-56,50,-20,42,30,-42,30],hair)
			ln(cv,-30,-50,-8,-6,BLOOD,2);ln(cv,6,-56,18,-14,BLOOD,2);ln(cv,26,-40,14,4,BLOOD,2)
		_:
			pg(cv,[-44,-30,-34,-56,4,-62,42,-50,48,-22,34,-20,8,-30,-20,-20,-46,-16],hair)
			for j in 4:ln(cv,-34+j*17,-48,-24+j*17,-24,hair.lightened(.14),2)
	arc(cv,0,-6,52,-1.1,-.5,Color(GOLD.r,GOLD.g,GOLD.b,.35),2)
	if who=="纪绯":ln(cv,-40,30,40,30,BLOOD,5)
	cv.draw_set_transform(Vector2.ZERO)

# ---- 完整角色绘制 ----
func _draw():
	var c=cloth()
	var a=acc()
	var skin=skin_shade()
	var s=height_scale
	var w=flip*s
	draw_set_transform(Vector2(0,bob),lean,Vector2(face*w,s))
	# 落地软阴影（随起伏缩放）
	var sh=1.0-bob/260.0
	var pts=[]
	for i in range(20):
		var ang=TAU*i/20.0
		pts.append(cos(ang)*62*sh);pts.append(-2+sin(ang)*10*sh)
	pg(self,pts,Color(0,0,0,.34))
	# 关节坐标
	var hip_f=Vector2(17,HIP_Y)
	var hip_b=Vector2(-17,HIP_Y)
	var knee_f=hip_f+Vector2.DOWN.rotated(leg_f)*THIGH
	var knee_b=hip_b+Vector2.DOWN.rotated(leg_b)*THIGH
	var ankle_f=knee_f+Vector2.DOWN.rotated(leg_f+shin_f)*SHIN
	var ankle_b=knee_b+Vector2.DOWN.rotated(leg_b+shin_b)*SHIN
	var sh_f=Vector2(42,SHOULDER_Y+breath*.3)
	var sh_b=Vector2(-42,SHOULDER_Y+breath*.3)
	var elbow_f=sh_f+Vector2.DOWN.rotated(arm_f)*UPPER_ARM
	var elbow_b=sh_b+Vector2.DOWN.rotated(arm_b)*UPPER_ARM
	var hand_f=elbow_f+Vector2.DOWN.rotated(arm_f+fore_f)*FOREARM
	var hand_b=elbow_b+Vector2.DOWN.rotated(arm_b+fore_b)*FOREARM
	# 后腿 / 后臂（暗部先画）
	limb(self,hip_b,knee_b,30,c.darkened(.46),c.darkened(.30))
	limb(self,knee_b,ankle_b,24,c.darkened(.40),c.darkened(.26))
	quad(self,ankle_b-Vector2(0,2),ankle_b+Vector2(20,6),20,26,Color("14161d"))
	limb(self,sh_b,elbow_b,28,c.darkened(.28),c.darkened(.16))
	limb(self,elbow_b,hand_b,22,c.darkened(.20),c.darkened(.10))
	disc(self,hand_b.x,hand_b.y,11,skin.darkened(.12))
	# 躯干（随呼吸与重心起伏）
	var top=SHOULDER_Y+breath*.3
	var hip=HIP_Y+bob*.1
	pg(self,[-46,top,46,top,60,hip,54,hip+14,-54,hip+14,-60,hip],c)
	pg(self,[-46,top,46,top,50,hip,6,hip,2,top],c.lightened(.10))
	pg(self,[2,top,46,top,50,hip,6,hip],c.darkened(.16))
	pg(self,[-18,top+4,0,top+24,18,top+4,10,top+40,-10,top+40],PAPER.darkened(.08))
	for j in 4:disc(self,0,top+60+j*22,2.6,Color("d9c9a6",.8))
	# 服饰身份（衣摆随步态摆动）
	var hem=sin(phase)*4*clampf(speed/337,0,1)
	match a:
		"apron":
			pg(self,[-38,top+76,38,top+76,46+hem,hip+14,-46+hem,hip+14],Color("d8c8ad"))
			ln(self,-30,top+88,30,top+88,Color("b6a488"),2)
			ln(self,-30,top+88,0,top+112,Color("b6a488"),2);ln(self,30,top+88,0,top+112,Color("b6a488"),2)
		"suit":
			pg(self,[-46,top,0,top+26,-8,hip,-54,hip+14],c.darkened(.3))
			pg(self,[46,top,0,top+26,8,hip,54,hip+14],c.darkened(.3))
			pg(self,[-6,top+26,8,top+26,4,top+98,-4,top+98],Color("8e2e34"))
		"glass":
			pg(self,[-50,top+4,-18,top,-24,hip+10,-56,hip+14],c.darkened(.22))
			ln(self,30,top+6,26,hip+6,PAPER.darkened(.2),2)
		"bun":
			pg(self,[-46,top,0,top+30,46,top,52,hip+10,-52,hip+10],c.darkened(.2))
			disc(self,0,top+88,5,Color("c8a86a"))
		"pony":
			pg(self,[-46,top+2,46,top+2,54,hip+10,-54,hip+10],c.lightened(.06))
			ln(self,-40,top+14,40,top+14,Color("e8d9a8"),3)
		"shawl":
			pg(self,[-50,top+4,50,top+4,58,top+102,-58,top+102],Color("b9aeb6"))
			for j in 6:ln(self,-48+j*18,top+10,-52+j*20,top+98,Color("8f8590"),2)
		"kid":
			pg(self,[-42,top+6,42,top+6,48,hip,-48,hip],c.lightened(.08))
			pg(self,[-20,top+6,20,top+6,16,top+34,-16,top+34],Color("e7ddc8"))
		"long","pale":
			pg(self,[-48,top,48,top,54,hip+10,-54,hip+10],c.darkened(.12))
			for j in 7:ln(self,-42+j*14,top+8,-46+j*15+hem,hip+8,c.lightened(.1),2)
		_:
			pg(self,[-48,top,48,top,54,hip+8,-54,hip+8],c.darkened(.1))
	# 前腿
	limb(self,hip_f,knee_f,32,c.darkened(.40),c.darkened(.22))
	limb(self,knee_f,ankle_f,26,c.darkened(.34),c.darkened(.18))
	quad(self,ankle_f-Vector2(0,2),ankle_f+Vector2(24,6),22,28,Color("14161d"))
	ln(self,ankle_f.x+2,ankle_f.y-14,ankle_f.x+24,ankle_f.y-8,c.lightened(.18),2)
	# 颈部与头部（独立 transform：点头 / 倾斜 / 转身挤压）
	rc(self,-15,HEAD_Y+52,30,30,skin.darkened(.12))
	var base_pos=Vector2(0,bob)
	var base_s=Vector2(face*w,s)
	head(self,base_pos,lean,base_s,Vector2(0,HEAD_Y+breath*.2),head_tilt)
	draw_set_transform(base_pos,lean,base_s)
	# 前臂与手
	limb(self,sh_f,elbow_f,30,c.lightened(.05),c.lightened(.14))
	limb(self,elbow_f,hand_f,23,c,c.lightened(.10))
	disc(self,hand_f.x,hand_f.y,12,skin)
	# 关键动作：持物手 / 刀刃（跟随手部关节）
	if pose_name=="knife" and pose_weight>.1:
		rc(self,hand_f.x+6,hand_f.y-42,10,66,Color("12161c"))
		pg(self,[hand_f.x+6,hand_f.y+4,hand_f.x+42,hand_f.y+6,hand_f.x+14,hand_f.y+128],Color("cfe2e8"))
		ln(self,hand_f.x+14,hand_f.y+126,hand_f.x+41,hand_f.y+7,Color.WHITE,3)
	if pose_name=="act" and pose_weight>.1:
		for i in 3:
			disc(self,hand_f.x+i*11,hand_f.y-i*7,3.2-i*.6,Color(GOLD.r,GOLD.g,GOLD.b,.45*pose_weight))
	draw_set_transform(Vector2.ZERO)
