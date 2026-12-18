extends Node2D
# ---------------------------------------------------------------------------
# 插画资源分层骨架（Spine 式 cut-out puppet 的 Godot 实现）
#
# 资源由 tools/make_art.gd 按 Art Bible 统一加工，运行时只做加载与骨骼变换：
#   art/actors/<name>.png        规范化整图（统一基线、色板、冷色轮廓光）
#   art/parts/<name>_<part>.png  互补软遮罩部件（head / torso / legL / legR）
# 角色与背景分离管线（参照 Spiritfarer）：角色保持自身固有色与轮廓光，
# 不吃背景环境光；背景单独做环境分级。
#
# 关键取舍：整张高精插画不再被切成 11 个矩形块分别旋转采样（那是糊与毛边的
# 根源），改为 4 个大部件层、各层只做小角度 FK 变换；主要动作由整体变换
# （起伏/倾斜/呼吸/转身挤压/落地压缩）承担，边缘永远干净。
# 姿态由 tick(dt, state) 显式驱动（而非 _process），逐帧回放可复现。
# 对外接口与关节变量保持完全一致，stage / game / 回放断言零改动。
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
const LEGGED=["suit","glass","pony","bob","kid","pale"]
const BODY_H=600.0
# 资源规格（与 tools/make_art.gd 一致）
const AW=320.0
const AH=780.0
const FOOT=752.0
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
var _skin_c=SKIN
var _rim=Color("9fc4d8",.28)

func setup(name_: String, sc=1.0):
	who=name_ if name_ in CHAR else "陆沉"
	height_scale=sc
	queue_redraw()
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
	if not _cache.has(key):_cache[key]=load("res://art/actors/%s.png"%key)
	return _cache[key]
func _part(p:String):
	var key=FILE.get(who,"luchen")+"_"+p
	if not _cache.has(key):_cache[key]=load("res://art/parts/%s.png"%key)
	return _cache[key]

# ---- 绘制工具 -------------------------------------------------------------
func _v(pts:Array)->PackedVector2Array:
	var a=PackedVector2Array()
	for p in pts:a.append(p)
	return a
func _ellipse(cx:float,cy:float,rx:float,ry:float,col:Color,n:=16):
	var a=[]
	for i in n:
		var ang=TAU*i/float(n)
		a.append(Vector2(cx+cos(ang)*rx,cy+sin(ang)*ry))
	draw_colored_polygon(_v(a),col)
func _stroke(pts:Array,col:Color,width:=2.0):
	draw_polyline(_v(pts),col,width,true)
func _xf(base:Transform2D,pivot:Vector2,angle:float)->Transform2D:
	return base*Transform2D(angle,Vector2.ONE,0.0,pivot)*Transform2D(0.0,Vector2.ONE,0.0,-pivot)

# ---- 分层骨架绘制 ---------------------------------------------------------
func _draw():
	var s=BODY_H/AH*height_scale
	var hw=AW*s/2.0
	var rect=Rect2(-hw,-FOOT*s,AW*s,AH*s)
	_w=hw*2.0;_h=BODY_H*height_scale
	var sy=1.0-squash/160.0
	var base=Transform2D(lean,Vector2(face*flip,sy),0.0,Vector2(0,bob))
	# 落地接触阴影与背后柔光（不随身体倾斜）
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var sh=1.0-bob/260.0
	_ellipse(0,-1,hw*.62*sh,9.0*sh,Color(0,0,0,.44))
	_ellipse(0,2,hw*.40*sh,2.6*sh,Color("9fc4d8",.075))
	for i in 6:
		_ellipse(0,-_h*.46,_h*(.24+i*.032),_h*(.33+i*.032),Color(.55,.7,.86,.010))
	# 关节角转成小幅部件变换：软遮罩重叠带负责吸收位移，不产生撕裂
	var hip=Vector2(0,-_h*.365)
	var neck=Vector2(0,-_h*.714)
	var la=clampf(leg_b*.085,-.075,.075)
	var ra=clampf(leg_f*.085,-.075,.075)
	var step_l=clampf(leg_b*5.0,-5.0,5.0)
	var step_r=clampf(leg_f*5.0,-5.0,5.0)
	var torso_a=clampf((arm_f+arm_b)*.018+breath*.001,-.045,.045)
	var head_a=clampf(head_tilt*.55,-.075,.075)
	# 后侧腿 -> 前侧腿 -> 躯干 -> 头（互补 alpha，和恒为 1）
	draw_set_transform_matrix(_xf(base,hip,la)*Transform2D(0.0,Vector2.ONE,0.0,Vector2(0,step_l)))
	draw_texture_rect(_part("legL"),rect,false)
	draw_set_transform_matrix(_xf(base,hip,ra)*Transform2D(0.0,Vector2.ONE,0.0,Vector2(0,step_r)))
	draw_texture_rect(_part("legR"),rect,false)
	draw_set_transform_matrix(_xf(base,hip,torso_a)*Transform2D(0.0,Vector2(1.0,1.0+breath/900.0),0.0,Vector2(0,-breath*.12)))
	draw_texture_rect(_part("torso"),rect,false)
	var hs=1.0-(.014 if blink>.5 else 0.0)
	draw_set_transform_matrix(_xf(base,neck,head_a)*Transform2D(0.0,Vector2(1.0,hs),0.0,Vector2(0,0)))
	draw_texture_rect(_part("head"),rect,false)
	# 动作特效（举刀、行动反馈）叠在骨架之上
	draw_set_transform_matrix(base)
	var hp=Vector2(face*hw*.72,-_h*.48)
	if pose_name=="knife" and pose_weight>.1:
		_stroke([hp,hp+Vector2(face*30,-_h*.19)],Color("cfe2e8",.9*pose_weight),5.0)
		_ellipse(hp.x+face*30,hp.y-_h*.19,4,4,Color("eaf6fa",.9*pose_weight),10)
	if pose_name=="act" and pose_weight>.1:
		for i in 3:_ellipse(hp.x+i*11,hp.y-i*8,3.2-i*.6,3.2-i*.6,Color(GOLD.r,GOLD.g,GOLD.b,.6*pose_weight),8)
	draw_set_transform_matrix(Transform2D.IDENTITY)
