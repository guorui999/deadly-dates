// Compute UVs from alpha silhouettes, searching for clear gutters near each division.
export const grids={drag:[3,3],sleep:[1,3],spill:[1,1],bedding:[2,3],wife:[4,2],colleagues:[4,4],visitors:[4,4],family:[4,4],attack:[4,2],vehicle:[1,2],reactions:[3,3],props:[3,4],items:[3,4]}
export function motionUV(name,ctx,w,h){
const [cols,rows]=grids[name],src=ctx.getImageData(0,0,w,h),d=src.data
// Some transparent source sheets have a translucent white matte.
if(d[3]>30&&d[0]>215){
for(let j=0;j<d.length;j+=4){
const key=Math.min(d[j],d[j+1],d[j+2])
if(key>215&&Math.max(d[j],d[j+1],d[j+2])-key<20)d[j+3]*=Math.max(0,(236-key)/21)
}
ctx.putImageData(src,0,0)}
const visible=(x,y)=>d[(y*w+x)*4+3]>75
function cuts(n,length,score){
const list=[0]
for(let i=1;i<n;i++){
const mid=length*i/n,r=length/n*.19
let best=Infinity,index=Math.round(mid)
for(let j=Math.floor(mid-r);j<mid+r;j++){const cost=score(j)*100+Math.abs(j-mid)
if(cost<best){best=cost;index=j}}
list.push(index)}
return [...list,length]}
const yy=cuts(rows,h,y=>{let count=0;for(let x=0;x<w;x++)if(visible(x,y))count++;return count})
const boxes=[]
for(let r=0;r<rows;r++){
const xx=cuts(cols,w,x=>{let count=0;for(let y=yy[r];y<yy[r+1];y++)if(visible(x,y))count++;return count})
for(let i=0;i<cols;i++){
let top=h,bottom=0,left=w,right=0
for(let y=yy[r];y<yy[r+1];y++)for(let x=xx[i];x<xx[i+1];x++){
if(!visible(x,y))continue
top=Math.min(top,y);bottom=Math.max(bottom,y);left=Math.min(left,x);right=Math.max(right,x)}
if(bottom<=top||right<=left)throw Error('Invalid frame '+name+' '+boxes.length)
boxes.push([left,top,right-left+1,bottom-top+1])
}}
return boxes}

