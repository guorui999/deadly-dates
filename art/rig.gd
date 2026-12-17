extends Node2D
# ---------------------------------------------------------------------------
# 插画分部件实时骨架（cut-out puppet，不是纸片立绘）
#
# 12 名角色使用统一画风的高精全身 AI 插画（art/fullbody/*.png，已抠透明底）。
# 每张图按关节切成 head / torso / 左右上臂 / 左右前臂 / 左右大腿 / 左右小腿
# 共 11 个独立部件；每个部件用自己的 Transform2D 绕关节旋转，由 tick() 每帧
# 重算的骨架角驱动，因此人物是真正会动的（行走循环、转身、伸手、举刀、
# 受惊后仰、闪避侧倾、倒地、呼吸与摆头），同时保留插画的全部笔触与质感。
# 长裙/拖地角色不切腿部，改用整片下摆的柔体摆动，避免裙摆被撕开。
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
const FILE={
 "林微":"linwei","苏棠":"sutang","沈曼":"shenman","夏小满":"xiaoman",
 "知夏":"zhixia","安安":"anan","许清欢":"xuqinghuan","纪绯":"jifei",
 "白瑾":"baijin","周晚晴":"zhouwanqing","裂面怨影":"wraith","陆沉":"luchen",
}
# 有清晰裤装/短裙的角色切分双腿做真实行走；长裙/拖地角色用柔体下摆
const LEGGED=["suit","glass","pony","bob","kid","pale"]
const BODY_H=520.0
static var _cache={}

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
var mirror_lag=0.0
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
var _w=0.0
var _h=0.0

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
	if external_phase>=0:phase=external_phase
	elif is_walking:phase+=dt*move_speed*.025
	speed=move_speed
	walking=is_walking
	if dir!=0 and dir!=face:
		face=dir
		flip=.62
	flip=move_toward(flip,1.0,dt*3.4)
	pose_t=maxf(0.0,pose_t-dt)
	pose_weight=move_toward(pose_weight,1.0 if pose_t>0 else 0.0,dt*4.0)
	startle=maxf(0.0,startle-dt)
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
		"act":
			arm_f=lerpf(arm_f,-.95,p);fore_f=lerpf(fore_f,-1.25,p)
			lean=lerpf(lean,.13,p);head_tilt=lerpf(head_tilt,.08,p)
		"knife":
			arm_f=lerpf(arm_f,-2.55,p);fore_f=lerpf(fore_f,-2.1,p)
			lean=lerpf(lean,-.06,p)
		"scared":
			lean=lerpf(lean,-.24,p);head_tilt=lerpf(head_tilt,-.16,p)
			arm_f=lerpf(arm_f,-1.95,p);arm_b=lerpf(arm_b,-1.75,p)
			fore_f=lerpf(fore_f,1.15,p);fore_b=lerpf(fore_b,1.35,p)
			bob-=p*5
		"dodge":
			lean=lerpf(lean,.38*face,p);leg_f=lerpf(leg_f,.8,p)
			arm_b=lerpf(arm_b,-1.0,p);head_tilt=lerpf(head_tilt,.2,p)
		"down":
			lean=lerpf(lean,1.28*face,p);bob+=p*86
			leg_f=lerpf(leg_f,.55,p);leg_b=lerpf(leg_b,-.5,p)
			arm_f=lerpf(arm_f,-.9,p)
		"talk":
			arm_f=lerpf(arm_f,-.55,p);fore_f=lerpf(fore_f,-.9,p)
			head_tilt=lerpf(head_tilt,sin(t*4.2)*.06,p)
	if startle>0:
		lean-=.1*startle
		head_tilt+=.12*startle

func joint_signature() -> Array:
	return [leg_f,leg_b,shin_f,shin_b,arm_f,arm_b,fore_f,fore_b,lean,head_tilt,bob,breath,flip,pose_weight]

func skin_shade():return SKIN if who!="裂面怨影" else Color("65545c")
func hair_color():return Color(CHAR[who].hair)
func cloth():return Color(CHAR[who].c)
func acc():return CHAR[who].acc

func texture():
	var key=FILE.get(who,"luchen")
	if not _cache.has(key):_cache[key]=load("res://art/fullbody/%s.png"%key)
	return _cache[key]

# ---- 部件绘制：以脚底为原点，归一化 (u,v) 定位贴图区域与关节 ----
func pg(cv,points,c):
	var vs=PackedVector2Array()
	for i in range(0,points.size(),2):vs.append(Vector2(points[i],points[i+1]))
	cv.draw_colored_polygon(vs,c)

func _p(u: float,v: float):
	return Vector2(-_w/2+u*_w,-_h+v*_h)

