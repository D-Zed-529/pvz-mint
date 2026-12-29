// Offline vector workshop for the Mint street cast. Run with "node tools/street_ink.mjs".
// The renderer never parses paths or builds meshes at runtime. All ten expressions
// share this master silhouette, eye direction, mouth target and collar position.
import { writeFileSync } from 'node:fs'
const save=(file,str)=>writeFileSync(new URL('../assets/combat/'+file+'.svg', import.meta.url),str,'utf8')
const ink='#281c1b'
const P=(d,c,s=0,line=ink)=>'<path d="'+d+'" fill="'+c+'"'+(s?' stroke="'+line+'" stroke-width="'+s+'"':'')+'/>'
const ellipse=(x,y,rx,ry,c)=>'<ellipse cx="'+x+'" cy="'+y+'" rx="'+rx+'" ry="'+ry+'" fill="'+c+'"/>'
const group=(move,text)=>'<g transform="'+move+'">'+text+'</g>\n'
const grad=(name,stops,x='0',y='1')=>'<linearGradient id="'+name+'" x1="0" y1="0" x2="'+x+'" y2="'+y+'">'+stops.map(([k,v])=>'<stop offset="'+k+'" stop-color="'+v+'"/>').join('')+'</linearGradient>'
const svg=(w,h,defs,art)=>'<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'">\n<!-- Generated with tools/street_ink.mjs -->\n<defs>'+defs+'</defs>\n<g stroke-linecap="round" stroke-linejoin="round">'+art+'</g></svg>\n'
const palette=grad('olive',[[0,'#dbd9ad'],[.55,'#bab895'],[1,'#989978']],'.28','.95')+
grad('ivory',[[0,'#fff8e1'],[.68,'#ffedbe'],[1,'#dfbd8b']],'.36','1')+
grad('gum',[[0,'#2e191a'],[1,'#722c28']],'.2','1')+
grad('orange',[[0,'#ffb54b'],[.43,'#f68731'],[.82,'#d8561e'],[1,'#a23216']],'1','.3')+
grad('tin',[[0,'#c6d1d5'],[.25,'#9faabe'],[.63,'#8992a1'],[1,'#555768']],'1','.18')+
grad('rim',[[0,'#feead0'],[.45,'#bdafa9'],[1,'#745345']],'.09','1')
const collar = P('M207 328 Q238 324 266 296 C265 329 273 353 302 381 Q281 406 246 405 Q233 375 205 373Z','#87866a',12)+
P('M229 354 Q241 380 267 391 L243 395 L219 371Z','#565748')
function face(clamped,wear){
  // The jaw and neck share their upper contour in every expression.
  const jaw=clamped?'C85 328 118 308 126 333 Q94 334 97 349 Q102 374 132 381 Q146 391 177 381 L238 359 Q260 350 265 324':
  'C113 316 152 291 181 314 Q212 339 181 364 L143 364 Q115 357 112 371 C109 392 135 406 161 405 C187 405 206 389 227 369 Q257 353 265 324'
  const base='M265 324 Q275 305 296 298 C357 279 357 195 320 149 C256 72 144 91 112 165 Q80 174 80 214 Q55 222 56 246 Q56 271 88 275 L77 289 Q67 301 84 307 '+jaw+'Z'
  let art = collar + P(base,'url(#olive)',13)
  art += P('M286 125 C318 160 317 209 277 223 C306 258 277 279 257 285 Q237 291 224 311 C246 302 265 307 261 325 Q269 302 289 294 C348 274 349 211 324 166 Q312 139 286 125Z','#77775d')
  art += P('M284 232 Q307 271 259 288 Q246 292 238 303 Q252 295 269 292 Q304 285 304 257 Q302 242 284 232Z','#474534')
  art += P('M114 166 Q172 94 235 118 Q209 114 175 137 Q153 154 114 166Z','#f5e6b6')
  art += P('M201 180 C225 165 270 172 282 198 Q260 196 237 208 L103 253 L106 218Z','#858363')
  // A single tapered upper lid rather than multiple creases or acne.
  art += P('M74 211 C89 185 112 190 131 199 Q142 202 152 180 Q144 206 172 191 C204 166 244 175 265 196 Q187 178 155 226 L125 226 Q112 203 74 211Z','#4c4636')
  if(wear)art+=P('M93 167 Q212 102 318 175 L319 218 Q232 184 205 197 Q137 194 81 216Z','#65634c')
  // Far eye: attached to the brow, not surrounded by a second dark ring.
  art += P('M67 214 Q85 197 107 207 Q131 218 121 246 C109 282 65 273 58 249 Q51 229 67 214Z','url(#ivory)',10)
  art += ellipse(81,236,8.3,10.1,'#261b1a')
  art += P('M151 238 C148 209 171 183 208 183 C241 183 266 203 265 234 C265 269 239 285 205 283 C177 282 152 263 151 238Z','url(#ivory)',11.8)
  art += P('M229 194 Q256 212 238 246 Q221 276 181 271 Q197 282 224 276 Q264 267 258 226 Q256 200 229 194Z','#e3bf88')
  art += ellipse(182,237,10.5,12,'#251b18')
  art += P('M98 267 Q115 250 121 239 Q132 227 151 250 L166 275 Q143 268 126 273 L89 290Z','#c7c49a')
  art += P('M122 248 Q111 244 106 259 Q102 272 110 273 Q120 274 122 248 Z M133 249 Q139 245 147 257 Q156 272 145 273 Q133 274 133 249Z','#35231e')
  art += P('M103 274 Q107 258 116 247 Q107 262 103 282 L83 295Z','#eae0ae')
  if(!wear)art+=P('M295 258 C309 242 327 246 322 263 C318 277 309 278 300 282 Q306 265 311 262 Q309 255 295 258Z','#52523e')
  if(clamped){
    art+=P('M93 302 C134 282 184 290 207 319 Q222 345 192 344 C147 338 111 349 101 337 Q95 331 93 302Z','#f9e1b1',10.5)
    art+=P('M125 297 L129 339 M162 300 L158 337 M193 310 L184 339','none',6.5,'#6b4934')
    art+=P('M109 354 C139 344 173 347 200 351 Q171 351 154 358 Q119 369 109 354Z','#e2dab2')
    art+=P('M145 381 Q208 360 225 343 L235 309 Q254 301 273 298 Q260 312 258 331 Q253 344 232 354 L179 374Z','#747258')
  }else{
    art+=P('M93 303 C135 280 196 292 209 327 C224 371 184 391 141 383 Q118 382 116 371 Q116 364 143 361 Q162 353 147 321 L119 320 Q100 321 93 303Z','url(#gum)',10)
    art+=P('M154 364 Q156 340 183 336 Q207 332 204 353 Q193 375 164 376Z','#cf634a')
    art+=P('M98 303 Q115 295 134 297 L136 323 Q117 329 105 326Z M156 298 L186 306 Q188 322 181 330 L153 326Z','#ffebbd',7.6)
    art+=P('M122 357 L149 358 Q156 373 153 381 L119 379Z M168 354 L192 350 L195 368 L168 379Z','#fce1aa',7)
    art+=P('M147 397 Q175 398 205 373 Q227 358 233 320 Q251 311 260 306 Q250 319 250 332 Q240 347 218 361 Q181 399 147 397Z','#74735b')
  }
  return art
}

