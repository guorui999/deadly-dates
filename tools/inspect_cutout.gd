extends SceneTree
# 诊断抠图毛边：统计 alpha 分布与边缘白度，生成单角色放大图 + 全角色拼图。
const NAMES=["luchen","linwei","sutang","shenman","xiaoman","zhixia","anan","xuqinghuan","jifei","baijin","zhouwanqing","wraith"]

func _init():
	var dir="res://dist/inspect"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var cw=190;var ch=560
	var sheet=Image.create(cw*6,ch*2,false,Image.FORMAT_RGBA8)
	sheet.fill(Color(.08,.09,.11,1))
	for k in NAMES.size():
		var n=NAMES[k]
		var im=Image.load_from_file("res://art/fullbody/%s.png"%n)
		im.convert(Image.FORMAT_RGBA8)
		var w=im.get_width();var h=im.get_height();var total=w*h
		var hist=PackedInt32Array();hist.resize(256)
		var opaque=PackedByteArray();opaque.resize(total)
		for y in h:
			for x in w:
				var c=im.get_pixel(x,y)
				var a=int(round(c.a*255))
				hist[a]+=1
				opaque[y*w+x]=1 if a>=200 else 0
		var edge_bright=0;var edge_count=0;var bright_sum=0.0
		for y in range(1,h-1):
			for x in range(1,w-1):
				var i=y*w+x
				if opaque[i]==0:continue
				if opaque[i-1]==0 or opaque[i+1]==0 or opaque[i-w]==0 or opaque[i+w]==0:
					var c=im.get_pixel(x,y)
					var lum=(c.r+c.g+c.b)/3.0
					bright_sum+=lum;edge_count+=1
					if lum>.6:edge_bright+=1
		var partial=0
		for a in range(1,255):partial+=hist[a]
		print("%s %dx%d alpha0=%d alpha255=%d partial=%d edges=%d bright_edges=%d(%.1f%%) avg_edge_lum=%.3f"%[
			n,w,h,hist[0],hist[255],partial,edge_count,edge_bright,
			100.0*edge_bright/maxf(1,edge_count),bright_sum/maxf(1,edge_count)])
		var out=Image.create(w,h,false,Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				var c=im.get_pixel(x,y)
				var chk=1.0 if ((x/16+y/16)%2==0) else .82
				var b=Color(.07*chk,.08*chk,.10*chk,1)
				out.set_pixel(x,y,b.lerp(Color(c.r,c.g,c.b,1),c.a))
		if k<3:
			var zoom=3
			var big=Image.create(w,h,false,Image.FORMAT_RGBA8)
			big.blit_rect(out,Rect2(0,0,w,h),Vector2.ZERO)
			big.resize(w*zoom,h*zoom,0)
			big.save_png("%s/%s_zoom.png"%[dir,n])
		var sc=minf(float(cw)/float(w),float(ch)/float(h))
		var tw=int(w*sc);var th=int(h*sc)
		var thumb=Image.create(w,h,false,Image.FORMAT_RGBA8)
		thumb.blit_rect(out,Rect2(0,0,w,h),Vector2.ZERO)
		thumb.resize(tw,th,1)
		var ox=(k%6)*cw+(cw-tw)/2
		var oy=(k/6)*ch+(ch-th)/2
		for y in th:
			for x in tw:
				sheet.set_pixel(ox+x,oy+y,thumb.get_pixel(x,y))
	sheet.save_png("%s/全体角色_边缘检查.png"%dir)
	quit()
