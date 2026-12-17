extends SceneTree
# 把 AI 全身插画的纯白底抠成透明，并裁到人物边界。
# 采用「从图像边缘 flood-fill 近白连通区」而非全局亮度阈值，
# 这样人物内部的白衬衫 / 浅色围裙 / 银发不会被误抠出洞。

const NAMES=["luchen","linwei","sutang","shenman","xiaoman","zhixia","anan","xuqinghuan","jifei","baijin","zhouwanqing","wraith"]

func _init():
	for n in NAMES:
		var src="res://art/fullbody_raw/%s.png"%n
		var im=Image.load_from_file(src)
		if im==null:
			print("FAIL load ",src)
			continue
		im.convert(Image.FORMAT_RGBA8)
		var w=im.get_width()
		var h=im.get_height()
		var total=w*h
		var al=PackedByteArray()
		al.resize(total)
		al.fill(255)
		var seen=PackedByteArray()
		seen.resize(total)
		var q=PackedInt32Array()
		q.resize(total)
		var head=0
		var tail=0
		# 四条边界作为 flood-fill 起点
		for x in w:
			if not seen[x]:seen[x]=1;q[tail]=x;tail+=1
			var b=(h-1)*w+x
			if not seen[b]:seen[b]=1;q[tail]=b;tail+=1
		for y in h:
			var l=y*w
			if not seen[l]:seen[l]=1;q[tail]=l;tail+=1
			var r=y*w+w-1
			if not seen[r]:seen[r]=1;q[tail]=r;tail+=1
		while head<tail:
			var idx=q[head]
			head+=1
			var px=idx%w
			var py=idx/w
			var c=im.get_pixel(px,py)
			var white=minf(c.r,minf(c.g,c.b))
			if white<.84:continue
			al[idx]=0
			if px>0:
				var a=idx-1
				if not seen[a]:seen[a]=1;q[tail]=a;tail+=1
			if px<w-1:
				var a=idx+1
				if not seen[a]:seen[a]=1;q[tail]=a;tail+=1
			if py>0:
				var a=idx-w
				if not seen[a]:seen[a]=1;q[tail]=a;tail+=1
			if py<h-1:
				var a=idx+w
				if not seen[a]:seen[a]=1;q[tail]=a;tail+=1
		# 边缘羽化：与透明区相邻的保留像素按白度给半透明，消除白边
		var soften=PackedByteArray()
		soften.resize(total)
		for py in range(1,h-1):
			for px in range(1,w-1):
				var idx=py*w+px
				if al[idx]==0:continue
				if al[idx-1]==0 or al[idx+1]==0 or al[idx-w]==0 or al[idx+w]==0:
					var c=im.get_pixel(px,py)
					var white=minf(c.r,minf(c.g,c.b))
					al[idx]=clampi(int((1.0-white)/.18*255.0),48,255)
					soften[idx]=1
		# 封闭白区（如双腿之间的三角空隙）不与边缘连通，需按高亮度单独清除；
		# 插画整体为暗调，人物内部亮部均低于 .88，不会误抠。
		for idx in total:
			if al[idx]==0:continue
			var px=idx%w
			var py=idx/w
			var c=im.get_pixel(px,py)
			var white=minf(c.r,minf(c.g,c.b))
			if white>.88:al[idx]=0
			elif white>.82:al[idx]=mini(al[idx],int((.88-white)/.06*255.0))
		# 右下角生成水印区域清除（人物脚部在画面中部，不受影响）
		# 底部地面投影亮斑：只在最下方 140px 清除亮像素，深色鞋子不受影响
		for py in range(maxi(0,h-140),h):
			for px in w:
				var idx=py*w+px
				if al[idx]==0:continue
				var c=im.get_pixel(px,py)
				var white=minf(c.r,minf(c.g,c.b))
				if white>.44:al[idx]=0
				elif white>.32:al[idx]=mini(al[idx],int((.44-white)/.12*255.0))
		for py in range(maxi(0,h-72),h):
			for px in range(maxi(0,w-200),w):
				al[py*w+px]=0
		# 写回 alpha
		for idx in total:
			if al[idx]==255:continue
			var px=idx%w
			var py=idx/w
			var c=im.get_pixel(px,py)
			im.set_pixel(px,py,Color(c.r,c.g,c.b,float(al[idx])/255.0))
		# 裁到人物边界
		var x0=w;var y0=h;var x1=0;var y1=0
		for idx in total:
			if al[idx]<40:continue
			var px=idx%w
			var py=idx/w
			x0=mini(x0,px);y0=mini(y0,py);x1=maxi(x1,px);y1=maxi(y1,py)
		if x1<=x0 or y1<=y0:
			print("FAIL empty ",n)
			continue
		var crop=im.get_region(Rect2(x0,y0,x1-x0+1,y1-y0+1))
		var out="res://art/fullbody/%s.png"%n
		var e=crop.save_png(out)
		print("%-14s %dx%d -> %dx%d  err=%d" % [n,w,h,crop.get_width(),crop.get_height(),e])
	quit()
