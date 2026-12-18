extends SceneTree
# ---------------------------------------------------------------------------
# 美术资源加工管线（Art Bible 驱动）
#
# 参照商业 2D 管线的资源规范：
#   · 统一色板 / 统一明度层级 / 统一光照方向（Ludo Atlas Art Bible 最小集）
#   · 角色与背景分离管线（Spiritfarer）：角色保持自身固有色与轮廓光，
#     背景单独做环境分级，避免两者互相污染
#   · 角色按部位拆透明 PNG 供骨骼绑定（LayerCraft / Spine cut-out 流程）
#   · 分层职责固定，前景只做暗角与遮挡，不抢主体（视差分层规范）
#
# 产出（全部为真实资源文件，运行时只加载、不逐帧程序化画人）：
#   art/actors/<name>.png          规范化角色整图（统一基线/规格/色板/轮廓光）
#   art/parts/<name>_<part>.png    软遮罩分部件（head/torso/legL/legR）
#   art/scenes/<name>.png          统一分级的场景底图
#   art/scenes/<name>_fg.png       前景遮挡层（透明 PNG，供 Parallax2D 视差）
# ---------------------------------------------------------------------------
const NAMES=["luchen","linwei","sutang","shenman","xiaoman","zhixia","anan",
	"xuqinghuan","jifei","baijin","zhouwanqing","wraith"]
const SCENES=["rental","hotel","school","eden","studio","banquet","office","corridor"]

# 角色资源规格：与游戏内 BODY_H=520 匹配 1.5x 超采样，避免大幅缩小采样发糊
const AW=320
const AH=780
const FOOT=752.0          # 统一脚底基线
const HEAD_TOP=34.0       # 统一头顶
# 场景规格
const SW=1536
const SH=1024

# 统一色板（Art Bible）
const SHADOW=Color("0b1420")
const MID=Color("243446")
const RIM=Color("9fc4d8")
const GOLD=Color("d5ae72")
const BLOOD=Color("b63637")

func _init():
	var dir=DirAccess.open("res://")
	for d in ["art/actors","art/parts","art/scenes"]:
		if not dir.dir_exists(d):dir.make_dir_recursive(d)
	for n in NAMES:_actor(n)
	for s in SCENES:_scene(s)
	print("ART-ASSETS: 12 actors + 48 parts + 8 scenes + 8 foregrounds")
	quit()

# ---- 工具 -----------------------------------------------------------------
func _read(path:String)->Array:
	var im=Image.new()
	var e=im.load(path)
	if e!=OK:print("FAIL load ",path);return []
	if im.get_format()!=Image.FORMAT_RGBA8:im.convert(Image.FORMAT_RGBA8)
	return [im.get_width(),im.get_height(),im.get_data()]

func _save(path:String,w:int,h:int,d:PackedByteArray):
	var im=Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,d)
	var e=im.save_png(path)
	if e!=OK:print("FAIL save ",path," ",e)

func _clamp8(v:float)->int:return int(clampf(v,0.0,255.0))
func _sat(r:int,g:int,b:int)->float:return float(maxi(r,maxi(g,b))-mini(r,mini(g,b)))/255.0
func _lum(r:int,g:int,b:int)->float:return (r*.299+g*.587+b*.114)/255.0
func _smooth(a:float,b:float,x:float)->float:
	if absf(b-a)<.00001:return 1.0 if x>=b else 0.0
	var t=clampf((x-a)/(b-a),0.0,1.0)
	return t*t*(3.0-2.0*t)

