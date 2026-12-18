extends Node2D
# ---------------------------------------------------------------------------
# 清晰矢量分层骨骼（cut-out puppet 的程序化版）
#
# 参照商业 2D 游戏通行的 Spine 式做法：角色 = 分层部件 + 骨架，运行时由关节角
# 驱动，而不是在高精贴图上切矩形（那样会把笔触撕成横条、边缘留白毛边、缩小后糊）。
# 本实现用 CanvasItem 矢量绘制：每帧重画带描边与明暗两档的分层多边形，
#   · 边缘永远锐利（无抠图毛边、无纹理采样模糊、任意缩放都清晰）
#   · 关节可大幅摆动，动作幅度不再受贴图撕裂限制
#   · 12 名角色由配色 / 发型 / 服装轮廓 / 配饰区分，五官与衣褶清晰可辨
#   · 呼吸、眨眼、转身挤压、落地压缩、overshoot 等 game-feel 微动画
# 姿态由 tick(dt, state) 显式驱动（而非 _process），逐帧回放可复现。
# 对外接口与关节变量保持与上一版完全一致，stage / game / 回放断言零改动。
# ---------------------------------------------------------------------------
const SKIN=Color("e6bc9c")
const PAPER=Color("f0e6d1")
const GOLD=Color("d5ae72")
const BLOOD=Color("b63637")
const INK=Color("0a1018")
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
# 有清晰裤装/短裙的角色切分双腿做真实行走；长裙/拖地角色用整片下摆摆动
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
var squash=0.0
var impulse=0.0
var last_speed=0.0
var _w=0.0
var _h=0.0
var _in_head=false
var _skin_c=SKIN
var _rim=Color("9fc4d8",.28)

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
	flip=move_toward(flip,1.0,dt*7.0)
	pose_t=maxf(0.0,pose_t-dt)
	pose_weight=move_toward(pose_weight,1.0 if pose_t>0 else 0.0,dt*7.0)
	startle=maxf(0.0,startle-dt)
	var seed=0.0
	for i in who.length():seed+=who.unicode_at(i)*.7
	blink=1.0 if fmod(t*1.2+seed,3.6)<.14 else 0.0
	talk=maxf(0.0,talk-dt)
	# 起步/急停的身体倾斜反馈：让操作在画面上立刻有回应
	impulse=move_toward(impulse,0.0,dt*3.2)
	if absf(speed-last_speed)>50.0:impulse=clampf((speed-last_speed)/337.0,-1.0,1.0)
	last_speed=speed
	_compute_pose()

func _compute_pose():
	var w=clampf(speed/337.0,0.0,1.6) if walking else 0.0
	var sw=sin(phase)
	breath=sin(t*1.7)*2.2
	bob=abs(sin(phase))*5.0*w
	# 行走幅度控制在自然关节范围；FK 会累积父级旋转，过大的角会让小腿翻到水平
	leg_f=sw*.40*w
	leg_b=-sw*.40*w
	shin_f=maxf(0.0,-sw)*.50*w
	shin_b=maxf(0.0,sw)*.50*w
	arm_f=-sw*.44*w
	arm_b=sw*.44*w
	fore_f=-.18-maxf(0.0,-sw)*.30*w
	fore_b=-.18-maxf(0.0,sw)*.30*w
	lean=sin(t*.75)*.012+sw*.03*w
	head_tilt=sin(t*.9)*.035-sw*.03*w
	squash=abs(sin(phase*2.0))*2.4*w
	var p=pose_weight
	match pose_name:
		"act":
			arm_f=lerpf(arm_f,-1.35,p);fore_f=lerpf(fore_f,-1.15,p)
			lean=lerpf(lean,.16,p);head_tilt=lerpf(head_tilt,.09,p)
		"knife":
			arm_f=lerpf(arm_f,-2.5,p);fore_f=lerpf(fore_f,-1.9,p)
			lean=lerpf(lean,-.07,p)
		"scared":
			lean=lerpf(lean,-.28,p);head_tilt=lerpf(head_tilt,-.18,p)
			arm_f=lerpf(arm_f,-2.15,p);arm_b=lerpf(arm_b,-1.95,p)
			fore_f=lerpf(fore_f,1.3,p);fore_b=lerpf(fore_b,1.5,p)
			bob-=p*5
		"dodge":
			lean=lerpf(lean,.45*face,p);leg_f=lerpf(leg_f,.95,p)
			arm_b=lerpf(arm_b,-1.2,p);head_tilt=lerpf(head_tilt,.22,p)
		"down":
			lean=lerpf(lean,1.28*face,p);bob+=p*86
			leg_f=lerpf(leg_f,.65,p);leg_b=lerpf(leg_b,-.6,p)
			arm_f=lerpf(arm_f,-1.1,p)
		"talk":
			arm_f=lerpf(arm_f,-.62,p);fore_f=lerpf(fore_f,-.95,p)
			head_tilt=lerpf(head_tilt,sin(t*4.2)*.06,p)
	if startle>0:
		lean-=.1*startle
		head_tilt+=.12*startle
	lean+=impulse*.075
	head_tilt-=impulse*.035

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

