// PVZ Mint original wild dog poses. Run node tools/author_wild_dog.mjs from project root.
import { writeFileSync } from 'node:fs';
const W=208,H=136,COLS=6,STEP=16,CHOMP=14,ink='#242822';
const defs='<defs>'+[
 ['body','#a5ad8d','#818e73','#52634e'],['head','#bdc39f','#929e7d','#627259'],
 ['muzzle','#b5b995','#7f906e','#637457'],['ear','#605947','#795f50','#b17b63'],
 ['leg','#879678','#64765b','#526454'],['red','#ffc67e','#ff6650','#bc312d'],
 ['nose','#657264','#323a34','#252923'],
].map(([id,a,b,c])=>'<linearGradient id="'+id+'" x1=".22" y1="0" x2=".66" y2="1"><stop stop-color="'+a+'"/><stop offset=".51" stop-color="'+b+'"/><stop offset="1" stop-color="'+c+'"/></linearGradient>').join('')+'</defs>';
const n=v=>Number(v.toFixed(2)), p=(x,y)=>n(x)+' '+n(y), c=(a,b)=>a.map((v,i)=>v+b[i]),
  mul=(a,s)=>a.map(v=>v*s), norm=a=>mul(a,1/(Math.hypot(...a)||1)),
  off=(a,d,w)=>p(...c(a,mul(d,w))), smooth=v=>v*v*(3-2*v), mix=(a,b,t)=>a+(b-a)*t;
const P=(d,f,s=ink,w=2.8,extra='')=>'<path d="'+d+'" fill="'+f+'" stroke="'+s+'" stroke-width="'+w+'" stroke-linecap="round" stroke-linejoin="round" '+extra+'/>';
const G=(s,t='')=>'<g'+(t?' transform="'+t+'"':'')+'>'+s+'</g>';
const ellipse=(x,y,rx,ry,f)=>'<ellipse cx="'+x+'" cy="'+y+'" rx="'+rx+'" ry="'+ry+'" fill="'+f+'"/>';
const ro=(a,x,y)=>'rotate('+n(a)+' '+p(x,y)+')';
const tr=(x,y)=>'translate('+p(x,y)+')';
function limb(ax,ay,fx,fy,thigh,shin,bend,hind,far) {
  const delta=[fx-ax, fy-6-ay], f=norm(delta), D=Math.hypot(...delta);
  const dist=Math.max(3,Math.min(thigh+shin-.08,D));
  const along=(thigh*thigh-shin*shin+dist*dist)/(2*dist);
  const k=c([ax,ay],c(mul(f,along),mul([-f[1],f[0]],bend*Math.sqrt(Math.max(0,thigh*thigh-along*along)))));
  const [kx,ky]=k, e=c([ax,ay],mul(f,dist)), s=[ax,ay], u=norm([kx-ax,ky-ay]), v=norm([e[0]-kx,e[1]-ky]);
  const ul=[-u[1],u[0]], vl=[-v[1],v[0]], j=norm(c(ul,vl)), thick=hind?9.7:7.7, [x,y]=e;
  const d=['M',off(s,ul,thick),'Q',off(c(s,mul(u,10)),ul,thick+1.5),off(k,j,4.3),'Q',off(c(k,mul(v,6.5)),vl,4),p(x-3.1,y-.8),
    'C',p(x-4.9,y+.3),p(x-11.7,y+.9),p(x-10.8,y+5.2),'Q',p(x-4.8,y+5.8),p(x+5,y+5.4),'Q',p(x+6.3,y+3.8),p(x+3.7,y-.4),
    'Q',off(c(k,mul(v,8)),vl,-4.3),off(k,j,-4.8),'Q',off(c(s,mul(u,11)),ul,-thick-1.1),off(s,ul,-thick),'Q',p(ax,ay-7.3),off(s,ul,thick),'Z'].join(' ');
  return P(d,far?'#4a594a':'url(#leg)',far?'#2b342e':ink,far?2.5:2.65)
    +P('M '+p(x-6.7,y+3.4)+' l .9 .8 M '+p(x-3.1,y+3.7)+' l .8 1.02','none',far?'#343b31':'#39473b',1.05)
    +(far?'':P('M '+off(c(s,mul(u,7)),ul,3.8)+' Q '+off(c(s,mul(u,13)),ul,3.4)+' '+off(c(k,mul(u,-1)),ul,1.3),'none','#a3ac8b',1.4,'opacity=".57"'));
}
function foot(t,x,rear=false,far=false) {
  const q=((t%1)+1)%1,s=q<.62?q/.62:(q-.62)/.38,a=rear?15:18,h=rear?11:14;
  return [x+(q<.62?mix(-a,a,s):mix(a,-a,smooth(s))), (far?108.2:110.3)-(q<.62?0:h*Math.pow(Math.sin(Math.PI*s),1.15))];
}
const torso =
  P('M67 56 Q74 48 79 47 l-1-6 10 5 9-5-1 5 C112 44 123 51 138 49 Q151 49 155 58 Q158 63 154 71 l3 7-7-2 Q145 84 136 80 Q131 77 127 72 Q117 74 112 81 Q101 88 91 87 l-4 3-2-7 Q78 82 76 76 l-8 1 3-5 0-8-7-3Z','url(#body)')
  +P('M85 50 Q92 48 99 48 C111 48 122 54 135 53 Q147 52 151 60 Q144 56 139 59 Q130 61 119 56 C105 52 100 57 91 59Z','#b8bc98','none',0,'opacity=".62"')
  +P('M79 67 C85 74 94 78 103 77 Q111 75 118 70 Q121 68 130 69 Q139 75 146 72 l0 5-10 1-9-7 Q115 75 109 82 93 87 85 82Z','#49624c','none',0,'opacity=".68"')
  +P('M93 61 Q97 64 99 71 M103 60 Q107 64 109 70 M114 61 Q117 64 119 67','none','#495e4a',2,'opacity=".7"')
  +P('M93 59 Q97 61 99 67 M103 58 Q108 60 110 65','none','#bcc19a',1.05,'opacity=".70"')
  +P('M142 57 Q149 61 148 66 M129 55 l6 2 M133 65 l4 1','none','#677a60',1.5)
  +P('M81 54 q8-5 13-5 M137 51 q6-1 10 2','none','#d4c098',.9,'opacity=".60"');
