extends Node2D
# ---------------------------------------------------------------------------
# 世界表现层（文档 7.1 真实节点架构）
#
# CharacterBody2D 主角 + StaticBody2D 地面 + Area2D 交互区 + Camera2D 镜头
# 五层 Parallax2D 视差（远景/雨幕、墙面门窗、家具镜面、角色层、前景遮挡）
# CanvasTexture 材质（漫反射 + 法线 + 高光）+ PointLight2D / LightOccluder2D
# 人物由 art/rig.gd 的分部件实时骨架绘制，不再是静态立绘贴片。
#
# 对外保持 room/who/hero/npc/mode/talkMode/covers/phase/lens/clock/
# walking/face/motion/CHAR/bust_raw()/bust()/person() 等旧接口，
# core/game.gd 的状态机与选项语义完全不变。
# ---------------------------------------------------------------------------
const Rig=preload("res://art/rig.gd")
const INK=Color("080e17")
const BLOOD=Color("b63637")
const SKIN=Color("e6bc9c")
const GOLD=Color("d5ae72")
const PAPER=Color("f0e6d1")
const GROUND=844.0
const CHAR=Rig.CHAR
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
const PARALLAX=[0.15,0.5,1.0,1.0,1.3]   # 五层视差系数（文档 7.1）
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
# ---- 真实节点 ----
var body: CharacterBody2D
var ground: StaticBody2D
var camera: Camera2D
var areas=[]
var area_inside={}
var lamp: PointLight2D
var beam: PointLight2D
var occluder: LightOccluder2D
var canvas_tex: CanvasTexture
var material_sprite: Sprite2D
var layers=[]
var painters=[]
var actor_hero
var actor_npc
var title_rig
var targets=[]
var acting=false
var danger=0.0
var shake=0.0
var cam_now=0.0
var hero_lock=0.0
var npc_lock=0.0
var _tex={}

func _ready():
	_build_world()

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
# ---- 低层绘制（cv 可指定画布，供各视差层复用） ----
func rc(cv,x,y,w,h,c):cv.draw_rect(Rect2(x,y,w,h),c)
func ln(cv,x,y,a,b,c,w=2):cv.draw_line(Vector2(x,y),Vector2(a,b),c,w,true)
func pg(cv,points,c):
	var vs=PackedVector2Array()
	for i in range(0,points.size(),2):vs.append(Vector2(points[i],points[i+1]))
	cv.draw_colored_polygon(vs,c)
func disc(cv,x,y,r,c):cv.draw_circle(Vector2(x,y),r,c,true,-1,true)
func arc(cv,x,y,r,a,b,c,w=2):cv.draw_arc(Vector2(x,y),r,a,b,32,c,w,true)
func glow(cv,x,y,r,c):
	for i in range(16,0,-1):disc(cv,x,y,r*i/16.0,Color(c.r,c.g,c.b,.016))
