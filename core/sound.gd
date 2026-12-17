extends Node
# 程序化音效：运行时生成 16bit/22050Hz 波形，无外部音频素材。
# 设计文档 7.1：脚步按地面材质区分，危险声源配方向字幕（字幕在 game.gd）。
# 固定随机种子保证每次启动生成的音色一致，首尾短淡化消除爆音。
const SURFACES={
 "wood":{"freq":87.,"noise":1.6,"decay":24.,"tone":.32},
 "tile":{"freq":130.,"noise":2.2,"decay":33.,"tone":.55},
 "carpet":{"freq":62.,"noise":1.0,"decay":18.,"tone":.18},
 "metal":{"freq":210.,"noise":1.9,"decay":15.,"tone":.68},
 "wet":{"freq":74.,"noise":2.4,"decay":20.,"tone":.22},
}
var bed=AudioStreamPlayer.new()
var fx=AudioStreamPlayer.new()
var fx_pool=[]
var fx_next=0
var tracks={}
func surface_of(room):
 var r=str(room)
 if "雨" in r or "街" in r or "巷" in r or "校园" in r or "斑马线" in r or "网吧" in r or "黄昏" in r or "天桥" in r:return "wet"
 if "电梯" in r or "杂物室" in r or "安全门" in r or "录音棚" in r:return "metal"
 if "豪宅" in r or "伊甸" in r or "红玫瑰" in r or "美学公馆" in r:return "carpet"
 if "星渊" in r or "公寓" in r or "办公室" in r or "会议室" in r or "员工食堂" in r:return "tile"
 return "wood"
func wave(freq,dur,kind,surface="wood"):
 var audio=AudioStreamWAV.new()
 audio.format=AudioStreamWAV.FORMAT_16_BITS
 audio.mix_rate=22050
 var rate=22050
 var b=PackedByteArray()
 var length=int(dur*rate)
 b.resize(length*2)
 var rng=RandomNumberGenerator.new()
 rng.seed=20260414+int(freq)+SURFACES.keys().find(surface)*977
 var noise=0.
 var notes=[0,7,12,15,14,7,3,2,-5,2,7,10,9,3,2,-2]
 var cfg=SURFACES.get(surface,SURFACES["wood"])
 var fade_in=maxi(1,int(rate*.003))
 var fade_out=maxi(1,int(rate*.006))
 for i in length:
  var t=float(i)/rate
  var v=t*TAU*freq
  noise=lerpf(noise,rng.randf_range(-1,1),.19)
  var a=(sin(v)+.4*sin(v*1.49))*exp(-6*t)+noise*.24*exp(-23*t)
  if kind=="step":a=noise*float(cfg.noise)*exp(-float(cfg.decay)*t)+sin(v)*float(cfg.tone)*exp(-32*t)
  if kind=="death":a=(noise+sin(v*(2-t*.5))*.38+sin(v*1.06)*.5)*exp(-1.8*t)
  if dur>5:
   var dt=fmod(t,.75)
   var k=notes[int(t/.75)]
   var p=dt*TAU*220*pow(2.,k/12.)
   a=(sin(v)*.27+sin(v*1.505)*.2+noise*.16)*(sin(t*PI/12))
   a+=(sin(p)+sin(2.002*p)*.25)*exp(-5*dt)*(.56 if kind=="song" else .13)
  # 3ms 淡入 / 6ms 淡出：脚步噪声首样本不再是硬起音，循环接缝也归零
  var gain=1.
  if i<fade_in:gain=float(i)/float(fade_in)
  if i>length-fade_out:gain=minf(gain,float(length-i)/float(fade_out))
  b.encode_s16(i*2,int(clampf(a*gain,-1,1)*24500))
 audio.data=b
 if dur>5:
  audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
  audio.loop_end=length
 return audio
func _ready():
 add_child(bed)
 for i in 3:
  var p=AudioStreamPlayer.new()
  p.name="FxChannel%d"%(i+1)
  p.volume_db=-9
  add_child(p)
  fx_pool.append(p)
 fx=fx_pool[0]
 tracks={"bed":wave(55,12,"bed"),"song":wave(73,12,"song"),"death":wave(63,2,"death"),"click":wave(520,.3,"click"),"heart":wave(53,.56,"heart")}
 for key in SURFACES:
  var cfg=SURFACES[key]
  tracks["step_"+key]=wave(cfg.freq,.23,"step",key)
 tracks["step"]=tracks["step_wood"]
 bed.volume_db=-13
 music(false)
func music(song):
 var next=tracks["song" if song else "bed"]
 if bed.stream!=next:
  bed.stream=next
  bed.play()
func play(key="click",room=""):
 var stream=tracks.get(key,tracks["click"])
 if key=="step":stream=tracks["step_"+surface_of(room)]
 # 三通道轮询：脚步、心跳、点击互不截断
 var chosen=null
 for p in fx_pool:
  if not p.playing:
   chosen=p
   break
 if chosen==null:
  chosen=fx_pool[fx_next]
  fx_next=posmod(fx_next+1,fx_pool.size())
 chosen.stream=stream
 chosen.play()