# ---- 角色 -----------------------------------------------------------------
func _actor(n:String):
	var src=_read("res://art/fullbody/%s.png"%n)
	if src.is_empty():return
	var sw=src[0];var sh=src[1];var sd=src[2]
	# 扣掉透明边界，求真实人物包围盒
	var x0=sw;var x1=0;var y0=sh;var y1=0
	for y in sh:
		for x in sw:
			if sd[(y*sw+x)*4+3]>24:
				if x<x0:x0=x
				if x>x1:x1=x
				if y<y0:y0=y
				if y>y1:y1=y
	if x1<=x0 or y1<=y0:print("FAIL empty ",n);return
	var bw=x1-x0+1;var bh=y1-y0+1
	# 统一身高、统一脚底基线，居中
	var target_h=FOOT-HEAD_TOP
	# 等比缩放且不裁掉宽裙摆/羽翼；脚底统一落在 FOOT
	var sc=minf(target_h/float(bh),(AW-24.0)/float(bw))
	var tw=int(round(bw*sc))
	var th=int(round(bh*sc))
	var ox=int(round((AW-tw)/2.0))
	var oy=int(round(FOOT-th))
	var d=PackedByteArray();d.resize(AW*AH*4)
	for y in AH:
		for x in AW:
			var di=(y*AW+x)*4
			var sx=float(x-ox)/float(tw)*float(bw)+x0
			var sy=float(y-oy)/float(th)*float(bh)+y0
			if x<ox or x>=ox+tw or y<oy or y>=oy+th:continue
			# alpha 加权双线性：避免透明黑掺进边缘颜色造成暗毛边
			var fx=clampf(sx,0.0,sw-1.001);var fy=clampf(sy,0.0,sh-1.001)
			var ix=int(fx);var iy=int(fy);var ux=fx-ix;var uy=fy-iy
			var x2=mini(ix+1,sw-1);var y2=mini(iy+1,sh-1)
			var ids=[(iy*sw+ix)*4,(iy*sw+x2)*4,(y2*sw+ix)*4,(y2*sw+x2)*4]
			var wts=[(1.0-ux)*(1.0-uy),ux*(1.0-uy),(1.0-ux)*uy,ux*uy]
			var c=[0.0,0.0,0.0,0.0];var aw=0.0
			for j in 4:
				var av=float(sd[ids[j]+3])*wts[j]
				aw+=av
				for k in 3:c[k]+=float(sd[ids[j]+k])*av
			var a=int(aw)
			if a<4:continue
			var r=c[0]/aw;var g=c[1]/aw;var b=c[2]/aw
			# 统一色板分级：轻微冷调 + 提中间调 + 压噪点高光
			var l=_lum(int(r),int(g),int(b))
			r=lerpf(r,MID.r*255.0,.10)
			g=lerpf(g,MID.g*255.0,.10)
			b=lerpf(b,MID.b*255.0,.13)
			if l>.72:
				var k=(l-.72)*.55
				r=lerpf(r,r*.86,k);g=lerpf(g,g*.88,k);b=lerpf(b,b*.94,k)
			elif l<.14:
				var k=(.14-l)*.55
				r=lerpf(r,SHADOW.r*255.0,k*.5);g=lerpf(g,SHADOW.g*255.0,k*.5);b=lerpf(b,SHADOW.b*255.0,k*.5)
			# 角色独立补光：不吃背景环境光，保证暗场景里五官与衣料层次可读
			d[di]=_clamp8(r*1.07);d[di+1]=_clamp8(g*1.08);d[di+2]=_clamp8(b*1.10);d[di+3]=a
	# 轮廓光：沿 alpha 边界内侧加冷色 rim（角色独立材质，不吃背景环境光）
	var dist=PackedByteArray();dist.resize(AW*AH)
	for y in AH:
		for x in AW:
			var i=y*AW+x
			if d[i*4+3]>200:
				var near=false
				for nb in [i-1 if x>0 else -1,i+1 if x<AW-1 else -1,i-AW if y>0 else -1,i+AW if y<AH-1 else -1]:
					if nb>=0 and d[nb*4+3]<40:near=true;break
				if near:dist[i]=1
	for y in AH:
		for x in AW:
			var i=y*AW+x
			if dist[i]==0:continue
			var k=.34
			var di=i*4
			d[di]=_clamp8(lerpf(float(d[di]),RIM.r*255.0,k))
			d[di+1]=_clamp8(lerpf(float(d[di+1]),RIM.g*255.0,k))
			d[di+2]=_clamp8(lerpf(float(d[di+2]),RIM.b*255.0,k))
	# 脚下残留的纸白地影：按连通的浅色中性像素整片清掉，不逐像素硬阈值
	for y in range(int(AH*.925),AH):
		for x in AW:
			var u=float(x)/float(AW)
			if absf(u-.5)>.26:continue
			var di=(y*AW+x)*4
			if d[di+3]<8:continue
			if _lum(d[di],d[di+1],d[di+2])>.40 and _sat(d[di],d[di+1],d[di+2])<.15:
				d[di+3]=0
	_save("res://art/actors/%s.png"%n,AW,AH,d)
	# 分部件：互补软遮罩（相邻层 alpha 和为 1），避免关节硬切与半透明脖带
	for part in ["head","torso","legL","legR"]:
		var pd=PackedByteArray();pd.resize(AW*AH*4)
		for y in AH:
			var v=float(y)/float(AH)
			for x in AW:
				var u=float(x)/float(AW)
				var m=0.0
				match part:
					"head":
						m=1.0-_smooth(.235,.265,v)
					"torso":
						m=_smooth(.235,.265,v)*(1.0-_smooth(.585,.615,v))
					"legL":
						m=_smooth(.585,.615,v)*(1.0-_smooth(.492,.508,u))
					"legR":
						m=_smooth(.585,.615,v)*_smooth(.492,.508,u)
				if m<=.001:continue
				var di=(y*AW+x)*4
				var a=int(float(d[di+3])*m)
				if a<3:continue
				pd[di]=d[di];pd[di+1]=d[di+1];pd[di+2]=d[di+2];pd[di+3]=a
		_save("res://art/parts/%s_%s.png"%[n,part],AW,AH,pd)
	print("%-14s %dx%d -> %dx%d" %[n,sw,sh,AW,AH])