func box(x,y,w,h,c):rc(self,x,y,w,h,c)
func l(x,y,a,b,c,w=2):ln(self,x,y,a,b,c,w)
func poly(points,c):pg(self,points,c)
func dot(x,y,r,c):disc(self,x,y,r,c)
# ---- 世界构建 -------------------------------------------------------------
func _build_world():
	# 地面：真实静态碰撞体（顶部 y=844 与角色脚底一致）
	ground=StaticBody2D.new()
	ground.name="Ground"
	var gs=CollisionShape2D.new()
	var grect=RectangleShape2D.new()
	grect.size=Vector2(4200,120)
	gs.shape=grect
	gs.position=Vector2(1200,GROUND+60)
	ground.add_child(gs)
	add_child(ground)
	# 主角：CharacterBody2D + 胶囊碰撞，重力与地面接触交给 move_and_slide
	body=CharacterBody2D.new()
	body.name="HeroBody"
	body.motion_mode=CharacterBody2D.MOTION_MODE_GROUNDED
	body.position=Vector2(hero,GROUND)
	var cs=CollisionShape2D.new()
	var cap=CapsuleShape2D.new()
	cap.radius=26
	cap.height=400
	cs.shape=cap
	cs.position=Vector2(0,-200)
	body.add_child(cs)
	add_child(body)
	# 镜头：Camera2D（anchor=DRAG_CENTER，故位置为视口中心）
	camera=Camera2D.new()
	camera.name="MainCamera"
	camera.enabled=true
	camera.position_smoothing_enabled=false
	camera.position=Vector2(960,540)
	add_child(camera)
	# 交互区池：Area2D 检测真实碰撞体进出
	for i in 6:
		var a=Area2D.new()
		a.name="InteractArea%d"%i
		a.monitoring=true
		a.collision_mask=1
		var ash=CollisionShape2D.new()
		var sh=CircleShape2D.new()
		sh.radius=118
		ash.shape=sh
		a.add_child(ash)
		a.position=Vector2(-9999,700)
		a.body_entered.connect(_on_area_entered.bind(i))
		a.body_exited.connect(_on_area_exited.bind(i))
		add_child(a)
		areas.append(a)
		area_inside[i]=false
	# 动态光照与遮光体
	var grad=Gradient.new()
	grad.set_color(0,Color(1,1,1,.95))
	grad.set_color(1,Color(1,1,1,0))
	grad.add_point(.45,Color(1,1,1,.45))
	var gtex=GradientTexture2D.new()
	gtex.gradient=grad
	gtex.width=512
	gtex.height=512
	gtex.fill=GradientTexture2D.FILL_RADIAL
	gtex.fill_from=Vector2(.5,.5)
	gtex.fill_to=Vector2(1,1)
	lamp=PointLight2D.new()
	lamp.name="RoomLight"
	lamp.texture=gtex
	lamp.texture_scale=2.6
	lamp.color=Color("ffd9a0")
	lamp.energy=1.1
	lamp.position=Vector2(960,360)
	add_child(lamp)
	beam=PointLight2D.new()
	beam.name="Flashlight"
	beam.texture=gtex
	beam.texture_scale=1.35
	beam.color=Color("bcd8ea")
	beam.energy=.9
	beam.position=Vector2(hero,520)
	add_child(beam)
	occluder=LightOccluder2D.new()
	occluder.name="BlindsOccluder"
	var op=OccluderPolygon2D.new()
	var poly_pts=PackedVector2Array()
	for i in 7:
		var bx=260+i*208
		poly_pts.append(Vector2(bx,300))
		poly_pts.append(Vector2(bx+38,300))
		poly_pts.append(Vector2(bx+38,560))
		poly_pts.append(Vector2(bx,560))
	op.polygon=poly_pts
	op.closed=true
	occluder.occluder=op
	occluder.occluder_light_mask=1
	add_child(occluder)
	# CanvasTexture：漫反射 + 法线贴图 + 高光贴图（文档 7.1 硬指标）
	canvas_tex=CanvasTexture.new()
	var diffuse=Image.create(256,256,false,Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var v=.12+.05*sin(x*.09)+.04*sin(y*.13)
			diffuse.set_pixel(x,y,Color(v*.62,v*.72,v*.82,1))
	var dit=ImageTexture.create_from_image(diffuse)
	var normal=NoiseTexture2D.new()
	normal.width=256
	normal.height=256
	normal.as_normal_map=true
	normal.bump_strength=6.0
	var spec=GradientTexture2D.new()
	var sg=Gradient.new()
	sg.set_color(0,Color(.35,.35,.35,1))
	sg.set_color(1,Color(.05,.05,.05,1))
	spec.gradient=sg
	spec.width=256
	spec.height=256
	canvas_tex.diffuse_texture=dit
	canvas_tex.normal_texture=normal
	canvas_tex.specular_texture=spec
	canvas_tex.specular_color=Color("b9d2e0")
	canvas_tex.specular_shininess=.65
	material_sprite=Sprite2D.new()
	material_sprite.name="CanvasTextureFloor"
	material_sprite.texture=canvas_tex
	material_sprite.centered=false
	material_sprite.position=Vector2(-300,844)
	material_sprite.scale=Vector2(10.5,.22)
	material_sprite.modulate=Color(1,1,1,.42)
	add_child(material_sprite)
	# 五层视差：Parallax2D 容器 + 独立绘制器（层序由 z_index 固定）
	var fns=["_paint_far","_paint_wall","_paint_props","_paint_actors_layer","_paint_front"]
	var zs=[0,1,2,6,10]
	for i in 5:
		var p=Parallax2D.new()
		p.name="ParallaxLayer%d"%(i+1)
		p.scroll_scale=Vector2(PARALLAX[i],PARALLAX[i])
		p.ignore_camera_scroll=true
		p.z_index=zs[i]
		add_child(p)
		layers.append(p)
		var d=Node2D.new()
		d.name="Painter"
		d.draw.connect(Callable(self,fns[i]))
		p.add_child(d)
		painters.append(d)
	# ④ 角色与实时阴影层（z=4）：骨架节点保持真实世界坐标，与物理体同坐标系
	actor_hero=Rig.new()
	actor_hero.name="HeroRig"
	actor_hero.setup("陆沉")
	actor_hero.position=Vector2(hero,GROUND)
	actor_hero.z_index=4
	add_child(actor_hero)
	actor_npc=Rig.new()
	actor_npc.name="NpcRig"
	actor_npc.setup("林微")
	actor_npc.position=Vector2(npc,GROUND)
	actor_npc.z_index=4
	add_child(actor_npc)

func make_title_rig():
	# 标题页装饰也用会呼吸的活角色，而非静态立绘
	title_rig=Rig.new()
	title_rig.setup("陆沉")
	title_rig.position=Vector2(1500,1180)
	title_rig.scale=Vector2(1.35,1.35)
	return title_rig

func _on_area_entered(_b,i):area_inside[i]=true
func _on_area_exited(_b,i):area_inside[i]=false
func set_targets(list):
	targets=[]
	for x in list:targets.append(float(x))
	for i in areas.size():
		if i<targets.size():
			areas[i].position=Vector2(targets[i],GROUND-120)
			areas[i].monitoring=true
		else:
			areas[i].position=Vector2(-9999,GROUND-120)
			area_inside[i]=false
func pose_hero(p,dur=.7):
	# 外部动作反馈（受惊/倒地/闪避）：短暂锁定，避免被自动待机状态立即覆盖
	hero_lock=dur
	if actor_hero:actor_hero.pose(p,dur)
func pose_npc(p,dur=.7):
	npc_lock=dur
	if actor_npc:actor_npc.pose(p,dur)
# ---- 每帧同步：物理、镜头、骨架、视差、光照 ----
func sync_world(hero_x: float,cam: float,dt: float,is_acting:=false,danger_level:=0.0):
	hero=hero_x
	lens=cam
	cam_now=cam
	acting=is_acting
	danger=danger_level
	hero_lock=maxf(0.0,hero_lock-dt)
	npc_lock=maxf(0.0,npc_lock-dt)
	# 镜头跟随 + 受惊/危险时的轻微抖动（减弱动态时关闭）
	var sx=0.0
	var sy=0.0
	if not still and danger>0:
		shake=minf(1.,shake+dt*3.)
		sx=sin(clock*47)*4.2*danger
		sy=cos(clock*39)*3.1*danger
	else:shake=move_toward(shake,0.,dt*2.)
	camera.position=Vector2(cam+960+sx,540+sy)
	# 物理体：x 由横版操作直接驱动，y 交给真实重力与地面碰撞（move_and_slide）
	body.position.x=clampf(hero_x,206,2490)
	body.velocity=Vector2(0,body.velocity.y+1400*dt)
	body.move_and_slide()
	if body.is_on_floor():body.velocity.y=0
	var vis=not talkMode
	actor_hero.visible=vis
	actor_npc.visible=vis and who!="" and who!="陆沉"
	# 主角骨架：动作由玩法状态推导
	var sp=555 if walking and Input.is_key_pressed(KEY_SHIFT) else 337
	if not walking:sp=0
	actor_hero.position=Vector2(hero,body.position.y)
	actor_hero.tick(dt,sp,walking,face,motion,0.0)
	_apply_pose(actor_hero,true)
	# NPC 骨架：独立相位、镜像异常时可延迟/反向（文档 7.1）
	var npc_lag=.0
	if "异化" in room or "电梯" in room or "镜" in room:npc_lag=sin(clock*.6)*.35
	var npc_phase=motion*.85+npc_lag if walking else (motion*.85-npc_lag if npc_lag!=0 else motion*.85)
	actor_npc.setup(who,0.66 if who=="安安" else 1.0)
	actor_npc.position=Vector2(npc+148,GROUND)
	actor_npc.tick(dt,0,false,-1,npc_phase,npc_lag)
	_apply_pose(actor_npc,false)
	if title_rig:title_rig.tick(dt,0,false,1)
	# 灯光动态：吊灯呼吸/闪烁、手电随主角扫动、遮光体随镜头
	var flick=.92+.08*sin(clock*7.3)+.04*sin(clock*19.1)
	lamp.energy=(.34*flick if not still else .32)*(1.0-.3*danger)
	lamp.position=Vector2(cam+960+sin(clock*.8)*26,360+sin(clock*.6)*10)
	beam.energy=.30+(.22 if mode in ["peek","dodge","truck","seal"] else 0.)
	beam.position=Vector2(body.position.x+face*(90+sin(clock*1.4)*34),520)
	occluder.position=Vector2(cam*.35,0)
	material_sprite.position.x=-300+cam*.35
	# 五层视差：按各自系数随镜头差速移动
	for i in layers.size():
		layers[i].position.x=-cam*PARALLAX[i]
		painters[i].queue_redraw()
	queue_redraw()
	if actor_hero:actor_hero.queue_redraw()
	if actor_npc:actor_npc.queue_redraw()
	if title_rig:title_rig.queue_redraw()

func _apply_pose(rig,hero_side: bool):
	if (hero_lock if hero_side else npc_lock)>0:return
	if hero_side:
		if danger>0:rig.pose("dodge",.35)
		elif acting:rig.pose("act",.22)
		elif mode in ["dodge","truck"]:rig.pose("scared",.3)
		elif walking:rig.pose("idle",.05)
		else:rig.pose_name="idle"   # 动作权重平滑回落，不残留上一姿态
	else:
		if mode=="hold":rig.pose("knife",.4)
		elif mode in ["thank","guard","tap","voices","lift","soul","rush"]:rig.pose("talk",.35)
		elif who=="裂面怨影":rig.pose("scared",.3)
		else:rig.pose_name="idle"
# ---- 兼容旧接口：插画仅用于标题氛围/画册/近景，不再充当场景人物 ----
func person(x,y,name_,dir,scale_,step=0.,knife=0.):
	pass
func bust_raw(cv,name_):
	var t=portrait(name_)
	if t==null:return
	var src=Rect2(0,0,t.get_width(),t.get_height()-70)
	var h=1000.0
	var w=h*(src.size.x/src.size.y)
	cv.draw_texture_rect_region(t,Rect2(-w/2,-h/2,w,h),src)
func bust(cv,name_,x,y,scale_=1.0):
	var t=portrait(name_)
	if t==null:return
	var src=Rect2(0,0,t.get_width(),t.get_height()-70)
	var h=930.0
	var w=h*(src.size.x/src.size.y)
	cv.draw_texture_rect_region(t,Rect2(370-w/2,150,w,h),src)
# ---- 镜面（可交互物，带流动高光与异变黑影） ----
func mirror(cv,x,y,w,h,closed=false):
	rc(cv,x-10,y-10,w+20,h+20,Color("4a3b33"))
	rc(cv,x-5,y-5,w+10,h+10,Color("6d5a4c"))
	rc(cv,x,y,w,h,INK if closed else hue.lightened(.25))
	if closed:
		for i in 7:
			var bx=x+w*i/7.0
			ln(cv,bx,y,bx+18,y+h,Color("1c242e"),9)
			ln(cv,bx+4,y,bx+22,y+h,Color("2a3540"),2)
		ln(cv,x,y+6,x+w,y+6,Color("8a725f"),2)
	else:
		var sweep=fmod(clock*.16+x*.0007,1.0)
		var gx=x+w*clampf(sweep,0.,1.)
		pg(cv,[gx-38,y+h,gx+38,y+h,gx+96,y,gx+20,y],Color(1,1,1,.10))
		pg(cv,[x+12,y+h-8,x+w-12,y+h-8,x+w*.72,y+h*.24,x+w*.3,y+h*.24],Color(1,1,1,.05))
		if sin(clock*.7+x)>.48 or "异化" in room or "镜" in room:
			# 镜中黑影：头颅、肩线、垂发与一道红痕，随时间浮动
			var cx=x+w*.52
			var cy=y+h*.34+sin(clock*.9+x)*4
			var rw=w*.15
			var pts=[]
			for i in 20:
				var a=TAU*i/20.0
				pts.append(cx+cos(a)*rw);pts.append(cy+sin(a)*rw*1.25)
			pg(cv,pts,Color("05070b",.94))
			pg(cv,[cx-rw*1.5,cy+rw,cx-rw*.8,cy+rw*1.1,cx-rw*2.1,y+h,cx+rw*2.1,y+h,cx+rw*.8,cy+rw*1.1,cx+rw*1.5,cy+rw],Color("05070b",.94))
			for j in 5:
				ln(cv,cx-rw+j*rw*.4,cy-rw*.8,cx-rw*.6+j*rw*.36,cy+rw*(1.4+j*.2),Color("0a0d14",.8),3)
			ln(cv,cx-rw*.55,cy+rw*.1,cx+rw*.55,cy+rw*.16,BLOOD,2.5)
		arc(cv,x+w*.5,y+h*.5,6,0,TAU,Color("ffffff22"),2)
# ---- 五层绘制 -------------------------------------------------------------
func _paint_far():
	var cv=painters[0]
	var t=bg_texture()
	if t!=null:
		var src=Rect2(0,0,t.get_width(),t.get_height()-70)
		cv.draw_texture_rect_region(t,Rect2(-360,-360,3400,1600),src)
	rc(cv,-600,-300,4600,1700,Color("05070c",.42))
	# 远景楼群剪影与月光栅（随镜头慢速差速）
	for i in 13:
		var bx=i*260-180+sin(clock*.13+i)*3
		var bh=180+absf(sin(i*2.7))*240
		rc(cv,bx,680-bh,168,bh,Color("0c1420",.55))
		for k in 4:
			rc(cv,bx+18+k*36,710-bh+30,12,9,Color("d5ae72",.09+.08*sin(clock*1.4+i+k)))
	glow(cv,1480+sin(clock*.2)*40,220,420,Color("c9d8e6"))
	# 雨幕：随时间下落
	if "雨" in room or "暴雨" in room or "雨夜" in room:
		for j in 180:
			var rx=fmod(j*137.2+clock*68,3400)-200
			var ry=fmod(j*761.1+clock*711,914)
			ln(cv,rx,ry,rx+4,ry+30,Color("badbea",.20))
func _paint_wall():
	var cv=painters[1]
	# 墙面明暗与百叶窗月光栅
	rc(cv,-400,120,3400,730,Color("111a26",.18))
	var flick=.82+.18*sin(clock*3.1)
	for i in 12:
		var bx=-140+i*236
		pg(cv,[bx,180,bx+64,180,bx+236,790,bx+150,790],Color("dfe8ef",(.045+.03*sin(clock*1.3+i))*flick))
	# 扫光带：随时间横移的体积光，保证墙面每帧都在变化
	var sweep=fmod(clock*.075,1.0)
	var sx=-520+sweep*3500
	for k in 12:
		rc(cv,sx-k*22,120,22,730,Color("dfe8ef",.052*(1.0-k/12.0)))
	# 第二道反向扫光，保证场景左右两侧都有连续运动
	var sx2=3200-fmod(clock*.052,1.0)*3500
	for k in 8:
		rc(cv,sx2+k*20,140,20,690,Color("c9d8e6",.034*(1.0-k/8.0)))
	# 吊灯：摆动
	var sw=sin(clock*.8)*.035
	var cx=960+sin(clock*.8)*22
	ln(cv,cx,0,cx,210+sw*80,Color("6b5d4c"),3)
	pg(cv,[cx-72,214+sw*60,cx+72,214+sw*60,cx+46,258+sw*60,cx-46,258+sw*60],Color("3d342c"))
	glow(cv,cx,268+sw*60,340,Color("ffd9a0"))
	disc(cv,cx,262+sw*60,26,Color("ffe6bb",.55*flick))
	# 窗帘：正弦飘动
	for j in 2:
		var base=180+j*1720
		for k in 9:
			var off=sin(clock*.9+k*.6+j)*11
			pg(cv,[base+k*28,150,base+k*28+24,150,base+k*28+34+off,700,base+k*28+8+off,700],Color("202836",.30))
	# 电视雪花 / 水波：确定性伪随机的动态内容
	if "电视" in obj or "屏" in obj or "电梯" in room:
		var seed=int(clock*24)
		for k in 46:
			var v=absf(sin(seed*1.7+k*12.9898)*43758.5453)
			var fx=fmod(v,1.0)*620+1160
			var fy=fmod(v*7.3,1.0)*180+300
			rc(cv,fx,fy,7,4,Color("cfe2e8",.12))
	if "池" in room or "浴" in room:
		for k in 6:
			var wy=730+k*17+sin(clock*1.7+k)*4
			ln(cv,420,wy,1560,wy,Color("9fd0d8",.055),2)
func _paint_props():
	var cv=painters[2]
	var outdoors="街" in room or "口" in room or "巷" in room or "斑马" in room or "校园" in room or "网吧" in room or "旅馆" in room or "出租" in room
	var red="异化" in room or "红玫瑰" in room
	# 货车 QTE：真实位移的机制对象
	if mode in ["truck","dodge"]:
		var tx=2700-phase*1140
		rc(cv,tx,592,790,193,Color("080b10"))
		rc(cv,tx+130,490,465,109,Color("080b10"))
		rc(cv,tx+143,507,161,79,hue)
		for k in 4:rc(cv,tx+322+k*66,514,54,64,Color("d8c7a0",.5))
		disc(cv,tx+138,782,67,Color("080b10"))
		glow(cv,tx,680,200,SKIN)
	# 镜面与家具
	if not talkMode:
		if "电梯" in room:
			for j in 3:mirror(cv,590+j*424,174,387,643)
		elif "杂物" in room or "档案" in room:mirror(cv,1730,263,310,568)
		elif red and "红玫瑰" in room:mirror(cv,2240,197,291,485)
		elif "主卧" in room:mirror(cv,1650,264,244,545)
		elif "旅馆" in room:mirror(cv,1780,250,260,540)
		elif "清吧" in room:mirror(cv,1720,250,280,520)
		elif not outdoors:
			mirror(cv,331,243,218,565,0 in covers)
			mirror(cv,1151,361,302,198,2 in covers)
			mirror(cv,1660,287,197,483,3 in covers)
			mirror(cv,2104,298,247,468,4 in covers)
			# 家具由 AI 背景与 CanvasTexture 地面承担；仅保留已封镜面的视觉反馈
			if 1 in covers:rc(cv,704,757,346,19,Color("080e17"))
	# 交互目标：脉冲光环 + 上下浮动光标（全部随 clock 动）
	for i in targets.size():
		var x=targets[i]
		var pulse=.5+.5*sin(clock*3.2+i*1.3)
		var on=area_inside.get(i,false)
		arc(cv,x,GROUND-6,46+pulse*10,0,TAU,Color(GOLD.r,GOLD.g,GOLD.b,.35+.4*pulse),3)
		var fy=GROUND-96-sin(clock*2.4+i)*11
		pg(cv,[x-11,fy,x+11,fy,x,fy+18],Color(GOLD.r,GOLD.g,GOLD.b,.7 if on else .38))
		glow(cv,x,fy,110,Color(GOLD.r,GOLD.g,GOLD.b))
	# 场景内可动实体：飘落的纸屑 / 灰烬与摆动的钟摆（不依赖镜头）
	for j in 20:
		var px=fmod(j*173.0+clock*92.0,1900)+180
		var py=fmod(j*257.0+clock*54.0,620)+150
		var rot=clock*1.7+j
		pg(cv,[px+cos(rot)*7,py+sin(rot)*4,px+sin(rot)*8,py-cos(rot)*6,px-cos(rot)*7,py-sin(rot)*4,px-sin(rot)*8,py+cos(rot)*6],Color("d9cbb0",.26))
	var ang=sin(clock*1.6)*.42
	var tip=Vector2(1500+sin(ang)*190,190+cos(ang)*190)
	ln(cv,1500,190,tip.x,tip.y,Color("8b7a60",.75),4)
	disc(cv,tip.x,tip.y,14,Color(GOLD.r,GOLD.g,GOLD.b,.62))
	# 家具轻微呼吸（阴影随灯闪）
	rc(cv,420,GROUND-8,2200,10,Color(0,0,0,.20))
func _paint_actors_layer():
	# 角色由 actor_hero / actor_npc 两个真实节点绘制（见 art/rig.gd）
	pass
func _paint_front():
	var cv=painters[4]
	# 前景遮挡：门框/餐桌角/雨滴玻璃，随镜头差速
	for j in 4:
		var fx=j*983-170-lens*.18
		rc(cv,fx,0,34,1100,Color(INK.r,INK.g,INK.b,.26))
	var sway=sin(clock*.55)*6
	pg(cv,[-40,0,86,0,86+sway,1080,-40,1080],Color("0a0f17",.55))
	pg(cv,[1840,0,1960,0,1960,1080,1840+sway,1080],Color("0a0f17",.5))
	# 尘埃 / 纸屑粒子：随时间漂浮
	for j in 110:
		var px=fmod(j*211.7+clock*(18+j%7*4),2300)-120
		var py=fmod(j*389.3+clock*(9+j%5*3),1000)+40
		var a=.14+.26*absf(sin(clock*.8+j))
		disc(cv,px,py,2.2+j%3*.9,Color("e7dcc4",a))
	# 边缘晕影
	for j in 6:
		rc(cv,-600,-300+j*20,4400,20,Color(0,0,0,.05))
		rc(cv,-600,1040-j*20,4400,20,Color(0,0,0,.05))
func _draw():
	# 世界内容全部由五层视差绘制器与角色节点承担
	pass
