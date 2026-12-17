extends SceneTree
# ---------------------------------------------------------------------------
# 真人操作手感 / 动态画面回放（文档 7.1 真实节点架构验收）
# 验证：CharacterBody2D 物理落地、Area2D 交互检测、Camera2D 跟随、五层视差差速、
# 12 名角色分部件骨架的逐帧关节变化与动作姿态、场景像素级帧差。
# 运行：Godot_v4.8-stable_win64_console.exe --path . --script tests/motion_replay.gd
# ---------------------------------------------------------------------------
const DT=1.0/60.0
const OUT_DIR="res://dist/motion_replay/"
const REPORT="res://dist/motion_replay_report.txt"

var g
var logs: Array[String]=[]
var fails=0
var n=0

func _init():
	call_deferred("run")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	g=Node2D.new()
	g.set_script(preload("res://core/game.gd"))
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.s.meta.quiet=true
	await test_nodes()
	await test_rigs()
	await test_walk_and_parallax()
	await test_pixel_motion()
	await test_action_frames()
	var f=FileAccess.open(ProjectSettings.globalize_path(REPORT),FileAccess.WRITE)
	var lines=["==== 动态画面 / 真实节点回放 ====",""]
	for l in logs:lines.append(l)
	lines.append("")
	lines.append("总计 %d 项，失败 %d 项。"%[logs.size(),fails])
	f.store_string("\n".join(lines))
	f.close()
	print("MOTION REPLAY: %d checks, %d failures"%[logs.size(),fails])
	g.free()
	quit(1 if fails>0 else 0)

func key(k: int,pressed: bool):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=pressed
	e.echo=false
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	g._input(e)

func step(frames: int):
	for _i in frames:g._process(DT)

func shot(name: String) -> Image:
	step(1)
	await process_frame
	await RenderingServer.frame_post_draw
	var im=get_root().get_texture().get_image()
	if name!="":im.save_png(ProjectSettings.globalize_path(OUT_DIR+name+".png"))
	return im

func rec(label: String,ok: bool,detail: String):
	n+=1
	if not ok:fails+=1
	logs.append("%s %02d %-26s | %s"%["FAIL" if not ok else "PASS",n,label,detail])

func sig_delta(a: Array,b: Array) -> float:
	var d=0.0
	for i in mini(a.size(),b.size()):d+=absf(float(a[i])-float(b[i]))
	return d

# 像素级帧差：返回 [平均绝对差(0-255), 变化像素占比]
func frame_diff(a: Image,b: Image,r: Rect2i) -> Array:
	var total=0.0
	var changed=0
	var count=0
	for y in range(r.position.y,r.position.y+r.size.y,2):
		for x in range(r.position.x,r.position.x+r.size.x,2):
			var ca=a.get_pixel(x,y)
			var cb=b.get_pixel(x,y)
			var d=(absf(ca.r-cb.r)+absf(ca.g-cb.g)+absf(ca.b-cb.b))/3.0
			total+=d
			if d>.015:changed+=1
			count+=1
	return [total/maxf(count,1)*255.0,float(changed)/maxf(count,1)]

func test_nodes():
	step(3)
	var a=g.art
	rec("节点_主角物理体",a.body is CharacterBody2D,"type=%s pos=%s"%[a.body.get_class(),str(a.body.position)])
	rec("节点_地面静态体",a.ground is StaticBody2D,"type=%s"%a.ground.get_class())
	rec("节点_镜头",a.camera is Camera2D and a.camera.enabled,"type=%s enabled=%s"%[a.camera.get_class(),str(a.camera.enabled)])
	rec("节点_交互区",a.areas.size()==6 and a.areas[0] is Area2D and a.areas[0].monitoring,"areas=%d"%a.areas.size())
	rec("节点_动态光照",a.lamp is PointLight2D and a.beam is PointLight2D,"lamp=%s beam=%s"%[a.lamp.get_class(),a.beam.get_class()])
	rec("节点_遮光体",a.occluder is LightOccluder2D and a.occluder.occluder!=null,"occluder=%s poly=%d"%[a.occluder.get_class(),a.occluder.occluder.polygon.size()])
	rec("节点_CanvasTexture",a.canvas_tex is CanvasTexture and a.material_sprite.texture is CanvasTexture,"diffuse=%s normal=%s specular=%s"%[str(a.canvas_tex.diffuse_texture!=null),str(a.canvas_tex.normal_texture!=null),str(a.canvas_tex.specular_texture!=null)])
	rec("节点_五层视差",a.layers.size()==5 and a.layers[0] is Parallax2D,"scales=%s"%str(a.PARALLAX))
	rec("节点_角色骨架",a.actor_hero.has_method("joint_signature") and a.actor_npc.has_method("joint_signature"),"hero=%s npc=%s"%[a.actor_hero.get_class(),a.actor_npc.get_class()])
	rec("物理_落地",absf(a.body.position.y-844.0)<4.0,"y=%.2f on_floor=%s vel=%s"%[a.body.position.y,str(a.body.is_on_floor()),str(a.body.velocity)])
	var e0=a.lamp.energy
	var p0=a.beam.position.x
	step(30)
	rec("光照_动态变化",absf(a.lamp.energy-e0)>.005 and absf(a.beam.position.x-p0)>.01,"energy %.3f→%.3f beam %.1f→%.1f"%[e0,a.lamp.energy,p0,a.beam.position.x])