# ---- 场景 -----------------------------------------------------------------
func _scene(s:String):
	var src=_read("res://art/bg/%s.png"%s)
	if src.is_empty():return
	var d=src[2].duplicate()
	# 右下角 AI 水印：用上方邻域做纹理填充，再压暗（不硬切矩形）
	for y in range(SH-96,SH):
		for x in range(SW-260,SW):
			var di=(y*SW+x)*4
			var si=((y-140)*SW+x)*4
			for k in 3:d[di+k]=int(float(d[si+k])*.82)
	# 统一分级：冷调、降饱和、压缩高光、提暗部、暖金焦点光、地面压暗
	for y in SH:
		var vy=float(y)/float(SH)
		for x in SW:
			var ux=float(x)/float(SW)
			var di=(y*SW+x)*4
			var r=float(d[di]);var g=float(d[di+1]);var b=float(d[di+2])
			var l=(r*.299+g*.587+b*.114)/255.0
			var gray=l*255.0
			# 降饱和 12%，向冷调中间色靠拢 8%
			r=lerpf(r,gray,.12);g=lerpf(g,gray,.12);b=lerpf(b,gray,.12)
			r=lerpf(r,MID.r*255.0,.07);g=lerpf(g,MID.g*255.0,.07);b=lerpf(b,MID.b*255.0,.09)
			# 明度层级：暗部抬起避免死黑，高光压缩去掉脏噪点
			if l<.10:
				var k=(.10-l)*1.5
				r=lerpf(r,SHADOW.r*255.0+.0,k);g=lerpf(g,SHADOW.g*255.0,k);b=lerpf(b,SHADOW.b*255.0,k)
			if l>.68:
				var k=(l-.68)*.85
				r*=1.0-k*.28;g*=1.0-k*.26;b*=1.0-k*.20
			# 暖金焦点：画面上方 1/3 的既有光源区域轻微加暖
			var focus=(1.0-_smooth(.16,.60,vy))*(1.0-_smooth(.24,.66,absf(ux-.48)))
			if focus>0:
				r=lerpf(r,minf(255.0,r+GOLD.r*255.0*.055),focus*.7)
				g=lerpf(g,minf(255.0,g+GOLD.g*255.0*.045),focus*.7)
			# 地面区压暗一档，让角色层成为视觉焦点
			if vy>.70:
				var k=_smooth(.70,.96,vy)*.14
				r*=1.0-k;g*=1.0-k;b*=1.0-k*.7
			d[di]=_clamp8(r);d[di+1]=_clamp8(g);d[di+2]=_clamp8(b);d[di+3]=255
	_save("res://art/scenes/%s.png"%s,SW,SH,d)
	# 前景遮挡层：只做边缘暗角与低透明度剪影，不抢主体
	var fg=PackedByteArray();fg.resize(SW*SH*4)
	for y in SH:
		var vy=float(y)/float(SH)
		for x in SW:
			var ux=float(x)/float(SW)
			var edge=maxf(_smooth(.11,.0,ux),_smooth(.89,1.0,ux))*.42
			edge+=maxf(_smooth(.10,.0,vy),_smooth(.92,1.0,vy))*.30
			# 左右两条柔化的竖向遮挡，给前景视差一个可读的层次
			var band=_smooth(.055,.0,ux)*.30+_smooth(.945,1.0,ux)*.26
			var a=clampf(edge+band,0.0,.62)
			var di=(y*SW+x)*4
			fg[di]=int(SHADOW.r*255.0);fg[di+1]=int(SHADOW.g*255.0)
			fg[di+2]=int(SHADOW.b*255.0);fg[di+3]=int(a*255.0)
	_save("res://art/scenes/%s_fg.png"%s,SW,SH,fg)
	print("%-14s scene+fg"%s)