# ---- 矢量绘制工具 ---------------------------------------------------------
func pg(cv,points,c):
	var vs=PackedVector2Array()
	for i in range(0,points.size(),2):vs.append(Vector2(points[i],points[i+1]))
	cv.draw_colored_polygon(vs,c)

func _p(u: float,v: float):
	# 头部区域纵向压缩到 0.012–0.145 身高，成人约 7 头身，避免 Q 版比例
	if _in_head:return Vector2(-_w/2+u*_w,-_h+(.012+v*.66)*_h)
	return Vector2(-_w/2+u*_w,-_h+v*_h)

func _v(pts:Array)->PackedVector2Array:
	var a=PackedVector2Array()
	for p in pts:a.append(p)
	return a

# 带深色描边的实心形状：清晰剪影的关键，缩放后依然锐利
func _shape(pts:Array,col:Color,outline:=2.4):
	if pts.size()<3:return
	var v=_v(pts)
	draw_colored_polygon(v,col)
	if outline>0.0:
		var loop=PackedVector2Array(v)
		loop.append(v[0])
		draw_polyline(loop,INK,outline,true)

func _stroke(pts:Array,col:Color,width:=2.0):
	draw_polyline(_v(pts),col,width,true)

func _ellipse(cx:float,cy:float,rx:float,ry:float,col:Color,n:=14,outline:=0.0):
	var a=_ellipse_pts(cx,cy,rx,ry,n)
	a.remove_at(a.size()-1)
	if outline>0:_shape(a,col,outline)
	else:draw_colored_polygon(_v(a),col)

func _ellipse_pts(cx:float,cy:float,rx:float,ry:float,n:int)->Array:
	var a=[]
	for i in n:
		var ang=TAU*i/float(n)
		a.append(Vector2(cx+cos(ang)*rx,cy+sin(ang)*ry))
	a.append(a[0])
	return a

func _xf(base:Transform2D,pivot:Vector2,angle:float)->Transform2D:
	return base*Transform2D(angle,Vector2.ONE,0.0,pivot)*Transform2D(0.0,Vector2.ONE,0.0,-pivot)

# 肢体：圆头胶囊 + 亮面高光，绕关节旋转
# 正向运动学：parent 为上级骨骼累积变换，子部件先继承父级再绕自身关节旋转
func _limb(parent:Transform2D,a:Vector2,b:Vector2,rw:float,col:Color,pivot:Vector2,angle:float)->Transform2D:
	var xf=parent*_xf(Transform2D.IDENTITY,pivot,angle)
	draw_set_transform_matrix(xf)
	var dir=(b-a).normalized()
	var n=Vector2(-dir.y,dir.x)*rw
	_shape([a+n,b+n,b+dir*rw,b-n,a-n,a-dir*rw],col,2.2)
	_stroke([a+n*.62,b+n*.62],_rim,maxf(1.5,rw*.30))
	_stroke([a-n*.62,b-n*.62],col.darkened(.28),maxf(1.6,rw*.32))
	draw_circle(b,rw*.42,_skin_c.darkened(.12),true,-1,true)
	draw_circle(a,rw*.22,_rim,true,-1,true)
	return xf

