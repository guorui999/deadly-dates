extends SceneTree
# ---------------------------------------------------------------------------
# AI 全身插画白底抠图 v2：消除轮廓白色毛边
#
# v1 只把「近白连通区」置透明，边缘抗锯齿/柔光过渡像素（白底与人物色的
# 插值）仍是接近白色的不透明像素，叠到暗场景上就是一圈锯齿白毛刺；底部
# 亮斑按亮度硬清、右下角矩形硬切也会留下碎屑与方块缺口。
#
# v2 流程：
#   1. 严格近白 + 近中性 + 边缘连通 flood-fill 得到真背景；
#   2. 由背景向外做 4 层 BFS 距离场，只在轮廓 3px 内工作，不伤人物内部；
#   3. 去白光晕：按 (背景白 - 当前色)/(背景白 - 内部实色) 反解真实覆盖度，
#      并把边缘颜色外推替换为内部实色（defringe），白边从颜色层面消失；
#   4. 连通域清理：只保留主体与大面积连通块，删掉水印点/脚下白斑/发丝碎屑；
#   5. 封闭白区（双腿间三角空隙）用近白连通域 + 下半身限定清除，不再全局
#      按亮度扫，避免白衬衫高光被打成洞；
#   6. 1px 边界羽化抗锯齿，最后裁到人物边界。
# 修改 PNG 后须跑 --headless --editor --quit 重新导入。
# ---------------------------------------------------------------------------
const NAMES=["luchen","linwei","sutang","shenman","xiaoman","zhixia","anan","xuqinghuan","jifei","baijin","zhouwanqing","wraith"]
const K=4                 # 距离场层数
const BG_MIN=212          # 背景近白判定：最小通道
const BG_SAT=48           # 背景近中性判定：最大通道差

func _init():
	for n in NAMES:_one(n)
	quit()

func _mn(d:PackedByteArray,i:int)->int:
	var p=i*4
	return mini(d[p],mini(d[p+1],d[p+2]))

func _sat(d:PackedByteArray,i:int)->int:
	var p=i*4
	return maxi(d[p],maxi(d[p+1],d[p+2]))-_mn(d,i)

func _is_bg(d:PackedByteArray,i:int,t:int,s:int)->bool:
	return _mn(d,i)>=t and _sat(d,i)<=s

func _soft_bg(d:PackedByteArray,i:int)->bool:
	return _mn(d,i)>=150 and _sat(d,i)<=82

# 相邻像素颜色是否平滑（背景柔光渐变是连续的，人物实体边缘是硬跳变）
func _close(d:PackedByteArray,i:int,j:int)->bool:
	var a=i*4;var b=j*4
	return absf(d[a]-d[b])+absf(d[a+1]-d[b+1])+absf(d[a+2]-d[b+2])<=84

