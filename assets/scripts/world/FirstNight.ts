import { Painter,paper } from '../ui/Painter'
import { RunState } from '../core/types'
import { clamp } from '../core/GameState'

export const prologueSeconds=19
export const smooth=(x:number)=>{const a=clamp(x,0,1);return a*a*(3-2*a)}
// The heel is the anchor of the two-person drawing. It rests between pulls.
export function heelAt(t:number){
let x=1360
for(const [start,travel,duration] of [[.65,149,1.33],[2.2,168,1.17],[3.72,171,1.14],[5.65,135,1.15],[7.05,184,1.34]]) x-=travel*smooth((t-start)/duration)
return x}
export const firstChip=930,secondChip=785
export type Foley='ceramic'|'drag'|'cloth'|'step'|'door'|'sigh'|'impact'|'engine'|'brake'|'glass'
export function openingCues(prev:number,t:number,r:RunState,play:(k:Foley,pan:number)=>void){
for(const at of [.65,2.2,3.72,5.65,7.05,9.2])if(prev<at&&at<=t)play('drag',.55-at*.13)
for(const at of [1.53,3.18,4.8,6.82,8.46,15.84,16.4,16.97,17.55,18.13])if(prev<at&&at<=t)play('step',at>15?(at-17)*.49:-.3)
for(const at of [10.28,11.23,12.79,13.51,14.35])if(prev<at&&at<=t)play('cloth',-.23)
for(const at of [2.04,4.95,8.6,15.04])if(prev<at&&at<=t)play('sigh',-.34)
if(prev<18.66&&t>=18.66)play('door',.77)
const was=heelAt(prev),x=heelAt(t)
if(was>firstChip&&x<=firstChip){play('ceramic',.39);r.flags.scattered=true}
if(was>secondChip&&x<=secondChip&&!r.flags.tucked){play('ceramic',.56);r.flags.woke_child=true}
}
function floorShadow(p:Painter,x:number,y:number,w:number){
const c=p.c;c.save();c.translate(x,y);c.scale(1,.088)
const shade=c.createRadialGradient(0,0,1,0,0,w)
shade.addColorStop(0,'#010303ec');shade.addColorStop(1,'#01030400');p.rect(-w,-w,w*2,w*2,shade);c.restore()}
function dim(p:Painter,a:number){p.c.save();p.c.globalAlpha=clamp(a,0,1);p.rect(0,0,1280,720,'#010204');p.c.restore()}
function intertitle(p:Painter,s:string,y=643){
const c=p.c;c.save();c.shadowColor='#000';c.shadowBlur=8
p.text(s,640,y,22,paper,'center',true);c.restore()}
function shards(p:Painter,x:number,y:number,t:number,quiet:boolean){
for(let i=0;i<24;i++){
const group=i%2,age=Math.max(0,t-(group?4.42:6.31)-i*.003)
const active=group||!quiet,flight=active?clamp(age/(.33+i%5*.046),0,1):0
const dx=(group?73:-72)+29*Math.cos(i*17),dy=12*Math.sin(i*42)
const sign=i%3===0?1:-1
const c=p.c;c.save()
c.translate(x+dx+sign*(33+i*4)*(2*flight-flight*flight),y+dy+Math.cos(i*5)*35*flight-4*flight*(1-flight)*(10+2*(i%6)))
c.rotate(i*31+sign*flight*3)
const s=4+i%6
p.path([-s,1,2,-s*.45,s,1,0,s*.38],'#d2c7aa')
p.path([-s,1,0,s*.38,s,1],'#524843',1.4)
p.path([-s*.45,0,1,-1,s*.67,0],'#3a5662',1);c.restore()
}}
export function opening(p:Painter,t:number,r:RunState,keys:Set<string>,look:number){
const c=p.c
if(t<8.95){
const heel=heelAt(t),camera=320*(1-smooth((t-.5)/7.85)),close=Math.max(look,.37*smooth((t-4.2)/.36)*(1-smooth((t-4.98)/.44)))
const target=858-camera
c.save()
c.translate(640,360);c.scale(1+close*.92,1+close*.92)
c.translate(-640+close*(640-target)*1.79+Math.sin(t*1.9)*4,-360-close*198+Math.sin(t*2.7)*3)
c.translate(-camera,0)
p.backdrop('home',0,-12,-48,1624,742)
p.rect(0,0,1600,720,'#04111ad4')
const pool=c.createRadialGradient(793,469,30,793,469,498)
pool.addColorStop(0,'#f4af6342');pool.addColorStop(1,'#cc772000')
p.rect(204,0,1170,720,pool)
p.cel('spill',0,848,612,91,471)
floorShadow(p,heel-196,577,235)
const phase=t<.65?Math.floor(t*4):t<8.15?[2,3,4,5,6,5,4,3][Math.floor((t-.65)*5.22)%8]:t<8.48?7:8
const h=[279,292,305,310,305,310,310,295,277][phase]
const tuck=r.flags.tucked?27*Math.sin(Math.PI*clamp((t-5.5)/1.78,0,1)):0
p.cel('drag',phase,heel-202-tuck/2,579,h,405-tuck)
shards(p,858,582,t,!!r.flags.tucked)
if(t>4.38){
const dist=Math.max(0,firstChip-heel)
for(let j=0;j<3;j++)p.path([firstChip-11,578+j*3,firstChip-dist,581+j*3],'#64361887',2)}
c.restore()
p.film()
if(t<3.8)intertitle(p,p.touch?'按住地面，看看脚边':'按住 S 看向脚边　·　A / D 试着动一动')
if(t>=4.45&&t<6.21&&!r.flags.tucked)intertitle(p,p.touch?'碰一下鞋跟，收脚':'E　收脚')
if(t>6.55&&t<8.6)intertitle(p,r.flags.tucked?'「……你醒着？」':'「嘘……别把孩子吵醒。」')
if(t<8.5){
p.hits.push({key:'s',x:0,y:305,w:1280,h:413})
if(t>4.4&&t<6.21)p.hits.push({key:'e',x:340,y:330,w:682,h:370})}
dim(p,Math.max(1-t*1.8,smooth((t-8.38)/.57)))
}else{
c.save()
const pan=275*smooth((t-15.2)/3.6)
c.translate(-pan,0)
p.backdrop('home',1,0,-43,1600,731)
p.rect(0,0,1600,720,'#03060c37')
if(t<10.25){
const x=1160-410*smooth((t-8.95)/1.4)
floorShadow(p,x,574,254)
p.cel('drag',t<9.8?3+Math.floor(t*6)%4:8,x,574,301,403)
}else if(t<15.55){
const f=t<10.98?0:t<11.63?1:t<12.49?2:t<13.37?3:t<14.19?4:5
floorShadow(p,551,592,329)
if(f<2)p.cel('sleep',2,1000,577,107,384)
p.cel('bedding',f,550,590,[234,216,252,247,240,224][f],[394,496,495,513,519,511][f])
}else{
sleeper(p,false)
const travel=clamp((t-15.55)/2.99,0,1)
p.actor('wife',647+697*travel,574,1.36,1,travel<1?143:0)
}
c.restore();p.film()
dim(p,Math.max(1-smooth((t-8.95)/.45),.9*(1-smooth(Math.abs(t-10.25)/.26)),.94*(1-smooth(Math.abs(t-11.63)/.24)),.88*(1-smooth(Math.abs(t-15.55)/.25))))
}
if(keys.has('a')||keys.has('d')){const offset=keys.has('a')?-6:6;c.save();c.globalAlpha=.22;if(c.canvas)c.drawImage(c.canvas,offset,2);c.restore()}
}
export function sleeper(p:Painter,peek:boolean){
floorShadow(p,549,588,311)
p.cel('sleep',peek?1:0,549,585,106+Math.sin(p.t*2)*1.5,478)
}
export function banana(p:Painter,x:number,y:number,angle:number,shadow=false){
const c=p.c;c.save();c.translate(x,y);c.rotate(angle)
c.beginPath();c.moveTo(-6,-13);c.lineTo(2,-14);c.lineTo(4,-4);c.bezierCurveTo(18,17,55,17,71,-7);c.bezierCurveTo(64,42,8,40,-3,0);c.closePath()
c.fillStyle=shadow?'#050409':'#d6a441';c.fill()
if(!shadow){c.strokeStyle='#6c4724';c.lineWidth=2;c.stroke();c.beginPath();c.moveTo(3,1);c.quadraticCurveTo(29,43,66,3);c.strokeStyle='#f1cf70';c.stroke();p.oval(69,-4,3,3,'#432818');p.oval(23,21,2,1,'#876127')}
c.restore()}
export function bedroom(p:Painter,id:string,t:number,peek:boolean,attack=false){
const c=p.c;c.save()
const night=id==='bed'||attack
const camera=night?148:275
if(night){c.translate(640,360);c.scale(1.16,1.16);c.translate(-588,-396)}
c.translate(-camera,0);p.backdrop('home',1,0,-43,1600,731)
p.rect(0,0,1600,720,night?'#03081a83':'#0404114a')
if(id==='thanks'&&!attack)p.actor('wife',1344,574,1.36,1)
if(id==='flash'){p.actor('lu_anan',1298-Math.min(2,t)*105,556,1.31,-1,t<2?103:0,'face')}
if(night){
const entering=!attack&&t<2.1
const x=entering?1030-660*t/2.1:370
const cycle=(Math.max(0,t-2.1)%3)
if(entering)p.cel('wife',Math.floor(t*7)%4,x,563,313,0,-1)
else{
const f=attack?(t<.2?1:t<.46?2:t<.96?3:t<1.06?4:t<1.16?5:t<1.45?6:7):(cycle<.43?0:cycle<.85?1:cycle<1.21?2:cycle<1.86?3:cycle<2.29?2:cycle<2.57?1:0)
const raised=attack?smooth((t-.13)/.44):smooth((cycle-.3)/.8)*(1-smooth((cycle-1.86)/.81))
const pose=f===0?4:f===1?5:f>=5?7:6
p.cel('wife',pose,x,556,[0,0,0,0,192,236,301,202][pose])
const shadowReach=attack?smooth((t-.77)/.45):0
c.save();c.translate(493,292);c.scale(1.3,1.3);c.globalAlpha=.71
const hand=77-raised*148+shadowReach*195
p.path([-132,140,-94,73,-60,59,-29,hand,0,hand+8,-26,98,-63,153],'#000308')
banana(p,-11,hand,-.41+shadowReach*.8,true)
c.restore()
const drop=attack?smooth((t-.99)/.48):0
const high=pose===6||drop>0
banana(p,x+(high?58:pose===5?46:66)+drop*48,high?268+292*drop*drop:pose===5?444:538,-.48+drop*3.5)
}}
sleeper(p,peek);c.restore();p.film()
if(attack){const contact=t-1.13
if(contact>0){p.rect(0,0,1280,720,contact<.096?'#eaddc4':'#780f16ae');dim(p,contact*1.65)}}
if(id==='bed'&&!attack&&!peek&&t>2.1){p.rect(0,0,1280,350,'#020207f8');p.rect(0,405,1280,315,'#020207f8')}
}

