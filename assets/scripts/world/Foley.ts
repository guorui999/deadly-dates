import type {Foley} from './FirstNight'
import {Painter} from '../ui/Painter'
export function playFoley(p:Painter,k:Foley,pan=0){
const a=p.audio
if(!a)return
const out=a.createGain()
out.gain.value=.64
if(a.createStereoPanner){const pos=a.createStereoPanner();pos.pan.value=pan;out.connect(pos).connect(a.destination)}else out.connect(a.destination)
const now=a.currentTime
function tone(f:number,to:number,delay:number,length:number,v:number){
if(!a)return
const o=a.createOscillator(),g=a.createGain(),start=now+delay
o.frequency.setValueAtTime(f,start);o.frequency.exponentialRampToValueAtTime(to,start+length)
g.gain.setValueAtTime(.0001,start);g.gain.linearRampToValueAtTime(v,start+.006);g.gain.exponentialRampToValueAtTime(.0001,start+length)
o.connect(g).connect(out);o.start(start);o.stop(start+length+.02)}
function texture(f:number,end:number,duration:number,volume:number,rise=.06){
if(!a)return
const b=a.createBuffer(1,Math.ceil(a.sampleRate*duration),a.sampleRate),d=b.getChannelData(0)
for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1
const s=a.createBufferSource(),g=a.createGain(),filter=a.createBiquadFilter()
s.buffer=b;filter.type='bandpass';filter.frequency.value=f;filter.frequency.exponentialRampToValueAtTime(end,now+duration)
filter.Q.value=k==='brake'?15:1.6;g.gain.setValueAtTime(.0001,now);g.gain.linearRampToValueAtTime(volume,now+rise);g.gain.exponentialRampToValueAtTime(.0001,now+duration)
s.connect(filter).connect(g).connect(out);s.start()}
switch(k){
case 'ceramic':case 'glass':
for(let j=0;j<(k==='ceramic'?5:14);j++){
const f=[1187,2651,4194,1657,3089][j%5]*(1+.015*j)
tone(f,f*.99,j*.053,.54-j*.018,.119/(1+j*.36))}
texture(5500,2400,.34,.28,.01);break
case 'drag':texture(320,1050,.98,.45,.19);tone(103,58,.1,.65,.12);break
case 'cloth':texture(1070,2840,.74,.27,.12);break
case 'step':tone(171,54,0,.26,.25);texture(710,146,.32,.4,.02);break
case 'sigh':texture(1420,480,1.03,.34,.21);break
case 'door':tone(783,367,0,.32,.09);tone(148,75,.12,.24,.31);break
case 'engine':for(const f of [53,80,107,157])tone(f,f*5,0,2,.25);texture(90,550,1.25,.7,.49);break
case 'brake':texture(3590,1010,1.03,.7,.13);tone(713,281,0,.83,.114);break
case 'impact':texture(880,86,.58,.95,.008);tone(160,33,0,.77,.69);break
}}