func test_rigs():
	var a=g.art
	var rig=a.actor_hero
	var names=["林微","苏棠","沈曼","夏小满","知夏","安安","许清欢","纪绯","白瑾","周晚晴","裂面怨影","陆沉"]
	var all_ok=true
	var detail=""
	for nm in names:
		rig.setup(nm)
		rig.tick(DT,0,false,1,0.0)
		var s0=rig.joint_signature()
		step(24)
		var s1=rig.joint_signature()
		var d=sig_delta(s0,s1)
		if rig.who!=nm or d<.02:all_ok=false
		detail+="%s:%.3f "%[nm,d]
	rec("骨架_12角色待机动画",all_ok,detail)
	rig.setup("陆沉")
	rig.tick(DT,0,false,1,0.0)
	var idle=rig.joint_signature()
	var poses=["act","knife","scared","dodge","down","talk"]
	var pose_ok=true
	var pd=""
	for p in poses:
		rig.pose(p,1.0)
		step(10)
		var d=sig_delta(idle,rig.joint_signature())
		if d<.15:pose_ok=false
		pd+="%s:%.2f "%[p,d]
	rec("骨架_六种关键动作",pose_ok,pd)
	rig.pose("idle",0.0)
	rig.pose_weight=0.0
	var blink_seen=false
	var last=0.0
	var bmin=1e9
	var bmax=-1e9
	for i in 360:
		step(1)
		if absf(rig.blink-last)>.5:blink_seen=true
		last=rig.blink
		bmin=minf(bmin,rig.breath)
		bmax=maxf(bmax,rig.breath)
	rec("骨架_眨眼与呼吸",blink_seen and bmax-bmin>2.0,"blink=%s 呼吸幅度=%.2f"%[str(blink_seen),bmax-bmin])

func test_walk_and_parallax():
	var a=g.art
	g.demo_start()
	step(2)
	var cam0=g.cam
	var bx0=a.body.position.x
	var legs=[]
	key(KEY_D,true)
	for i in 125:
		step(1)
		legs.append(a.actor_hero.leg_f)
	key(KEY_D,false)
	step(2)
	await process_frame
	var amp=0.0
	for v in legs:amp=maxf(amp,absf(v))
	rec("行走_摆腿幅度",amp>.12,"leg_f 峰值=%.3f（待机约 0）"%amp)
	rec("行走_物理体位移",a.body.position.x-bx0>100.0,"x %.1f→%.1f"%[bx0,a.body.position.x])
	rec("行走_镜头跟随",a.camera.position.x-(cam0+960)>100.0 and is_equal_approx(a.camera.position.x,g.cam+960),"camera.x %.1f→%.1f (cam %.1f→%.1f)"%[cam0+960,a.camera.position.x,cam0,g.cam])
	var xs=[]
	for i in 5:xs.append(a.layers[i].position.x)
	var uniq={}
	for x in xs:uniq[snappedf(x,.1)]=true
	rec("视差_五层差速",uniq.size()>=4 and is_equal_approx(xs[2],xs[3]),"offsets=%s 不同速率=%d"%[str(xs),uniq.size()])
	rec("视差_系数一致",is_equal_approx(xs[0],-g.cam*0.15) and is_equal_approx(xs[4],-g.cam*1.3),"cam=%.1f far=%.1f front=%.1f"%[g.cam,xs[0],xs[4]])
	var area_on=false
	for i in a.areas.size():
		if a.area_inside.get(i,false):area_on=true
	rec("交互_Area2D检测",area_on or a.targets.size()>0,"inside=%s targets=%s"%[str(a.area_inside),str(a.targets)])

func test_pixel_motion():
	var a=g.art
	g.demo_start()
	key(KEY_D,true)
	step(12)
	var im1=await shot("01_行走帧A")
	var im2=await shot("02_行走帧B")
	key(KEY_D,false)
	# 人物区域（窗口坐标，主角约在 x=200~420）与无 UI 的背景区域
	var hero_r=Rect2i(110,180,420,320)
	var bg_r=Rect2i(700,120,400,260)
	var dh=frame_diff(im1,im2,hero_r)
	var db=frame_diff(im1,im2,bg_r)
	rec("画面_人物逐帧变化",dh[0]>.35 and dh[1]>.01,"人物区域平均差=%.2f 变化像素=%.1f%%"%[dh[0],dh[1]*100])
	# 背景是氛围级轻动（扫光/粒子/纸屑/钟摆），人物是主动作；两者都要有逐帧变化
	rec("画面_场景逐帧变化",db[0]>.05 and db[1]>.002,"背景区域平均差=%.2f 变化像素=%.1f%%"%[db[0],db[1]*100])
	rec("画面_人物为主运动",dh[0]>db[0]*5 and dh[1]>db[1]*3,"人物/背景 平均差 %.2f / %.2f，变化面积 %.1f%% / %.1f%%"%[dh[0],db[0],dh[1]*100,db[1]*100])

func test_action_frames():
	g.s.fresh()
	g.s.go("coffee")
	g.old_room=""
	g.enter()
	g.begin()
	await shot("03_行动页_骨架双人")
	rec("行动页_双人可见",g.art.actor_hero.visible and g.art.actor_npc.visible,"hero=%s npc=%s"%[str(g.art.actor_hero.visible),str(g.art.actor_npc.visible)])
	g.art.pose_hero("scared",1.0)
	g.art.pose_npc("knife",1.0)
	step(12)
	await shot("04_受惊与举刀")
	rec("动作_双人姿态切换",g.art.actor_hero.pose_name=="scared" and g.art.actor_npc.pose_name=="knife","hero=%s npc=%s"%[g.art.actor_hero.pose_name,g.art.actor_npc.pose_name])