function crown(bucket,worn){
 let a=''
 if(!bucket){
   const edge=worn?'M104 125 L145 80 L139 69 L220 -15 Q238 -31 269 -28 Q295 -25 312 13 L289 17 Q274 14 269 2 L279 44 L262 64 L294 85 L307 161Z':'M102 120 L224 -14 Q246 -38 263 -26 Q279 -22 281 -3 L313 162Z'
   a+=P(edge,'url(#orange)',12)
   a+=P(worn?'M165 53 Q211 42 271 71 L292 91 L295 104 Q220 73 146 86 L144 75Z':'M166 58 Q215 42 284 68 L294 107 Q224 78 134 94Z','#fff1c9')
   a+=P(worn?'M189 37 Q229 -26 257 -20 L238 -13 L202 39Z':'M177 51 L222 5 Q238 -18 254 -22 Q227 12 204 48Z','#ffcc6c')
   a+=P(worn?'M266 1 L278 48 L256 62 L284 87 L298 150 L267 141 L246 94 L235 70 Q260 63 266 1Z':'M271 -8 L305 145 Q290 136 266 129 Q276 26 271 -8Z','#ad461e')
   if(worn)a+=P('M244 59 L271 38 L260 65 L290 88 L279 99 L288 145 L269 135 L263 105 L256 88 L263 78Z','#40251e')
 }else{
   a+=P('M104 129 L148 -2 Q221 -20 311 14 L311 163Z','url(#tin)',12)
   a+=P('M123 113 L156 5 L180 7 L144 118Z','#dbe1dd')
   a+=P('M245 132 L267 11 L305 19 L305 152Z','#545567')
   a+=P('M143 4 Q140 -11 170 -12 Q246 -17 307 5 Q325 13 311 32 Q224 3 143 14Z','url(#rim)',9)
   a+=P('M154 1 Q215 -15 289 5 Q224 -1 154 6Z','#f4edda')
   if(worn){
     a+=P('M213 95 L274 50 L241 106 L193 83Z','#4b4954')
     a+=P('M191 82 L253 47 L213 95Z','#dfe4e3')
   }else{
     a+=P('M260 123 Q253 103 269 94 Q291 90 296 115 Q299 133 282 141Z','url(#rim)',8)
     a+=P('M269 104 Q282 96 288 116 L273 125Z','#716566')
   }
 }
 const notch=bucket&&worn?'Q279 173 268 145 L257 179':'Q271 181 249 174'
 a+=P('M76 168 C80 101 201 92 292 140 Q347 168 335 208 Q331 228 322 232 Q303 197 288 194 '+notch+' Q170 148 96 192 Q80 193 76 168Z',bucket?'#6a6c7a':'#674238',11)
 a+=P('M85 164 Q104 114 202 124 Q271 129 311 164 Q269 143 201 139 Q121 134 85 164Z',bucket?'#dae0d9':'#efc6a0')
 a+=P('M97 186 Q135 151 225 164 L245 169 Q146 165 95 191Z','#342626')
 if(bucket&&worn)a+=P('M251 175 L267 145 L289 187 L278 184 L267 171 L262 180Z','#291e21')
 return a
}
// Both hats use the same master and contact shadow, never a loose overlay on the head.
let book=''
for(let row=0;row<2;row++){
 for(let col=0; col<5;col++){
   const portrait=face(!row,col)+(col?crown(col>2,col%2===0):'')
   book+=group('translate('+ (col*400) +','+(56+row*488)+')',portrait)
 }
}
save('street_ink',svg(2000,976,palette,book))