const whip=P('M146 53 Q156 58 167 54 C174 52 178 47 180 40 Q182 34 185 31 Q190 35 186 40 l2 0 Q186 54 175 61 Q163 67 147 62Z','url(#body)')
  +P('M160 57 Q176 54 184 39','none','#c0bc98',1.35,'opacity=".63"')+P('M164 62 Q173 60 177 57','none','#465949',1.2);
function head(jaw,ear,wink) {
  const t=jaw*Math.PI/180, j=[52-33*Math.cos(t)-3*Math.sin(t),56-33*Math.sin(t)+3*Math.cos(t)];
  return P('M46 50 Q54 42 63 44 Q76 45 85 53 Q83 61 89 62 l-8 4 1 4-10-2 Q64 78 53 72 l-1-7-9-6Z','url(#body)','none',0)
    +P('M50 62 Q51 72 58 74 Q64 77 72 70 l9 3','none','#3a4839',1.75)
    +P('M36 34 Q31 26 34 16 Q35 12 39 15 Q50 20 54 35Z','#626c54',ink,2.6)
    +P('M38 29 Q35 23 37 18 Q46 23 49 31Z','#996b5b','none',0)
    +P('M18 53 Q30 48 52 51 Q62 55 55 64 Q43 '+n(j[1]+4)+' '+p(...j)+' Q15 '+n(j[1]-3)+' 18 53Z','#342724','#302824',2.25)
    +(jaw<-8?P('M28 '+n(j[1]-4)+' Q40 '+n(j[1])+' 47 61 Q40 69 25 '+n(j[1]-1)+'Z','#9c615d','none',0):'')
    +G(P('M54 56 Q60 58 51 65 Q48 69 42 70 l-4 1-1-2 Q27 68 20 64 Q15 61 18 57 Q27 61 34 60 Q44 59 54 56Z','url(#muzzle)',ink,2.45)
      +P('M21 59 l1.5-3.2 2.6 4.1 M31 60 l2.4-4.8 2.2 4.3 M40 59 l2.1-3.2 1.5 2.6','#eee4be','#554838',.7)
      +P('M26 65 Q38 69 47 65','none','#afb896',1.1),ro(jaw,52,56))
    +P('M19 50 Q22 44 28 43 l5-6 Q35 31 42 30 l8 1 Q57 26 63 31 Q75 33 78 43 Q81 54 72 60 l1 4-6-2-1 5-4-3 Q54 65 48 58 Q41 56 38 58 L32 57 Q27 58 23 55 L18 57 12 54Z','url(#head)')
    +P('M14 49 Q24 46 35 47 Q44 47 49 52 Q44 57 38 57 L33 55 Q24 59 16 55Z','url(#muzzle)','none',0)
    +P('M19 55 l1.8 5.0 q2.8-1.9 4.2-5.7 M28 55 l2 4.6 2.2-4.2 M36 55 l1.3 4.2 2.5-3.8','#f5e7ba','#5f513c',.85)
    +P('M14 48 Q20 46 23 50 Q19 52 18 55 Q15 57 11 54 Q8 52 10 50Z','url(#nose)',ink,1.8)
    +P('M13 50 Q16 48 18 50 M21 47 Q27 45 32 47 M36 35 Q42 32 47 34','none','#c5c19c',1.2,'opacity=".7"')
    +P('M24 52 l.1 0 M28 51 l.1 0 M31 53 l.1 0','none','#465649',1.35)
    +P('M40 44 Q42 36 49 36 Q55 36 59 42 Q54 50 47 50 Q42 50 40 44Z','#3f4636','#354033',1.95)
    +(wink?P('M42 43 Q50 40 55 43','none','#d3624e',2.25):
      P('M43 43 Q47 39 54 41 Q54 47 49 47 Q44 47 43 43Z','url(#red)','#682c28',.85)
      +ellipse(47.2,43.5,1.18,2.23,'#a02f29')+ellipse(46.35,41.92,.88,.67,'#ffe8ae'))
    +P('M41 39 Q46 35 52 38 l4 1 M52 52 Q57 54 62 51','none','#364533',2.1)
    +P('M57 48 l3-2 1 5 2-2 M65 56 q3-1 6-4','none','#617759',1.05,'opacity=".78"')
    +G(P('M58 37 Q54 31 57 24 Q60 15 69 8 Q74 5 77 10 l4 7-7-1 Q73 19 75 24 l-3 3 Q71 35 64 40Z','url(#head)',ink,2.75)
      +P('M61 33 Q59 27 63 22 Q65 17 72 12 Q72 15 70 19 l-2 6-2 5Z','url(#ear)','#665649',.8)
      +P('M67 14 Q70 10 75 10 M62 35 q2 1 4-1','none','#c7bc98',1.1,'opacity=".72"'),ro(ear,63,35));
}
function stride(t) {
  const wave=Math.sin(t*Math.PI*4),swell=Math.sin(t*Math.PI*2);
  return { feet:[foot(t+.51,70,false,true),foot(t+.03,145,true,true),foot(t,83),foot(t+.53,139,true)],
    bx:0,by:wave*1.45,hx:0,hy:.9*wave,angle:2.1*swell,ear:3.5*swell,tail:8*Math.sin(2*Math.PI*(t+.15)),jaw:-2.6+1.75*wave };
}
const chewing=[
 [0,0,0,0,0,-2,2],[.14,1,-.8,3,-1,-6,12],[.31,2,-2,3,-4,-14,25],
 [.49,1,-1,-2,-2,-20,34],[.65,-2,1,-7,0,-19,34],[.84,-4,2,-9,3,-15,26],
 [1,-5,2.5,-12,4,-12,0],[1,-5,2.5,-12,4,-12,0],[.97,-5,2,-11,3,-11,1],
 [.87,-4,2,-9,2,-9,5],[.65,-2,1,-6,1,-6,11],[.42,-1,.5,-3,0,-3,9],[.19,0,0,-1,0,-1,5],[0,0,0,0,0,-2,2],
];
function chomp(i) {
  const [a,bx,by,hx,hy,angle,j]=chewing[i];
  return { feet:[[65,107.8],[148,108.2],[74,110.3],[142,110.3]],bx,by,hx,hy,angle,ear:mix(2,-10,a),tail:mix(-4,-19,a),jaw:-j,wink:i===6||i===7 };
}
function drawing({feet,bx,by,hx,hy,angle,ear,jaw,wink,tail}) {
  const hindFar=limb(135+bx,62+by,...feet[1],28,21,1,true,true),foreFar=limb(82+bx,62+by,...feet[0],27.5,23,-1,false,true);
  const front=limb(88+bx,61+by,...feet[2],27.0,24.0,-1,false,false),rear=limb(139+bx,62+by,...feet[3],28,24,1,true,false);
  const shoulder=P('M85 55 Q97 55 99 66 l-5 3 0 4-5-3-6 4-1-5-6 1 4-6 Q77 60 85 55Z','url(#body)','none',0)
    +P('M83 61 Q87 58 93 60 M90 70 l4-4','none','#b1b795',1.1,'opacity=".65"');
  const flank=P('M131 56 Q142 51 150 58 Q154 64 149 71 l-2 1-1 5-3-4-5 3 Q138 71 133 69Z','url(#body)','none',0)
    +P('M138 58 Q145 57 148 62','none','#b5b998',1.1,'opacity=".58"');
  return hindFar+foreFar+G(G(whip,ro(tail,148,58))+torso,tr(bx,by))+rear+G(flank,tr(bx,by))+front+G(shoulder,tr(bx,by))
    +G(head(jaw,ear,wink),tr(bx+hx,by+hy)+' '+ro(angle,70,58));
}
function svg(w,h,body) {
  return '<svg xmlns="http://www.w3.org/2000/svg" width="'+w*2+'" height="'+h*2+'" viewBox="0 0 '+p(w,h)+'">'+defs+body+'</svg>';
}
const cels=[...Array.from({length:STEP},(_,i)=>stride(i/STEP)),...Array.from({length:CHOMP},(_,i)=>chomp(i))];
writeFileSync('assets/combat/wild_dog_cels.svg',svg(W*COLS,H*Math.ceil(cels.length/COLS),
  cels.map((pose,i)=>G(drawing(pose),tr(i%COLS*W+14,Math.floor(i/COLS)*H+10))).join('')));