func _one(n:String):
	var src="res://art/fullbody_raw/%s.png"%n
	var im=Image.load_from_file(src)
	if im==null:
		print("FAIL load ",src)
		return
	im.convert(Image.FORMAT_RGBA8)
	var w=im.get_width();var h=im.get_height();var total=w*h
	var d=im.get_data()
	# ---- 1+2. 背景 flood-fill 与距离场 ----
	var dist=PackedByteArray();dist.resize(total);dist.fill(255)
	var q=PackedInt32Array();q.resize(total)
	var head=0;var tail=0
	for x in w:
		for i in [x,(h-1)*w+x]:
			if dist[i]==255 and _is_bg(d,i,BG_MIN,BG_SAT):
				dist[i]=0;q[tail]=i;tail+=1
	for y in h:
		for i in [y*w,y*w+w-1]:
			if dist[i]==255 and _is_bg(d,i,BG_MIN,BG_SAT):
				dist[i]=0;q[tail]=i;tail+=1
	# 1a. 背景连通区：只沿近白近中性像素扩散，全部标 0
	while head<tail:
		var i=q[head];head+=1
		var x=i%w
		for nb in [i-1 if x>0 else -1,i+1 if x<w-1 else -1,i-w if i>=w else -1,i+w if i+w<total else -1]:
			if nb<0 or dist[nb]!=255 or not _is_bg(d,nb,BG_MIN,BG_SAT):continue
			dist[nb]=0;q[tail]=nb;tail+=1
	# 1a2. 连续色调扩散：白底柔光渐变 / 地面亮影 / 腋下腿间空隙
	# 与纯白背景颜色平滑相连，但亮度已低于严格阈值；沿「色差小 + 浅色中性」
	# 向内吃 12 层，色差约束会在人物实体边缘（硬跳变）自然停住。
	var dep=PackedByteArray();dep.resize(total)
	var gh=0
	while gh<tail:
		var i=q[gh];gh+=1
		if dep[i]>=12:continue
		var x=i%w
		for nb in [i-1 if x>0 else -1,i+1 if x<w-1 else -1,i-w if i>=w else -1,i+w if i+w<total else -1]:
			if nb<0 or dist[nb]!=255 or not _soft_bg(d,nb) or not _close(d,i,nb):continue
			dist[nb]=0;dep[nb]=dep[i]+1;q[tail]=nb;tail+=1
	# 1b. 距离场：以全部背景像素为多源，向外标 1..K
	head=0
	while head<tail:
		var i=q[head];head+=1
		if dist[i]>=K:continue
		var dv=dist[i]
		var x=i%w
		for nb in [i-1 if x>0 else -1,i+1 if x<w-1 else -1,i-w if i>=w else -1,i+w if i+w<total else -1]:
			if nb<0 or dist[nb]!=255:continue
			dist[nb]=dv+1;q[tail]=nb;tail+=1
	var al=PackedByteArray();al.resize(total);al.fill(255)
	for i in total:
		if dist[i]==0:al[i]=0
	# ---- 3. 去白光晕 + 边缘颜色外推 ----
	var fringe=0
	for i in total:
		var dv=dist[i]
		if dv==0 or dv==255 or dv>3:continue
		var lum=_mn(d,i)
		if lum<150 or _sat(d,i)>70:continue
		var fg=_inner(d,dist,w,h,i)
		var fl=clampf((fg[0]+fg[1]+fg[2])/3.0,18.0,175.0)
		var a=clampf((255.0-lum)/maxf(18.0,255.0-fl),0.0,1.0)
		if dv==3:a=maxf(a,.78)
		elif dv==2:a=maxf(a,.42)
		# 颜色外推：把被白底污染的颜色换回人物实色，白边不再由 RGB 泛出
		var mix=.9 if dv<=2 else .62
		var p=i*4
		for c in 3:d[p+c]=int(lerpf(float(d[p+c]),fg[c],mix))
		al[i]=int(a*255.0)
		fringe+=1
	# ---- 4. 连通域清理孤立碎片 ----
	var comp=PackedInt32Array();comp.resize(total);comp.fill(-1)
	var sizes=PackedInt32Array()
	var cid=0
	for i in total:
		if al[i]<100 or comp[i]>=0:continue
		var hh=0;var tt=0
		var qq=PackedInt32Array();qq.resize(total)
		qq[tt]=i;tt+=1;comp[i]=cid
		var cnt=0
		while hh<tt:
			var p=qq[hh];hh+=1;cnt+=1
			var x=p%w;var y=p/w
			for dy in [-1,0,1]:
				for dx in [-1,0,1]:
					var nx=x+dx;var ny=y+dy
					if nx<0 or ny<0 or nx>=w or ny>=h:continue
					var nb=ny*w+nx
					if al[nb]<100 or comp[nb]>=0:continue
					comp[nb]=cid;qq[tt]=nb;tt+=1
		sizes.append(cnt);cid+=1
	var removed=0
	var largest=0
	for c in cid:largest=maxi(largest,sizes[c])
	for i in total:
		if al[i]==0:continue
		var c=comp[i]
		if c<0 or (sizes[c]<largest and sizes[c]<600):
			al[i]=0;removed+=1
	# ---- 5. 封闭纸白区 + 底部地面亮影，按连通块整块清除 ----
	var paper=_paper_color(d,w,h)
	var hid=_kill_paper(d,al,w,h,paper)
	var gid=_kill_ground(d,al,w,h)
	# ---- 6. 边界 1px 羽化 ----
	var soft=PackedByteArray();soft.resize(total)
	for i in total:
		if al[i]==0:continue
		var x=i%w;var y=i/w
		var edge=false;var sum=0;var wsum=0
		for dy in [-1,0,1]:
			for dx in [-1,0,1]:
				var nx=x+dx;var ny=y+dy
				var a=0
				if nx>=0 and ny>=0 and nx<w and ny<h:a=al[ny*w+nx]
				else:a=0;edge=true
				var wt=4 if (dx==0 and dy==0) else (2 if (dx==0 or dy==0) else 1)
				sum+=a*wt;wsum+=wt
				if a==0:edge=true
		soft[i]=int(float(sum)/float(wsum)) if edge else al[i]
	# ---- 写回并裁边 ----
	for i in total:d[i*4+3]=soft[i]
	var out=Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,d)
	var x0=w;var y0=h;var x1=0;var y1=0
	for i in total:
		if soft[i]<40:continue
		var x=i%w;var y=i/w
		x0=mini(x0,x);y0=mini(y0,y);x1=maxi(x1,x);y1=maxi(y1,y)
	if x1<=x0 or y1<=y0:
		print("FAIL empty ",n);return
	var crop=out.get_region(Rect2(x0,y0,x1-x0+1,y1-y0+1))
	var e=crop.save_png("res://art/fullbody/%s.png"%n)
	print("%-14s %dx%d -> %dx%d  fringe=%d islands=%d paper=%d ground=%d err=%d"%[
		n,w,h,crop.get_width(),crop.get_height(),fringe,cid,hid,gid,e])

