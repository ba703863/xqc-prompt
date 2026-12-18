import React from 'react';
const hero=[
'     000000    ',
'   0011111100  ',
'  012222222210 ',
' 01221111111100',
' 01110000000000',
' 01100003000300',
' 01100003000300',
'  010000000000 ',
'   0444444440  ',
'  0445555440   ',
'00404111111000 ',
'440102111100120',
'00 00033330000 ',
'   011100110   ',
'   0100 0010   ',
'   0000 00000  '];
const drone=[
' 0           0 ',
'060   000   060',
'066000666000660',
' 0606777776060 ',
'  06600000660  ',
'  06088888060  ',
'  06088088060  ',
'   060888060   ',
'    0666660    ',
'   0 00000 0   ',
'    0     0    '];
const heart=[' 00 00 ','0770770','0777770','0777770',' 07770 ','  070  ','   0   '];
const palette=['#170f28','#21dbbe','#c1fff0','#fff6c1','#ff6038','#ffb164','#c43f61','#ff6273','#ffe460'];
function Sprite({data,x,y,scale=1,flash=false,dead=false}){
  return <g transform={`translate(${x} ${y}) scale(${scale})`}>{data.flatMap((row,r)=>row.split('').map((cell,c)=>cell===' '?null:<rect key={r*50+c} x={c} y={r} width={1} height={1} fill={flash?'white':dead&&cell==='7'?'#543655':palette[+cell]}/>))}</g>
}
function Skyline({y,fill,phase}){
  return <g fill={fill}>{Array.from({length:156},(_,n)=>{
    const height=Math.floor(9+6*Math.sin(n*.22+phase)+5*Math.cos(n*.45)+4*Math.sin(n*8.8+phase)+Math.abs(6*Math.sin(n*.04)));
    return <rect key={n} x={n*2} y={y-height} width={2} height={60}/>;
  })}</g>
}
export function Arena({f,style}){
  const tick=f%50;
  const hit=tick>=31&&tick<38;
  const dx=hit?Math.round(Math.cos(f*2)*2):0;
  const lives=Math.max(0,4-Math.floor((f+19)/50));
  const pulse=2*Math.sin(f/6);
  return <div style={{overflow:'hidden',position:'absolute',borderRadius:24,background:'#3d215a',border:'3px solid #605979',...style}}>
    <svg width="100%" height="100%" viewBox="0 0 300 132" preserveAspectRatio="xMidYMid slice" shapeRendering="crispEdges">
      <defs><linearGradient id="sunset" x2="0%" y2="100%"><stop stopColor="#291855"/><stop offset=".45" stopColor="#85419e"/><stop offset=".78" stopColor="#ff8b62"/><stop offset="1" stopColor="#ffc885"/></linearGradient></defs>
      <rect width={300} height={132} fill="url(#sunset)"/>
      <circle cx={226} cy={62} r={34} fill="#ffaf67" opacity={.28}/><circle cx={226} cy={62} r={28} fill="#ffdb8a"/>
      {[0,1,2,3,4].map(i=><rect key={i} x={192} y={61+i*5} width={68} height={1+i*.45} fill="#dd7485"/>)}
      {Array.from({length:40},(_,i)=><rect key={i} x={i*63.277%300} y={i*13.61%50} width={1} height={1} fill="#fff" opacity={.55+.35*Math.sin(f/6+i)}/>)}
      {Array.from({length:17},(_,i)=><rect key={i} x={((i*77+f*.2)%362)-42} y={27+(i*27)%49} width={10+(i*7)%33} height={i%3+1} fill="#ffadc7" opacity={.3}/>)}
      <Skyline y={93} phase={2} fill="#713673"/>
      <g fill="#43295d">{[8,23,31,43,164,274,286].map((x,i)=><g key={x} transform={`translate(${x} ${[47,58,33,59,73,48,65][i]})`}><rect width={11} height={58}/><path d="M0 0L5 -12L11 0Z"/><rect x={4} y={5} width={2} height={4} fill="#ffc570"/></g>)}</g>
      <Skyline y={107} phase={10} fill="#392453"/>
      <g transform={`translate(${dx} 0)`}>
        <rect x={-4} y={108} width={310} height={35} fill="#181429"/>
        {Array.from({length:32},(_,i)=><g key={i} transform={`translate(${i*10-5} 108)`}><rect width={9} height={6} fill="#533558"/><rect width={10} height={2} fill="#ffa665"/><rect y={2} width={9} height={1} fill="#c86778"/><rect x={4} y={7} width={9} height={4+i%4} fill="#312342"/><rect x={2} y={14} width={6} height={2} fill="#312342"/></g>)}
        <Sprite data={hero} scale={2} x={55+(hit?-3:0)} y={76} flash={hit}/>
        <Sprite data={drone} scale={2.6} x={225} y={71+Math.round(pulse)}/>
        {tick<=31&&<g transform={`translate(${226-Math.round(tick*4.75)} 89)`}><rect x={4} y={-2} width={15} height={4} fill="#ff5c38"/><rect x={7} y={-1} width={18} height={2} fill="#ffb269"/><circle r={6} fill="#ff603b"/><circle r={4} fill="#fff77c"/><circle r={2} fill="#fff"/></g>}
        {tick>30&&tick<43&&Array.from({length:10},(_,j)=><rect key={j} x={81+Math.cos(j*.63)*(tick-30)*2} y={89+Math.sin(j*.63)*(tick-30)*2} width={2} height={2} fill={j%2?'white':'#ffde4f'}/>)}
        {tick>30&&<text x={60} y={70-(tick-31)} fill="#ffffbe" fontFamily="Press Start 2P" fontSize={10}>-1</text>}
      </g>
      {Array.from({length:4},(_,i)=><Sprite key={i} data={heart} scale={1.8} x={12+i*16} y={12} dead={i>=lives}/>)}
      <rect x={100} y={21} width={100} height={26} fill="#170f28" opacity={.58}/>
      <rect x={100} y={19} width={100} height={25} fill="#1d172b" stroke="#fff4dc" strokeWidth={1}/>
      <text x={150} y={36} textAnchor="middle" fontFamily="Press Start 2P" fontSize={11} fill="#fff4dc">PAUSED</text>
      <text x={289} y={18} textAnchor="end" fontFamily="Press Start 2P" fontSize={6.7} fill="#fff5e5">00:42</text>
      {hit&&<rect width={300} height={132} fill="#ff5542" opacity={.13}/>}
    </svg>
    <div style={{position:'absolute',inset:0,background:'repeating-linear-gradient(transparent 0 4px,#09061a16 4px 6px)'}}/>
  </div>
}