// Hip, knee and ankle in the live rig describe two 200-unit segments.
// Index by the sideways bow, not by time: grounded, biting or falling bodies
// share one continuous outer seam. Horizontal seam through the knee: none.
const D=200, count=48
const xy=(x,y)=>x.toFixed(2)+' '+y.toFixed(2)+' '
function denim(bow){
 const x=bow,y=Math.sqrt(D*D-x*x),c=y/D,s=x/D
 const A=(t,w)=>xy(-x*t+w*c*.91,y*t+w*s*.91)
 const B=(t,w)=>xy(-x+x*t+w*c*.91,y+y*t-w*s*.91)
 const K=(u,v)=>xy(-x+u*.91,y+v)
 const crease=Math.min(68/Math.max(.45,c),111)
 const hem='Q'+B(1.115,54)+B(1.11,27)+'L'+B(1.05,4)+'Q'+B(1.09,-22)+B(1.115,-63)
 const path='M'+A(.08,-81)+
 'C'+A(-.35,-86)+A(-.42,44)+A(-.14,79)+
 'Q'+A(.18,102)+A(.34,76)+
 'C'+A(.51,74)+A(.72,65)+K(crease+18,-15)+
 'Q'+K(crease-4,-1)+K(crease+4,9)+
 'C'+B(.68,47)+B(.87,64)+B(1.06,82)+hem+
 'Q'+B(.98,-57)+B(.83,-61)+
 'Q'+B(.62,-58)+B(.22,-68)+
 'Q'+K(-83,0)+A(.82,-70)+
 'Q'+A(.50,-83)+A(.08,-81)+'Z'
 const shade='M'+A(-.22,58)+'Q'+A(.07,44)+A(.23,36)+
 'C'+A(.55,28)+A(.78,44)+K(1,-41)+
 'Q'+K(16,-21)+K(23,-12)+
 'L'+K(8,3)+'Q'+K(20,7)+B(.32,12)+
 'C'+B(.71,34)+B(.77,35)+B(.95,41)+
 'L'+B(.87,8)+'Q'+B(1,31)+B(1.083,25)+'L'+B(1.02,64)+
 'Q'+B(.87,46)+K(crease+1,12)+'Q'+K(crease-8,3)+K(crease+11,-19)+
 'Q'+A(.60,65)+A(.31,72)+'Q'+A(.1,88)+A(-.22,58)+'Z'
 const light='M'+A(.06,-62)+'C'+A(.28,-81)+A(.64,-62)+A(.89,-44)+
 'Q'+A(.58,-46)+A(.47,-35)+'L'+A(.65,-49)+
 'Q'+A(.33,-60)+A(.17,-31)+'Z'
 const lightCalf='M'+K(-40,2)+'Q'+B(.22,-43)+B(.79,-44)+'Q'+B(.44,-18)+K(-37,19)+'Z'
 return P(path,'#575571',11,'#201c24')+P(shade,'#3b374d')+P(light,'#827f9b')+P(lightCalf,'#78758d')+
 P('M'+B(.78,57)+'L'+B(.68,13)+'Q'+B(.72,41)+B(.65,58)+'Z','#302e41')+
 P(path,'none',10,'#211c21')
}
let trousers=''
for(let i=0;i<count;i++){
 const x=(i%8)*252+176,y=Math.floor(i/8)*370+77
 trousers+=group('translate('+x+','+y+') scale(.60625)',denim(i*4))
}
save('street_denim',svg(2016,2220,'',trousers))