func _draw():
	var tex=texture()
	if tex==null:return
	var tw=float(tex.get_width())
	var th=float(tex.get_height())
	var h=BODY_H*height_scale
	var w=h*tw/th
	# 整体变换：身体倾斜、转身挤压与朝向、起伏
	var base=Transform2D(lean,Vector2(face*flip,1.0),0.0,Vector2(0,bob))
	# 落地软阴影（不随身体倾斜）
	var sh=1.0-bob/260.0
	var pts=[]
	for i in range(24):
		var a=TAU*i/24.0
		pts.append(cos(a)*w*.42*sh);pts.append(-2+sin(a)*10*sh)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	pg(self,pts,Color(0,0,0,.36))
	# 角色背后的柔和光晕：让暗调插画从暗背景里浮出来
	for i in range(10,0,-1):
		var r=1.0+i*.055
		draw_set_transform_matrix(Transform2D(0.0,Vector2(r,r),0.0,Vector2(0,-h*.5*(1-r))))
		var c=Color(.62,.76,.88,.008)
		draw_circle(Vector2(0,-h*.5),h*.30,c)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_w=w
	_h=h
	var legged=acc() in LEGGED
	# 后侧肢体（先画暗部）
	_part(base,tex,tw,th,w,h,.12,.19,.36,.60,_p(.32,.21),arm_b*.72)
	_part(base,tex,tw,th,w,h,.10,.36,.36,.62,_p(.26,.37),(arm_b+fore_b)*.72)
	if legged:
		# 后腿先以连续条带剪切铺底，避免分块旋转撕出黑缝
		_bands(base,tex,tw,th,w,h,.26,.51,.50,1.01,leg_b,shin_b)
	# 躯干（呼吸纵向缩放）
	var torso=Transform2D(0.0,Vector2(1.0,1.0+breath/900.0),0.0,Vector2(0,-breath*.12))
	_part(base*torso,tex,tw,th,w,h,.24,.15,.76,.60,Vector2.ZERO,0.0)
	# 长裙/拖地：整片下摆做柔体摆动，不撕开裙摆
	if not legged:
		var sway=sin(phase)*.018+sin(t*1.1)*.012+lean*.18
		_part(base,tex,tw,th,w,h,.16,.50,.84,1.01,_p(.5,.52),sway)
	# 头部：独立绕颈部转动（眨眼时轻微点头）
	var ht=head_tilt+sin(t*1.6)*.012+(.035 if blink>.5 else 0.0)
	_part(base,tex,tw,th,w,h,.29,.0,.71,.20,_p(.5,.17),ht)
	# 前侧肢体
	if legged:
		_bands(base,tex,tw,th,w,h,.49,.74,.50,1.01,leg_f,shin_f)
	_part(base,tex,tw,th,w,h,.64,.19,.88,.60,_p(.68,.21),arm_f*.72)
	_part(base,tex,tw,th,w,h,.64,.36,.90,.62,_p(.74,.37),(arm_f+fore_f)*.72)
	# 关键动作：举刀 / 探身取物的手部光效（跟随前臂末端）
	if pose_name=="knife" and pose_weight>.1:
		var hp=_p(.77,.55)
		draw_set_transform_matrix(base)
		var col=Color("cfe2e8",.85*pose_weight)
		var hh=Vector2(hp.x,hp.y-h*.06)
		pg(self,[hh.x-6,hh.y,hh.x+6,hh.y,hh.x+4,hh.y-h*.24,hh.x-2,hh.y-h*.24],col)
	if pose_name=="act" and pose_weight>.1:
		draw_set_transform_matrix(base)
		var hp=_p(.80,.52)
		for i in 3:
			draw_circle(Vector2(hp.x+i*10,hp.y-i*7),3.4-i*.6,Color(GOLD.r,GOLD.g,GOLD.b,.5*pose_weight))
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _bands(base: Transform2D,tex,tw: float,th: float,w: float,h: float,u0: float,u1: float,v0: float,v1: float,leg_a: float,shin_a: float):
	# 连续条带柔体形变：每带水平位移随高度线性增加，左右半各由一个腿角驱动。
	# 相邻带位移连续，因此不会出现分块旋转的裂缝/空洞，同时保留迈步摆动。
	var count=22
	draw_set_transform_matrix(base)
	for i in count:
		var va=v0+(v1-v0)*i/count
		var vb=v0+(v1-v0)*(i+1)/count
		var frac=(va-v0)/(v1-v0)
		var bend=leg_a*.34+shin_a*.16*clampf((frac-.48)*2.0,0.0,1.0)
		var off=bend*frac*h*.55
		var src=Rect2(u0*tw,va*th,(u1-u0)*tw,(vb-va)*th)
		var d0=_p(u0,va)
		draw_texture_rect_region(tex,Rect2(d0.x+off,d0.y,(u1-u0)*w,(vb-va)*h+1.0),src)

func _part(base: Transform2D,tex,tw: float,th: float,w: float,h: float,u0: float,v0: float,u1: float,v1: float,pivot: Vector2,angle: float):
	# 绕 pivot 旋转该贴图块：T(angle,pivot) * T(0,-pivot)
	# 插画部件不是矢量线框，大角度旋转会把笔触撕成横条；
	# 限制在安全幅度内，夸张动作交给整体倾斜/头部/刀刃光效表达。
	var a=clampf(angle,-.42,.42)
	var xf=base*Transform2D(a,Vector2.ONE,0.0,pivot)*Transform2D(0.0,Vector2.ONE,0.0,-pivot)
	draw_set_transform_matrix(xf)
	var src=Rect2(u0*tw,v0*th,(u1-u0)*tw,(v1-v0)*th)
	var d0=_p(u0,v0)
	var dst=Rect2(d0.x,d0.y,(u1-u0)*w,(v1-v0)*h)
	draw_texture_rect_region(tex,dst,src)