func _shoe(parent:Transform2D,u:float,v:float,col:Color,back:bool):
	draw_set_transform_matrix(parent)
	var c=_p(u,v)
	var dx=8.0 if back else -8.0
	_shape([Vector2(c.x-13,c.y-24),Vector2(c.x+13,c.y-24),Vector2(c.x+15,c.y-4),Vector2(c.x+dx+30,c.y-2),Vector2(c.x+dx+31,c.y+5),Vector2(c.x-13,c.y+5)],col,2.2)
	_stroke([Vector2(c.x-11,c.y-2),Vector2(c.x+dx+27,c.y-2)],_rim,1.8)

func _draw():
	var h=BODY_H*height_scale
	var w=h*.36
	_w=w;_h=h
	var legged=acc() in LEGGED
	# 暗调风格化：压暗去饱和并向场景冷光靠拢，避免亮色贴纸感
	var cloth_c=cloth().darkened(.60).lerp(Color("0e1722"),.42)
	var hair_c=hair_color().darkened(.50)
	var skin_c=skin_shade().darkened(.72).lerp(Color("465666"),.45)
	var dark_c=cloth_c.darkened(.42)
	var light_c=cloth_c.lightened(.11)
	_skin_c=skin_c
	_rim=Color("a8cfe0",.46)
	# 整体变换：倾斜、转身挤压、朝向、起伏、落地压缩
	var sy=1.0-squash/160.0
	var base=Transform2D(lean,Vector2(face*flip,sy),0.0,Vector2(0,bob))
	# 落地软阴影（不随身体倾斜）
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var sh=1.0-bob/260.0
	_ellipse(0,-1,w*.38*sh,9.0*sh,Color(0,0,0,.34))
	_ellipse(0,2,w*.26*sh,2.6*sh,Color("9fc4d8",.075))
	# 背后柔光：让人物从暗背景里浮出来
	for i in 6:
		_ellipse(0,-h*.48,h*(.26+i*.035),h*(.36+i*.035),Color(.55,.7,.86,.010))
	# ---- 后侧手臂 ----
	var arm_bu=_limb(base,_p(.15,.235),_p(.115,.385),w*.055,dark_c,_p(.15,.235),arm_b)
	_limb(arm_bu,_p(.115,.385),_p(.10,.535),w*.047,dark_c,_p(.115,.385),fore_b)
	# ---- 后侧腿 / 裙摆 ----
	if legged:
		var leg_bu=_limb(base,_p(.40,.545),_p(.395,.775),w*.085,dark_c,_p(.40,.545),leg_b)
		var shin_bu=_limb(leg_bu,_p(.395,.775),_p(.395,.965),w*.070,dark_c,_p(.395,.775),shin_b)
		_shoe(shin_bu,.395,.965,dark_c.darkened(.18),true)
	else:
		_skirt(base,cloth_c,true)
	# ---- 躯干 ----
	var torso=Transform2D(0.0,Vector2(1.0,1.0+breath/900.0),0.0,Vector2(0,-breath*.12))
	draw_set_transform_matrix(base*torso)
	_shape([_p(.18,.225),_p(.36,.205),_p(.64,.205),_p(.82,.225),_p(.80,.36),_p(.76,.565),_p(.24,.565),_p(.20,.36)],cloth_c,2.2)
	# 衣身明暗：左侧亮面、右侧暗面、下摆渐深，制造体积而非平面色块
	_shape([_p(.18,.225),_p(.36,.205),_p(.42,.55),_p(.24,.565),_p(.20,.36)],light_c,0.0)
	_shape([_p(.64,.205),_p(.82,.225),_p(.80,.36),_p(.76,.565),_p(.60,.55)],dark_c,0.0)
	_shape([_p(.22,.40),_p(.78,.40),_p(.76,.565),_p(.24,.565)],Color(0,0,0,.16),0.0)
	_shape([_p(.20,.30),_p(.30,.28),_p(.34,.55),_p(.25,.56)],Color("a8cfe0",.055),0.0)
	# 衬衫 / 领口
	_shape([_p(.42,.207),_p(.58,.207),_p(.535,.34),_p(.5,.38),_p(.465,.34)],PAPER.darkened(.42),1.5)
	match acc():
		"suit","pale","glass":
			_shape([_p(.485,.225),_p(.515,.225),_p(.53,.26),_p(.505,.44),_p(.48,.44),_p(.47,.26)],BLOOD.darkened(.34),1.2)
		"apron":
			_shape([_p(.31,.30),_p(.69,.30),_p(.72,.575),_p(.28,.575)],PAPER.darkened(.62).lerp(Color("5a6470"),.30),1.6)
			_stroke([_p(.33,.34),_p(.67,.34)],Color("a8cfe0",.18),1.5)
		"long","crack":
			_shape([_p(.38,.215),_p(.62,.215),_p(.5,.41)],cloth_c.lightened(.24),1.2)
			_ellipse(_p(.5,.30).x,_p(.5,.30).y,4,4,GOLD.darkened(.30),10)
		"shawl":
			_shape([_p(.16,.215),_p(.38,.20),_p(.5,.34),_p(.62,.20),_p(.84,.215),_p(.76,.33),_p(.5,.28),_p(.24,.33)],dark_c.lightened(.08),1.8)
	# 外套翻领与纽扣
	_stroke([_p(.36,.205),_p(.47,.32),_p(.44,.55)],INK,1.8)
	_stroke([_p(.64,.205),_p(.53,.32),_p(.56,.55)],INK,1.8)
	for k in 3:
		_ellipse(_p(.5,.36+k*.065).x,_p(.5,.36+k*.065).y,2.2,2.2,GOLD.darkened(.40),8)
	_stroke([_p(.24,.545),_p(.76,.545)],INK,2.0)
	_stroke([_p(.26,.565),_p(.74,.565)],light_c,1.6)
	# 冷色轮廓光：暗调人物从暗背景里浮出来，不靠亮色块
	_stroke([_p(.64,.205),_p(.82,.225),_p(.80,.36),_p(.76,.565)],_rim,2.0)
	_stroke([_p(.18,.225),_p(.20,.36),_p(.24,.565)],Color("c9d8e6",.10),1.6)
	# ---- 头部（独立绕颈转动） ----
	_head(base,skin_c,hair_c,cloth_c)
	# ---- 前侧腿 / 裙摆 ----
	if legged:
		var leg_fu=_limb(base,_p(.60,.545),_p(.605,.775),w*.085,cloth_c,_p(.60,.545),leg_f)
		var shin_fu=_limb(leg_fu,_p(.605,.775),_p(.605,.965),w*.070,cloth_c,_p(.605,.775),shin_f)
		_shoe(shin_fu,.605,.965,INK.lightened(.06),false)
	else:
		_skirt(base,cloth_c,false)
	# ---- 前侧手臂 ----
	var arm_fu=_limb(base,_p(.85,.235),_p(.885,.385),w*.055,cloth_c,_p(.85,.235),arm_f)
	_limb(arm_fu,_p(.885,.385),_p(.90,.535),w*.047,cloth_c,_p(.885,.385),fore_f)
	# ---- 动作特效 ----
	if pose_name=="knife" and pose_weight>.1:
		draw_set_transform_matrix(base)
		var hp=_p(.90,.52)
		_stroke([Vector2(hp.x,hp.y),Vector2(hp.x+face*26,hp.y-h*.19)],Color("cfe2e8",.9*pose_weight),5.0)
		_ellipse(hp.x+face*26,hp.y-h*.19,4,4,Color("eaf6fa",.9*pose_weight),8)
	if pose_name=="act" and pose_weight>.1:
		draw_set_transform_matrix(base)
		var hp=_p(.90,.52)
		for i in 3:_ellipse(hp.x+i*11,hp.y-i*8,3.2-i*.6,3.2-i*.6,Color(GOLD.r,GOLD.g,GOLD.b,.6*pose_weight),8)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _skirt(base:Transform2D,col:Color,back:bool):
	# 整片下摆柔体摆动：连续条带位移，不撕开裙摆
	var count=14
	draw_set_transform_matrix(base)
	var sway=sin(phase)*.022+sin(t*1.1)*.014+lean*.2
	var c=col.darkened(.26) if back else col
	var u0=.22 if back else .46
	var u1=.54 if back else .78
	for i in count:
		var va=.50+.46*i/float(count)
		var vb=.50+.46*(i+1)/float(count)
		var frac=(va-.50)/.46
		var off=sway*frac*_h*.42
		var a=_p(u0,va);var b=_p(u1,va)
		var a2=_p(u0-.03*frac,vb);var b2=_p(u1+.03*frac,vb)
		_shape([Vector2(a.x+off,a.y),Vector2(b.x+off,b.y),Vector2(b2.x+off*1.06,b2.y),Vector2(a2.x+off*1.06,a2.y)],c if i%2==0 else c.darkened(.05),0.0)
	for k in 4:
		var u=u0+(u1-u0)*(k+.5)/4.0
		var a=_p(u,.54);var b=_p(u,.955)
		var off=sway*_h*.42
		_stroke([Vector2(a.x,a.y),Vector2(b.x+off*.9,b.y)],c.darkened(.30),1.8)
	_stroke([_p(u0-.012,.95),_p(u1+.012,.95)],INK,2.2)