const beeArt=[
'     00   00     ',
'    0110 0110    ',
'   01221012210   ',
'   01221012210   ',
'    011101110    ',
'   00000000000   ',
'  0330044033330  ',
' 033300440300330 ',
'0033300440300330 ',
' 044400440333530 ',
'  0440044033330  ',
'   00000000000   ',
'     0  0  0     '];
function Bee({x,y,f,big=1,flip=false}){
 const color=['#20132d','#8ae2ee','#fffce8','#ffda52','#e58d26','#ff733d'];
 return <g transform={`translate(${x} ${y}) scale(${flip?-big:big} ${big})`}>
   {beeArt.flatMap((row,r)=>row.split('').map((c,i)=>c===' '?null:
     <rect key={r*50+i} x={i-8} y={r-7+(r<5?Math.round(1.5*Math.sin(f*1.4)):0)} width={1.05} height={1.05} fill={color[+c]}/>))}
 </g>
}
export function Hive({f,style}){
 const count= Math.round(Math.min(1,Math.max(0,(f-23)/27))*22);
 const x=88+48*Math.sin((f-20)*.054);
 return <div style={{overflow:'hidden',position:'absolute',borderRadius:24,background:'#3d215a',border:'3px solid #896350',...style}}>
 <svg width="100%" height="100%" viewBox="0 0 300 132" preserveAspectRatio="xMidYMid slice" shapeRendering="crispEdges">
 <defs>
  <linearGradient id="hive" x2="0%" y2="100%"><stop stopColor="#201533"/><stop offset=".52" stopColor="#7c3447"/><stop offset="1" stopColor="#ffab3b"/></linearGradient>
  <pattern id="hex" width="24" height="14" patternUnits="userSpaceOnUse"><path d="M-4 0L4 0L8 7L4 14H-4M8 7H16L20 0H28M16 7L20 14H28" fill="none" stroke="#ffaa43" strokeWidth=".6"/></pattern>
  <pattern id="seats" width="8" height="6" patternUnits="userSpaceOnUse"><path d="M1 0H4V3H1Z" fill="#ffb554"/><path d="M5 3H7V5H5Z" fill="#ffdba1"/></pattern>
 </defs>
 <rect width="300" height="132" fill="url(#hive)"/>
 <rect width="300" height="132" fill="url(#hex)" opacity=".28"/>
 {[0,1].map(i=><g key={i} transform={i?'translate(300 0) scale(-1 1)':''}>
   <path d="M16 8L120 114L165 114L50 8Z" fill="#ffe18c" opacity=".11"/>
   <path d="M0 100V60L128 85V105Z" fill="#291c36"/><path d="M0 100V65L126 90V102Z" fill="url(#seats)" opacity=".45"/>
   <path d="M0 60L125 85" stroke="#ffb641" strokeWidth="2"/>
   <rect x="30" y="15" width="4" height="52" fill="#291c36"/>
   <rect x="9" y="6" width="44" height="14" fill="#231d30"/>
   {[0,1,2,3,4].map(n=><rect key={n} x={12+n*8} y={9} width="6" height="8" fill="#fffbd1"/>)}
 </g>)}
 <rect x="86" y="10" width="128" height="25" rx="2" fill="#181429" stroke="#ffce51" strokeWidth="1"/>
 <text x="150" y="26" textAnchor="middle" fill="#fff3ac" style={{fontFamily:'Press Start 2P',fontWeight:400,fontSize:8.4}}>HIVE ARENA</text>
 <rect y="99" width="300" height="35" fill="#21142e"/>
 <path d="M0 102H300" stroke="#ffdd56" strokeWidth="5"/>
 <path d="M0 108H300" stroke="#b95737" strokeWidth="4"/>
 <rect y="112" width="300" height="20" fill="url(#hex)" opacity=".55"/>
 {Array.from({length:count},(_,i)=><Bee key={i} f={f+i} x={150+136*Math.sin(i*40+f*.046)} y={62+27*Math.cos(i*7+f*.078)} big={.45+.28*(i%3)} flip={i%2}/>)}
 <Bee x={x} y={61+9*Math.sin(f*.12)} f={f} big={2.7}/>
 <Bee x={300-x} y={64+10*Math.cos(f*.11)} f={f+3} big={2.7} flip/>
 {x>126&&<g transform={`translate(150 61) rotate(${f*7})`}><path d="M0 -25L4 -7L18 -19L9 -2L24 0L8 5L15 20L0 9L-7 21L-8 6L-24 7L-9 -3L-16 -17L-3 -8Z" fill="#fffbc2" stroke="#ff773b" strokeWidth="2"/></g>}
 </svg>
 <div style={{position:'absolute',inset:0,background:'repeating-linear-gradient(transparent 0 4px,#09061a16 4px 6px)'}}/>
 </div>
}
