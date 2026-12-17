extends Node
var bed=AudioStreamPlayer.new()
var fx=AudioStreamPlayer.new()
var tracks={}
func wave(freq,dur,kind):
 var audio=AudioStreamWAV.new()
 audio.format=AudioStreamWAV.FORMAT_16_BITS
 audio.mix_rate=22050
 var b=PackedByteArray()
 var length=int(dur*22050)
 b.resize(length*2)
 var noise=0.
 var notes=[0,7,12,15,14,7,3,2,-5,2,7,10,9,3,2,-2]
 for i in length:
  var t=float(i)/22050
  var v=t*TAU*freq
  noise=lerpf(noise,randf_range(-1,1),.19)
  var a=(sin(v)+.4*sin(v*1.49))*exp(-6*t)+noise*.24*exp(-23*t)
  if kind=="step":a=noise*2*exp(-28*t)+sin(v)*.4*exp(-32*t)
  if kind=="death":a=(noise+sin(v*(2-t*.5))*.38+sin(v*1.06)*.5)*exp(-1.8*t)
  if dur>5:
   var dt=fmod(t,.75)
   var k=notes[int(t/.75)]
   var p=dt*TAU*220*pow(2.,k/12.)
   a=(sin(v)*.27+sin(v*1.505)*.2+noise*.16)*(sin(t*PI/12))
   a+=(sin(p)+sin(2.002*p)*.25)*exp(-5*dt)*(.56 if kind=="song" else .13)
  b.encode_s16(i*2,int(clampf(a,-1,1)*24500))
 audio.data=b
 if dur>5:
  audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
  audio.loop_end=length
 return audio
func _ready():
 add_child(bed)
 add_child(fx)
 tracks={"bed":wave(55,12,"bed"),"song":wave(73,12,"song"),"death":wave(63,2,"death"),"step":wave(87,.23,"step"),"click":wave(520,.3,"click"),"heart":wave(53,.56,"heart")}
 bed.volume_db=-13
 fx.volume_db=-9
 music(false)
func music(song):
 var next=tracks["song" if song else "bed"]
 if bed.stream!=next:
  bed.stream=next
  bed.play()
func play(key="click"):
 fx.stream=tracks[key]
 fx.play()