func _head(base:Transform2D,skin:Color,hair:Color,cloth_c:Color):
	_in_head=true
	var ht=head_tilt+sin(t*1.6)*.012+(.035 if blink>.5 else 0.0)
	draw_set_transform_matrix(_xf(base,_p(.5,.29),ht))
	_shape([_p(.45,.13),_p(.55,.13),_p(.55,.29),_p(.45,.29)],skin.darkened(.24),1.5)
	var fc=_p(.5,.105)
	_ellipse(fc.x,fc.y,_w*.135,_h*.062,skin,16,1.9)
	_shape([_p(.385,.10),_p(.615,.10),_p(.58,.175),_p(.5,.192),_p(.42,.175)],skin,0.0)
	_shape([_p(.585,.05),_p(.625,.10),_p(.58,.17),_p(.5,.19),_p(.54,.10)],skin.darkened(.24),0.0)
	# 眉骨与眼窝阴影：让暗调面部有结构，而不是一块亮色椭圆
	_shape([_p(.39,.085),_p(.61,.085),_p(.60,.125),_p(.40,.125)],Color(0,0,0,.14),0.0)
	_stroke([_p(.45,.183),_p(.5,.188),_p(.55,.183)],_rim,1.3)
	var eye=Color(CHAR[who].eye).darkened(.25)
	for u in [.44,.56]:
		_stroke([_p(u-.024,.094),_p(u+.022,.091)],hair.lightened(.10),1.6)
		if blink>.5:
			_stroke([_p(u-.022,.110),_p(u+.022,.110)],INK,1.8)
		else:
			_ellipse(_p(u,.112).x,_p(u,.112).y,3.8,2.0,Color("a8cfe0",.48),10)
			_ellipse(_p(u,.112).x,_p(u,.112).y,1.6,1.8,eye.darkened(.55),10)
	_stroke([_p(.5,.118),_p(.494,.138),_p(.504,.141)],skin.darkened(.34),1.3)
	var mouth=Color("8c5a58") if who!="裂面怨影" else Color("7a2830")
	_stroke([_p(.478,.160),_p(.5,.162),_p(.522,.160)],mouth,1.6)
	_hair(hair,cloth_c)
	if acc()=="glass":
		for u in [.44,.56]:
			_stroke(_ellipse_pts(_p(u,.112).x,_p(u,.112).y,9.5,7.5,12),Color("9fb4bd",.7),1.6)
		_stroke([_p(.48,.112),_p(.52,.112)],Color("9fb4bd",.65),1.6)
	if acc()=="crack":
		_stroke([_p(.57,.055),_p(.55,.10),_p(.60,.14),_p(.565,.185)],Color(BLOOD.r,BLOOD.g,BLOOD.b,.7),1.5)
		_stroke([_p(.55,.10),_p(.49,.12)],Color(BLOOD.r,BLOOD.g,BLOOD.b,.42),1.2)
	# 头部冷色轮廓光
	_stroke([_p(.63,.055),_p(.635,.11),_p(.59,.17)],_rim,1.6)
	_in_head=false

