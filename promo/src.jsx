import React from 'react';
import {AbsoluteFill,Audio,Composition,Img,interpolate,registerRoot,spring,staticFile,useCurrentFrame} from 'remotion';
import '@fontsource/anton/latin-400.css';
import '@fontsource/space-grotesk/latin-700.css';
import '@fontsource/ibm-plex-mono/latin-600.css';
import '@fontsource/press-start-2p/latin-400.css';
import {Arena,Hive} from './Arena';

const ink='#141418',paper='#fff7e7',red='#ff6339',mint='#6fffd3',lemon='#faff76';
const mono={fontFamily:'IBM Plex Mono',fontSize:28,fontWeight:600,letterSpacing:1};
const abs=(left,top)=>({position:'absolute',left,top});
const tween=(f,a,b,from=0,to=1)=>interpolate(f,[a,b],[from,to],{extrapolateLeft:'clamp',extrapolateRight:'clamp'});
const pop=(f,t=0)=>spring({frame:f-t,fps:30,config:{damping:14,stiffness:230,mass:.75}});
const title={fontFamily:'Anton',fontWeight:400,lineHeight:1.04,letterSpacing:'-0.018em',textTransform:'uppercase'};
function Mark({s=58}){
  return <svg width={s} height={s} viewBox="0 0 64 64"><rect width="64" height="64" rx="14" fill={red}/>{[9,22,38,20,27,13,7].map((h,i)=><rect key={i} x={9+i*7} y={(64-h)/2} width={4.5} height={h} rx={2.25} fill={ink}/>)}</svg>
}
function Header({right,light=false}){
 return <div style={{...abs(61,54),width:958,height:60,display:'flex',alignItems:'center',gap:18,color:light?ink:paper}}><Mark/><span style={{fontSize:40,letterSpacing:-2}}>Rage Prompt</span><span style={{...mono,marginLeft:'auto',fontSize:26}}>{right}</span></div>
}
function Waves({f}){
  return <div style={{display:'flex',height:44,alignItems:'center',gap:5}}>{Array.from({length:20},(_,i)=><div key={i} style={{width:6,borderRadius:3,height:7+Math.abs(Math.sin(i*1.8+f*.5)*Math.cos(f*.1+i*.25))*35,background:mint}}/>)}</div>
}
const pause=['Fix pause. Enemies still hit me.', "I hit pause and I'm still taking damage! What the hell, bot, did you put the enemies on a different clock?"];
const bees=['Mega cook, swarm! Make an arena for the bees.', "MEGA COOK! SWARM! An arena for the bees? This bot's about to give the whole damn hive home-field advantage!"];
const hiveWords=[
 [0,'MEGA','COOK!'],[32,'MEGA COOK!','SWARM!'],[47,'AN ARENA','FOR THE BEES?'],
 [88,'THIS BOT’S','ABOUT TO GIVE'],[126,'THE WHOLE','DAMN HIVE'],[150,'HOME-FIELD','ADVANTAGE!']
];
const introWords=[[0,'MEGA','COOK!'],[28,'MEGA COOK!','SWARM!'],[47,'SWARM!','SWARM!']];
const bugWords=[[0,'I HIT','PAUSE.'],[17,'AND I’M','STILL'],[31,'TAKING','DAMAGE!'],[64,'WHAT THE','HELL, BOT?'],[91,'DID YOU','PUT THE'],[106,'ENEMIES','ON A'],[119,'DIFFERENT','CLOCK?!']];
function Cursor({f}){
 return <svg style={{...abs(tween(f,-18,0,1040,900),tween(f,-18,0,1360,1110)),transform:'rotate(-9deg)',filter:'drop-shadow(0px 5px 6px #0008)'}} width="85" height="97" viewBox="0 0 85 97"><path d="M6 6L11 77L29 59L45 92L60 84L44 54L70 52Z" fill="white" stroke={ink} strokeWidth={6} strokeLinejoin="round"/></svg>
}
const selectPhrase=(p,f)=>p.filter(a=>a[0]<=f).at(-1);
function Game({f,hive=false,quick=false}){
 const [input,reaction]=hive?bees:pause;
 const click=hive?7:quick?31:59;
 const sentAt=hive?13:quick?42:73;
 const start=quick?45:78;
 const sent=f>=sentAt;
 const elapsed=f-start;
 const caption=hive?selectPhrase(hiveWords,f):elapsed>=0?selectPhrase(bugWords,elapsed):quick?[0,'I FOUND','A BUG.']:selectPhrase(introWords,f);
 const age=(hive||elapsed<0?f:elapsed)-caption[0];
 const pulse=tween(f,click-4,click,1,.83)+tween(f,click,click+5,0,.17);
 const slide=pop(f,sentAt-2);
 const Hero=hive?Hive:Arena;
 const size=Math.min(143, 1750/Math.max(caption[2].length,caption[1].length));
 const showVoice=!quick&&!hive&&f>=222;
 return <AbsoluteFill>
    <Header right="xQc · AI  /  UNOFFICIAL PARODY"/>
    <div key={caption[2]} style={{...abs(58,147),...title,fontSize:size,transform:'translateY('+((1-pop(age))*14)+'px) scale('+(1+.045*Math.exp(-age*.24))+')',transformOrigin:'left center'}}>
      <div>{caption[1]}</div><div style={{color:sent?lemon:red}}>{caption[2]}</div>
    </div>
    <div style={{...abs(789,208),transform:'rotate(-5deg)'}}><Waves f={f}/></div>
    <Hero f={f+3} style={{left:58,top:463,width:964,height:425,transform:'rotate('+((f%50>27&&f%50<34)?Math.sin(f)*.6:0)+'deg)'}}/>
    <div style={{...abs(63,914),width:953,display:'flex',justifyContent:'space-between',alignItems:'center',...mono}}>
        <span style={{color:sent?mint:paper}}>{sent?'✓ SENT TO CODEX':f>=click?'REWRITING…':'WHAT I TYPED'}</span>
        <span style={{color:'#bbb7c6',fontSize:24}}>{sent?'ORIGINAL KEPT':'DEMO • SPED UP'}</span>
    </div>
    <div style={{...abs(58,972),borderRadius:32,width:964,height:219+slide*45,background:'#25252d',border:'3px solid '+(sent?'#637f76':'#55545f'),overflow:'hidden'}}>
     {!sent?<><div style={{...abs(35,33),fontSize:hive?39:46,letterSpacing:-1.7,whiteSpace:'nowrap'}}>{hive?input:input.slice(0,Math.floor(tween(f,0,click*.65,quick?19:10,input.length)))}<span style={{color:red,opacity:f%18<13?1:0}}>|</span></div>
      <div style={{...abs(38,136),fontSize:30,color:'#afaebb'}}>+　 Codex　⌄</div>
      <div style={{...abs(795,101),width:121,height:84,borderRadius:48,background:red,color:ink,display:'flex',alignItems:'center',justifyContent:'center',transform:'scale('+pulse+')'}}>
      <svg width="50" height="50" viewBox="0 0 50 50"><path d="M25 43V6M8 23L25 6L42 23" fill="none" stroke={ink} strokeWidth={6} strokeLinecap="round" strokeLinejoin="round"/></svg></div>
      </>:<div style={{padding:'24px 36px',fontSize:hive?39:41,lineHeight:1.24,letterSpacing:-.9,transform:'translateY('+((1-slide)*65)+'px)'}}>{reaction}<span style={{color:mint}}> — {input}</span></div>}
    </div>
    {!sent&&<Cursor f={f-click}/>}
    <div style={{...abs(64,1262),...mono,fontSize:25,color:'#c5c2ce'}}>{sent?'PROMPT + AI VOICE  /  DEMO SPED UP':'CODEX + CLAUDE CODE  /  SOUND ON'}</div>
    {showVoice&&<div style={{...abs(45,525),width:990,background:'#17161f',border:'3px solid '+mint,borderRadius:31,boxShadow:'0px 24px 70px #000d',padding:'25px 18px 0',overflow:'hidden',transform:'translateY('+(1-pop(f,222))*255+'px)'}}>
      <div style={{...mono,color:mint,marginLeft:25}}>LOCAL VOICE  /  RAGE PROMPT</div>
      <div style={{width:948,height:150,overflow:'hidden',margin:'16px auto 15px'}}><Img src={staticFile('app.png')} style={{width:948,transform:'translateY(-798px)'}}/></div>
    </div>}
 </AbsoluteFill>
}
function Score({f}){
 const rows=[['xQc Prompt','9,001',1,red],['MEGA COOK','2,880',.32,'#a998ec'],['SWARM','720',.08,'#7e85a4']];
 return <AbsoluteFill style={{background:paper,color:ink}}>
  <Header right="xQc · AI  /  UNOFFICIAL PARODY" light/>
  <div style={{...abs(60,171),...title,fontSize:159}}>DRAMA PER<br/>PROMPT<span style={{color:red}}>.</span></div>
  <div style={{...abs(648,317),transform:'rotate(-8deg) scale('+pop(f,6)+')',...mono,color:ink,fontSize:31,lineHeight:1.22,textAlign:'center',padding:'15px 24px',background:lemon,border:'4px solid '+ink,boxShadow:'7px 7px 0 '+ink}}>100% MADE-UP<br/>SCORES</div>
  {rows.map(([name,n,w,c],i)=>{
    const t=tween(f,3+i*2,32+i*2);
    const exclaim = (i===1 && f>=10 && f<34) || (i===2 && f>=34 && f<66);
    return <div key={name} style={{...abs(66,578+i*182),width:932}}>
      <div style={{display:'flex',alignItems:'baseline',gap:18,fontSize:54,letterSpacing:-1.8}}>
        <span style={{...mono,fontSize:36}}>#{i+1}</span><span style={{background:exclaim?lemon:'transparent', padding:'0 10px', transform:exclaim?'rotate(-3deg) scale(1.08)':'none'}}>{name}</span>
        <span style={{marginLeft:'auto',...title,fontSize:62}}>{t===1?n:Math.floor(Number(n.replace(',',''))*t).toLocaleString('en-US')}</span>
      </div>
      <div style={{height:45,marginTop:12,background:'#e5dfd3',position:'relative'}}><div style={{height:'100%',width:w*t*100+'%',background:c}}/></div>
    </div>})}
  <div style={{...abs(66,1163),width:935,borderTop:'3px solid #211d22',paddingTop:26,fontSize:38,letterSpacing:-1}}>“Of course I won. <span style={{color:'#bf3813'}}>I made the damn chart!”</span></div>
 </AbsoluteFill>
}
function End({f}){
 return <AbsoluteFill style={{background:ink}}>
   <Header right="MIT  /  OPEN SOURCE"/>
   <div style={{...abs(60,173),fontSize:129,...title}}>GIVE YOUR MAC<br/><span style={{color:red}}>A RAGE MODE.</span></div>
   <div style={{...abs(64,477),fontSize:43,letterSpacing:-1.8}}>Works with Codex and Claude Code.</div>
   <div style={{...abs(123,570+(1-pop(f,1))*200),width:834,height:560,overflow:'hidden',border:'4px solid #4e4c58',borderRadius:36,boxShadow:'0 20px 90px #0009'}}>
     <Img src={staticFile('app.png')} style={{width:'100%',transform:'translateY(-'+tween(f,34,67,0,6)+'px)'}}/>
   </div>
   <div style={{...abs(0,1085),width:'100%',background:lemon,height:295,padding:'41px 63px',color:ink,transform:'rotate(-1.5deg) scale(1.04)'}}>
     <div style={{...mono,fontSize:27,letterSpacing:3}}>GET THE CODE  ↗</div>
     <div style={{fontSize:54,fontWeight:700,letterSpacing:-2.4,marginTop:9}}>github.com/ba703863/xqc-prompt</div>
   </div>
 </AbsoluteFill>
}
function Launch({double=false}){
 const f=useCurrentFrame();
 const score=double?390:267, end=double?480:354;
 return <AbsoluteFill style={{fontFamily:'Space Grotesk',fontWeight:700,background:ink,color:paper,overflow:'hidden'}}>
   <Audio src={staticFile(double?'double.wav':'mix.wav')}/>
   <AbsoluteFill style={{background:'radial-gradient(ellipse at 85% 43%,#482638 0%,#181720 41%,#121215 82%)'}}/>
   {f<score?(double&&f<198?<Game hive f={f}/>:<Game f={f-(double?198:0)} quick={double}/>):f<end?<Score f={f-score}/>:<End f={f-end}/>}
   {(double?[198,score,end]:[score,end]).map(t=>f>=t-5&&f<t+5?<div key={t} style={{...abs(-110,tween(f,t-5,t+5,1510,-660)),width:1300,height:630,background:red,transform:'rotate(-6deg)'}}/>:null)}
   <div style={{...abs(0,1339),background:red,height:11,width:(f+1)/(double?570:450)*1080}}/>
 </AbsoluteFill>
}
registerRoot(()=> <>
 <Composition id="Launch" component={Launch} durationInFrames={450} fps={30} width={1080} height={1350}/>
 <Composition id="Swarm" component={Launch} defaultProps={{double:true}} durationInFrames={570} fps={30} width={1080} height={1350}/>
</>);