# 四角 24px 采样纸白底色
func _paper_color(d:PackedByteArray,w:int,h:int)->Array:
	var s=[0.0,0.0,0.0];var cnt=0
	for y in range(0,24):
		for x in range(0,24):
			for p in [(y*w+x)*4,(y*w+w-1-x)*4,((h-1-y)*w+x)*4,((h-1-y)*w+w-1-x)*4]:
				s[0]+=d[p];s[1]+=d[p+1];s[2]+=d[p+2];cnt+=1
	return [s[0]/cnt,s[1]/cnt,s[2]/cnt]

func _paper(d:PackedByteArray,i:int,paper:Array)->bool:
	var p=i*4
	return absf(d[p]-paper[0])<30 and absf(d[p+1]-paper[1])<30 and absf(d[p+2]-paper[2])<30

# 封闭纸白块（腋下、腿间、衣摆空隙）：连通块面积超阈值整块置透明
func _kill_paper(d:PackedByteArray,al:PackedByteArray,w:int,h:int,paper:Array)->int:
	var total=w*h
	var mark=PackedByteArray();mark.resize(total)
	var killed=0
	for i in total:
		if al[i]==0 or mark[i] or not _paper(d,i,paper):continue
		var qq=PackedInt32Array();qq.resize(total)
		var hh=0;var tt=0
		qq[tt]=i;tt+=1;mark[i]=1
		while hh<tt:
			var p=qq[hh];hh+=1
			var x=p%w
			for nb in [p-1 if x>0 else -1,p+1 if x<w-1 else -1,p-w if p>=w else -1,p+w if p+w<total else -1]:
				if nb<0 or mark[nb] or al[nb]==0 or not _paper(d,nb,paper):continue
				mark[nb]=1;qq[tt]=nb;tt+=1
		if tt>110:
			for j in tt:al[qq[j]]=0
			killed+=tt
	return killed

# 底部地面投影亮影：从画面下缘/侧缘沿亮灰连通区 flood-fill，不吃进鞋内高光
func _kill_ground(d:PackedByteArray,al:PackedByteArray,w:int,h:int)->int:
	var total=w*h
	var q=PackedInt32Array();q.resize(total)
	var hh=0;var tt=0
	var y0=int(h*.80)
	# 种子改为「底部区域内贴着透明区的浅灰像素」：白影通常悬在人物脚下，
	# 画面最底行往往已经是透明，从边界起播反而抓不到它。
	for y in range(y0,h):
		for x in w:
			var i=y*w+x
			if al[i]==0 or not _ground(d,i):continue
			var touch=false
			for dy in [-1,0,1]:
				for dx in [-1,0,1]:
					var nx=x+dx;var ny=y+dy
					if nx<0 or ny<0 or nx>=w or ny>=h:continue
					if al[ny*w+nx]==0:touch=true
			if touch:q[tt]=i;tt+=1;al[i]=0
	var killed=tt
	while hh<tt:
		var i=q[hh];hh+=1
		var x=i%w;var y=i/w
		if y<y0:continue
		for nb in [i-1 if x>0 else -1,i+1 if x<w-1 else -1,i-w if i>=w else -1,i+w if i+w<total else -1]:
			if nb<0 or al[nb]==0 or int(nb/w)<y0 or not _ground(d,nb):continue
			al[nb]=0;q[tt]=nb;tt+=1;killed+=1
	return killed

func _ground(d:PackedByteArray,i:int)->bool:
	var p=i*4
	var mn=mini(d[p],mini(d[p+1],d[p+2]))
	var mx=maxi(d[p],maxi(d[p+1],d[p+2]))
	return mn>=125 and mx-mn<=78

# 轮廓像素内侧的「实色」估计：取半径 4 内不受背景影响的像素均值
func _inner(d:PackedByteArray,dist:PackedByteArray,w:int,h:int,i:int)->Array:
	var x=i%w;var y=i/w
	var s=[0.0,0.0,0.0];var cnt=0
	for dy in range(-4,5):
		for dx in range(-4,5):
			var nx=x+dx;var ny=y+dy
			if nx<0 or ny<0 or nx>=w or ny>=h:continue
			var p=ny*w+nx
			if dist[p]==255 and dist[p]!=0 and _mn(d,p)<205:
				var q=p*4
				s[0]+=d[q];s[1]+=d[q+1];s[2]+=d[q+2];cnt+=1
	if cnt==0:
		var q=i*4
		return [float(d[q])*.72,float(d[q+1])*.72,float(d[q+2])*.72]
	return [s[0]/cnt,s[1]/cnt,s[2]/cnt]
