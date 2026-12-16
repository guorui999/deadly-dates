import {Painter} from '../ui/Painter'
import {NarrativeEngine} from '../core/NarrativeEngine'
import {SceneManager} from './SceneManager'
import {MinigameBase} from '../minigames/MinigameBase'
import {bedroom,smooth} from './FirstNight'
import {world,heightByScene} from './StageView'
import {traffic} from './Traffic'
export function shotLength(e:NarrativeEngine,i:number){
const id=e.run.id,to=Number(e.node.choices[i]?.to)
if(to===1||to===19)return 2.3
if(id==='push'||id==='car'||(id==='truck'&&i===1))return 1.78
return to||['scan','mirror','cover','boss','cat','kit','fever','soup','fall','flyer','rain'].includes(id)?1.55:0
}
export function outcome(p:Painter,w:SceneManager,e:NarrativeEngine,m:MinigameBase|null,s:{choice:number,age:number,length:number}){
const id=e.run.id,t=s.age,d=Number(e.node.choices[s.choice].to),c=p.c
if(d===1||d===19){bedroom(p,'bed',t,true,true);return}
const x=w.screen(w.player.x),y=782-w.player.depthY,h=heightByScene[w.scene],u=smooth((t-.31)/.84)
c.save()
if(id==='car'||id==='push'||id==='truck'){
const truck=id!=='car',fail=s.choice===1
const at=truck?Math.max(436,x+100):x
const start=Math.max(at+50,w.screen(m?.danger||1250))
const front=t<.33?start+(at-start)*t/.33:at-(fail?337*(1-Math.exp(-4*(t-.33))):1600*(t-.33))
p.backdrop('street',0,-w.camera,-43,w.layout.width,731)
const victim=()=>{
if(truck&&!fail)p.cel('reactions',t<.32?6:t<.8?7:8,at+u*237,562+u*70,t<.8?278:167)
else if(truck){p.actor('lu_chen',x-65,y,1.1,1,0,'act');if(t<.41)p.actor('su_tang',at,556,1.14,-1)}
else if(!fail)p.cel('reactions',t<.29?0:t<.91?1:2,x-174*u,565+u*78-89*Math.sin(u*Math.PI),t<.91?153:213)
else if(t<.33)p.actor('lu_chen',x,y,1.1,1)
else p.cel('reactions',u<.18?3:u<.82?4:5,x-194*u,575-236*Math.sin(Math.PI*u)+36*u,u<.18?263:u<.82?204:69)
}
if(truck&&fail)victim()
traffic(p,front,truck,t)
if(!(truck&&fail))victim()
if(fail&&t>.33&&t<.44)p.rect(0,0,1280,720,'#ffe8cbd4')
p.film()
}else{
world(p,w,e,null,false,t,new Set(),true)
const glass=[8,15,22,27].includes(d)||['mirror','boss','cover'].includes(id)
if(glass){
p.cel('props',t<.4?6:7,640,591,478)
if(d)p.actor('cracked_ghost',640+(x-640)*u,520+u*84,1+u*.66,1,0,'inner')
p.crack(640,330,392*u)
}
if(id==='scan'||id==='fall'){
c.save();c.translate(x+168,y);c.rotate(u*1.44);p.cel('props',4,0,0,401);c.restore()
p.cel('props',5,x+80,y+12,144*u+1)
}
if(d&&![16,17,18,26].includes(d))p.cel('reactions',u<.31?3:u<.77?4:5,x+u*104,y-Math.sin(u*Math.PI)*78,u<.31?h*.96:u<.77?h*.64:h*.24)
else p.actor('lu_chen',x-(glass||id==='scan'?u*152:0),y,h/256,1,0,'act')
if([5,11,12].includes(d))for(let j=0;j<44;j++)p.oval(x+Math.sin(j*76)*u*573,y-271*u+j*7,180,9,'#32515fb8')
if([16,17,18,26,13,25].includes(d)){p.rect(0,0,635*u,720,'#060408');p.rect(1280-635*u,0,635*u,720,'#060408')}
}
c.restore()
c.save();c.globalAlpha=smooth((t-s.length+.34)/.34);p.rect(0,0,1280,720,'#030406');c.restore()
}
