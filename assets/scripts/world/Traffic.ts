import {Painter} from '../ui/Painter'
export function traffic(p:Painter,x:number,truck:boolean,t:number){
const w=truck?1000:728,h=truck?410:243,y=587
const g=p.c.createLinearGradient(x-609,0,x+45,0)
g.addColorStop(0,'#ffedb400');g.addColorStop(1,'#ffedb493')
p.path([x+40,y-121,x-609,y-206,x-609,y+53,x+40,y-94],g)
p.oval(x+w*.5,y-4,w*.55,22,'#030509b8')
p.cel('vehicle',Number(truck),x+w/2,y,h,w)
for(let i=0;i<70;i++){
const u=(i*.714+t*2.6)%1,dx=x+w*(i%2?.8:.2)+u*167
p.oval(dx,y-76*u*(1-u)*(1+i%3),2.3,1,'#dadfdf86')
}
}