func _hair(hair:Color,cloth_c:Color):
	var hi=hair.lightened(.14)
	match acc():
		"suit","glass":
			_shape([_p(.33,.105),_p(.35,.045),_p(.42,.012),_p(.60,.012),_p(.67,.045),_p(.68,.115),_p(.635,.075),_p(.58,.055),_p(.48,.068),_p(.39,.05),_p(.355,.125)],hair,1.8)
			for k in 4:_stroke([_p(.40+k*.055,.02),_p(.43+k*.055,.062)],hi,1.4)
		"pony":
			_shape([_p(.33,.11),_p(.35,.04),_p(.45,.012),_p(.62,.012),_p(.68,.05),_p(.67,.12),_p(.62,.07),_p(.45,.062),_p(.36,.13)],hair,1.8)
			_shape([_p(.66,.05),_p(.79,.08),_p(.83,.24),_p(.76,.30),_p(.70,.19)],hair,1.7)
			_stroke([_p(.72,.09),_p(.78,.25)],hi,1.6)
		"bob":
			_shape([_p(.31,.13),_p(.33,.04),_p(.45,.01),_p(.60,.01),_p(.69,.04),_p(.70,.19),_p(.645,.18),_p(.62,.07),_p(.40,.07),_p(.355,.19),_p(.30,.19)],hair,1.8)
			_stroke([_p(.40,.03),_p(.36,.17)],hi,1.6)
		"kid":
			_shape([_p(.32,.10),_p(.35,.03),_p(.47,.01),_p(.61,.02),_p(.69,.06),_p(.68,.18),_p(.64,.09),_p(.36,.09),_p(.33,.18)],hair,1.8)
			_stroke([_p(.38,.075),_p(.64,.075)],hi,2.0)
		"bun":
			_shape([_p(.34,.10),_p(.37,.035),_p(.49,.012),_p(.63,.035),_p(.66,.11),_p(.61,.07),_p(.39,.07)],hair,1.8)
			_ellipse(_p(.5,.005).x,_p(.5,.005).y,15,13,hair,14,2.0)
			_stroke(_ellipse_pts(_p(.5,.005).x,_p(.5,.005).y,9,8,12),hi,1.4)
		"long","crack":
			_shape([_p(.30,.10),_p(.33,.03),_p(.46,.008),_p(.62,.01),_p(.70,.05),_p(.73,.34),_p(.66,.34),_p(.64,.08),_p(.38,.08),_p(.34,.34),_p(.27,.34)],hair,1.8)
			for k in 3:_stroke([_p(.32+k*.02,.09),_p(.30+k*.01,.33)],hi,1.4)
			if acc()=="crack":
				for k in 4:_stroke([_p(.36+k*.09,.02),_p(.31+k*.10,.12)],hi.darkened(.1),1.6)
		"pale":
			_shape([_p(.31,.11),_p(.34,.03),_p(.48,.01),_p(.66,.025),_p(.71,.10),_p(.70,.32),_p(.63,.32),_p(.62,.075),_p(.44,.09),_p(.36,.06),_p(.32,.30),_p(.26,.30)],hair,1.8)
			for k in 4:_stroke([_p(.40+k*.06,.025),_p(.36+k*.07,.08)],hi,1.6)
		"shawl":
			_shape([_p(.29,.12),_p(.32,.03),_p(.46,.008),_p(.62,.012),_p(.71,.05),_p(.72,.21),_p(.66,.20),_p(.63,.075),_p(.38,.075),_p(.34,.20),_p(.28,.21)],hair,1.8)
			for k in 5:_ellipse(_p(.34+k*.08,.035).x,_p(.34+k*.08,.035).y,10,9,hair,12)
		"apron":
			_shape([_p(.33,.10),_p(.36,.03),_p(.48,.012),_p(.62,.03),_p(.67,.10),_p(.64,.075),_p(.38,.07)],hair,1.8)
			_shape([_p(.64,.07),_p(.73,.12),_p(.75,.29),_p(.68,.28),_p(.65,.15)],hair,1.7)
			_stroke([_p(.36,.045),_p(.63,.045)],Color("b2a184",.8),2.4)
