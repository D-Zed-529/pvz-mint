"""Authoring tool. Each discrete growth state is rendered as one registered SVG cel."""
import itertools, json, math, sys
from pathlib import Path
ROOT=Path(sys.argv[1])
OUT=ROOT/'assets/ui/growth/tree_portraits'
OUT.mkdir(parents=True,exist_ok=True)
DB=ROOT/'data/yard_growth_preview.json'
db=json.loads(DB.read_text(encoding='utf-8'))
def P(x,y): return (float(x),float(y))
def mix(a,b,t): return (a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
def cubic(q,t):
    return mix(mix(mix(q[0],q[1],t),mix(q[1],q[2],t),t),mix(mix(q[1],q[2],t),mix(q[2],q[3],t),t),t)
def f(p): return f'{p[0]:.2f},{p[1]:.2f}'
def line(p,clr,w=1,alpha=1):
    return f'<path d="M{" L".join(map(f,p))}" fill="none" stroke="{clr}" stroke-width="{w}" opacity="{alpha}" stroke-linecap="round" stroke-linejoin="round"/>'
def poly(p,fill): return f'<path d="M{" L".join(map(f,p))}Z" fill="{fill}"/>'
def shade(hex,factor):
    a=[int(hex[i:i+2],16) for i in (1,3,5)]
    return '#'+''.join(f'{min(255,round(t*factor)):02x}' for t in a)
def ribbon(q,width,tip,tone='bark'):
    counts=28
    edge,low,shine,inner,grain=[],[],[],[],[]
    for j in range(counts+1):
        t=j/counts;p=cubic(q,t);p0=cubic(q,max(0,t-.004));p1=cubic(q,min(1,t+.004))
        dx,dy=p1[0]-p0[0],p1[1]-p0[1];d=math.hypot(dx,dy)
        n=(dy/d,-dx/d)
        w=(tip+(width-tip)*(1-t)**1.23)*.5
        def put(s): return (p[0]+n[0]*s*w,p[1]+n[1]*s*w)
        edge.append(put(1));low.append(put(-1));inner.append(put(-.20))
        shine.append(put(.53));grain.append(put(-.03+.12*math.sin(t*13)))
    fill='url(#wood)' if tone=='bark' else 'url(#greenwood)'
    out=poly(edge+low[::-1],fill)+poly(low+inner[::-1],'#574837' if tone=='bark' else '#354b38')
    out+=line(edge,'#4e4b36' if tone=='bark' else '#48583b',1,.77)
    out+=line(low,'#2b392c',1,.77)
    out+=line(shine,'#d1aa76' if tone=='bark' else '#c7cc79',max(.75,width*.035),.62)
    if width>17:
        out+=line(grain[3:22],'#c39967',1.05,.44)+line(grain[8:18],'#402f29',.85,.42)
    return out
# Local x/y are measured from the exact petiole attachment, never from the center of the leaf.
SHAPES=[
'M0 -4 C-12 -9 -22 -26 -16 -39 Q-9 -53 21 -57 C26 -39 17 -14 4 -7Z',
'M0 -5 Q-8 -8 -16 -14 L-13 -19 -26 -26 -20 -29 -24 -40 -12 -37 -11 -50 -5 -46 0 -58 6 -46 13 -50 13 -36 25 -39 20 -29 26 -25 14 -17 18 -14 Q9 -8 0 -5Z',
'M0 -5 Q-1 -13 -16 -20 C-30 -27 -33 -40 -25 -47 Q-21 -51 -13 -52 L-6 -54 -1 -49 4 -54 Q12 -54 18 -50 Q32 -49 32 -38 Q30 -28 16 -20 Q3 -13 0 -5Z',
'M0 -5 L-9 -14 -24 -16 -19 -22 -31 -32 -21 -33 -23 -43 -10 -39 -7 -52 -2 -49 2 -61 7 -48 13 -52 14 -39 26 -45 24 -33 33 -32 23 -22 27 -16 11 -15Z',
'M0 -5 C-7 -15 -29 -25 -24 -43 Q-18 -58 -3 -48 Q10 -63 22 -51 C36 -39 17 -15 0 -5Z',
'M0 -5 C-11 -6 -22 -15 -16 -22 C-31 -25 -26 -36 -17 -38 Q-28 -48 -10 -48 Q-9 -62 3 -60 Q16 -59 12 -49 Q29 -48 19 -36 Q32 -28 18 -22 Q24 -11 3 -6Z',
]
VEINS=[
'M0 -6 Q2 -25 15 -48 M4 -20 L-8 -30 M8 -29 L19 -34 M11 -39 L5 -45',
'M0 -6 Q1 -30 1 -49 M0 -16 Q-11 -22 -20 -31 M1 -25 Q12 -28 18 -34 M0 -33 L-9 -41',
'M0 -6 Q-15 -25 -23 -42 M0 -6 Q-7 -28 -11 -44 M0 -6 Q1 -26 3 -45 M0 -6 Q13 -29 21 -43 M0 -6 Q19 -24 27 -35',
'M0 -6 Q1 -30 2 -53 M0 -16 Q-13 -24 -23 -33 M1 -23 Q16 -28 25 -35 M1 -35 L-6 -42 M3 -37 L13 -43',
'M0 -6 Q-4 -19 -3 -47 M-1 -18 Q-12 -22 -18 -33 M-2 -24 Q9 -31 18 -37',
'M0 -6 Q2 -32 3 -52 M1 -19 L-14 -27 M2 -24 L16 -33 M2 -38 L-11 -43 M3 -41 L10 -49',
]
A=[(501,389),(379,337),(502,270),(624,331),(311,263),(530,197),(705,257),(237,200),(520,127),(776,192)]
ROT=[-27,-49,-11,43,-38,21,57,-49,-15,51]
SCALE=[.83,.74,.74,.74,.71,.72,.70,.71,.71,.72]
EDGES=[
([],[],[],[]),
(((501,395),(471,370),(411,385),A[1]),((A[1],(350,330),(335,287),A[4])),((A[4],(281,249),(268,226),A[7])),[]),
(((501,389),(520,345),(493,326),A[2]),((A[2],(503,241),(524,221),A[5])),((A[5],(545,167),(514,154),A[8])),[]),
(((501,391),(529,359),(589,362),A[3]),((A[3],(649,313),(675,285),A[6])),((A[6],(732,244),(753,206),A[9])),[]),
]
KEYS=[(0,0),(1,0),(2,0),(3,0),(1,1),(2,1),(3,1),(1,2),(2,2),(3,2)]
IDX={tag:i for i,tag in enumerate(KEYS)}
def leaf(anchor,angle,k,shape,scale,lit=False,outline=False):
    key=db[k]
    color=key['color'];hi=key['light']
    if not lit and not outline:
        color=shade(color,.81);hi=shade(hi,.78)
    tint=f'{"on" if lit else "off"}{k}'
    edge='#eae7af' if outline else shade(color,.44)
    pat=SHAPES[shape]; vein=VEINS[shape]
    o=f'<g transform="translate({anchor[0]:.2f} {anchor[1]:.2f}) rotate({angle:.2f}) scale({scale:.4f})">'
    if outline:
        return o+f'<path d="{pat}" fill="none" stroke="#eadba0" stroke-width="2.4" stroke-linejoin="round"/></g>'
    o+=f'<path d="M0 1 Q-1 -4 1 -10" fill="none" stroke="{shade(color,.6)}" stroke-width="3.3" stroke-linecap="round"/>'
    o+=f'<path d="{pat}" fill="url(#{tint})" stroke="{edge}" stroke-width="1.35" stroke-linejoin="round"/>'
    o+=f'<path d="{vein}" fill="none" stroke="{shade(color,.63)}" stroke-width="1" stroke-linecap="round" opacity=".88"/>'
    o+=f'<path d="M1 -9 Q1 -16 2 -23" fill="none" stroke="{hi}" stroke-width="1.1" opacity=".68" stroke-linecap="round"/></g>'
    return o
def defs():
    s='<defs><linearGradient id="wood" x1="0" y1="1" x2=".87" y2="0"><stop stop-color="#76583f"/><stop offset=".7" stop-color="#a38156"/><stop offset="1" stop-color="#89764f"/></linearGradient><linearGradient id="greenwood" x1="0" y1="1" x2=".75" y2="0"><stop stop-color="#62734b"/><stop offset="1" stop-color="#97a964"/></linearGradient>'
    for i,p in enumerate(db):
        for lit,factor in [('on',1),('off',.80)]:
            s+=f'<linearGradient id="{lit}{i}" x1=".19" y1="1" x2=".8" y2="0"><stop stop-color="{shade(p["color"],factor)}"/><stop offset=".8" stop-color="{shade(p["light"],factor)}"/><stop offset="1" stop-color="{shade(p["light"],factor*1.04)}"/></linearGradient>'
    return s+'</defs>'
DEFS=defs()
# Seedling cels share the same point in the soil. Tip coordinates are also the click targets.
EARLY = [
    ((493,499),(479,488),(492,463),(497,452), 31, .75, 13.0),
    ((493,499),(471,481),(484,436),(501,416), 8, .81, 14.0),
]
def young_portrait(k, outline=False):
    p0,p1,p2,tip,angle,size,width=EARLY[k]
    blade=leaf(tip,angle,0,0,size,True,outline)
    if outline:
        return blade
    # Saturated chlorophyll and a soft rim, not the muted color of the adult bark.
    stem=ribbon((p0,p1,p2,tip),width,3.6,'green')
    return planted(stem+blade,0)

def early_center(k):
    _,_,_,tip,angle,size,_=EARLY[k]
    # Interior of the leaf, measured over the midrib instead of from the stem.
    dx,dy=4*size,-32*size
    a=math.radians(angle)
    return [round(tip[0]+dx*math.cos(a)-dy*math.sin(a),2),
            round(tip[1]+dx*math.sin(a)+dy*math.cos(a),2)]


# The same viewBox contains the body of the bowl, damp soil, plant and foreground rim.
# Paint order matters: back rim -> soil & contact shadow -> stem/roots -> foreground soil -> lip.
POT_DEFS="""<clipPath id="below_soil"><rect x="0" y="0" width="1000" height="495.8"/></clipPath><linearGradient id="clay" x1="0%" y1="10%" x2="100%" y2="78%">
<stop stop-color="#b9764d"/><stop offset=".32" stop-color="#d28d61"/><stop offset=".69" stop-color="#9a5e47"/><stop offset="1" stop-color="#634739"/></linearGradient>
<linearGradient id="glaze" x1="0%" y1="36%" x2="100%" y2="60%">
<stop stop-color="#c38859"/><stop offset=".37" stop-color="#dbab73"/><stop offset=".73" stop-color="#a76e4d"/><stop offset="1" stop-color="#754e3a"/></linearGradient>
<linearGradient id="wet_earth" x1="0%" y1="0%" x2="0%" y2="100%">
<stop stop-color="#281f1c"/><stop offset=".47" stop-color="#49382a"/><stop offset="1" stop-color="#5c4530"/></linearGradient>
<radialGradient id="root_smudge"><stop stop-color="#251d17" stop-opacity=".8"/><stop offset=".43" stop-color="#2b1f18" stop-opacity=".46"/><stop offset="1" stop-color="#38271b" stop-opacity="0"/></radialGradient>
<linearGradient id="front_soil" x1="0%" y1="0%" x2="0%" y2="100%"><stop stop-color="#604b36"/><stop offset="1" stop-color="#493425"/></linearGradient>
<radialGradient id="pot_shadow">
<stop stop-color="#06110e" stop-opacity=".67"/><stop offset=".71" stop-color="#081813" stop-opacity=".36"/><stop offset="1" stop-color="#0a1815" stop-opacity="0"/></radialGradient>"""
POT_BACK="""<g id="planter-base">
<ellipse cx="493" cy="519" rx="109" ry="19" fill="url(#pot_shadow)"/>
<path d="M447 512 Q457 529 493 529 Q531 529 540 513 L524 509 Q493 519 461 509Z" fill="#664233" stroke="#3b3028" stroke-width="2.2"/>
<path d="M419 483 C421 497 434 508 449 514 C470 523 516 524 538 515 C552 510 565 498 567 483 Q558 477 549 476 L438 476Z" fill="url(#clay)" stroke="#3d3229" stroke-width="2.4"/>
<path d="M425 494 C451 511 508 516 547 505 Q543 511 537 514 C505 524 458 518 443 509Z" fill="#764b3a" fill-opacity=".64"/>
<path d="M428 493 C444 505 469 509 490 509 C463 511 439 506 431 500Z" fill="#ebaa70" fill-opacity=".39"/>
<path d="M426 489 C435 505 471 516 509 514 M452 514 C473 521 499 522 530 515" fill="none" stroke="#edb038" stroke-opacity=".16" stroke-width="1.1" stroke-linecap="round"/>
<path d="M421 481 C416 471 434 464 456 461 C477 457 510 456 531 460 C556 463 570 472 567 481 C563 489 536 500 493 501 C454 502 427 492 421 481Z" fill="url(#glaze)" stroke="#443428" stroke-width="2.1"/>
<path d="M428 480 C426 473 444 468 461 465 C484 461 511 461 531 465 C551 468 559 473 559 479 Q555 491 492 495 C453 495 429 489 428 480Z" fill="url(#wet_earth)" stroke="#754e38" stroke-width="1.65"/>
<path d="M434 480 Q441 471 460 470 Q479 467 493 468 M519 466 Q540 469 549 475" fill="none" stroke="#ac8255" stroke-opacity=".29" stroke-width="1.2" stroke-linecap="round"/>
<path d="M429 481 C437 487 455 487 463 484 Q474 483 482 486 C492 485 499 482 509 484 C524 488 544 483 557 478 Q555 494 492 496 Q445 495 429 481Z" fill="#665039" fill-opacity=".55"/>
<path d="M448 479l4-1m12-4 3 1m11-3 3-1m46 2 3 1m9 3 4 0m-91 6 3 1m80-2 3 1" stroke="#957352" opacity=".53" stroke-width="1.25" stroke-linecap="round"/>
</g>"""
POT_LIP="""<g id="foreground-rim">
<path d="M420 480 C431 490 450 496 476 498 C514 501 554 489 566 480 Q570 481 567 485 C559 499 522 506 492 506 C449 505 428 494 420 484 Q418 482 420 480Z" fill="url(#glaze)" stroke="#644535" stroke-width="1.45"/>
<path d="M424 483 C439 494 459 497 476 498 M510 499 C534 496 553 489 563 484" fill="none" stroke="#f4ca92" stroke-opacity=".72" stroke-width="1.2" stroke-linecap="round"/>
<path d="M430 488 C445 498 476 503 502 502" fill="none" stroke="#f3cc99" stroke-opacity=".33" stroke-width="1.4" stroke-linecap="round"/>
<path d="M447 505 Q455 509 464 510 M518 508l7-1 M479 520Q494 521 502 520" fill="none" stroke="#4f342b" stroke-opacity=".56" stroke-width="1.1" stroke-linecap="round"/>
</g>"""
def root_shadow(mass):
    x=6+min(1,mass/9)*20
    return f'<ellipse cx="495" cy="489" rx="{x:.2f}" ry="5.3" fill="url(#root_smudge)"/>'
def cover_roots(mass):
    # Raised, irregular front bank of soil occludes the planted stem; no straight cut.
    w=8+min(1,mass/9)*21
    def x(k): return f'{492+w*k:.2f}'
    return f'''<g id="fore-soil">
    <path d="M{x(-1.18)} 496 C{x(-.99)} 491 {x(-.90)} 490.4 {x(-.70)} 492
    Q{x(-.49)} 493.1 {x(-.26)} 490.8 Q{x(-.04)} 489.1 {x(.18)} 491.1
    Q{x(.34)} 492.0 {x(.56)} 489.8 C{x(.74)} 489 {x(.91)} 492.4 {x(1.18)} 495
    Q{x(.56)} 500.1 {x(-.21)} 499.8 Q{x(-.86)} 499.4 {x(-1.18)} 496Z" fill="url(#front_soil)"/>
    <path d="M{x(-1.03)} 493.9 Q{x(-.90)} 490.9 {x(-.73)} 492 M{x(-.38)} 492.0 Q{x(-.18)} 489.9 {x(.02)} 490.5
    M{x(.45)} 491 Q{x(.55)} 489.9 {x(.65)} 490.2" fill="none" stroke="#b39164" stroke-opacity=".61" stroke-width=".78" stroke-linecap="round"/>
    <path d="M{x(-.78)} 495l1.9-.7 1.3.8-1.7.6Z M{x(.61)} 494.3l1.7-1 1.6.9-1.4.65Z" fill="#9f7c57" opacity=".51"/>
    </g>'''

def planted(tree,mass):
    return POT_BACK+root_shadow(mass)+'<g clip-path="url(#below_soil)">'+tree+'</g>'+cover_roots(mass)+POT_LIP


def svg(content):return '<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="720" viewBox="0 0 1000 600">'+DEFS.replace('</defs>',POT_DEFS+'</defs>')+content+'</svg>'
# Designed sprays grow off the upper / outer sides, so the negative space reads as a tree.
# Their bases and the petioles are bound to their corresponding curve rather than free-floating coordinates.
FAN=[[(.28,-1,37),(.49,1,28),(.70,-1,32),(.86,1,21)],
     [(.22,1,37),(.40,-1,30),(.67,1,32),(.83,-1,22)],
     [(.24,-1,40),(.44,1,25),(.62,-1,35),(.83,1,24)]]
def spray(curve,j,sideidx,level,source):
    t,side,length=FAN[(sideidx-1)%3][j]
    p=cubic(curve,t);prev=cubic(curve,t-.01);nxt=cubic(curve,t+.01)
    a=math.atan2(nxt[1]-prev[1],nxt[0]-prev[0])
    rot=a+(side*(.76 if level==0 else 1.04))
    length*=.9+level*.13
    def at(dist,angle=rot): return (p[0]+math.cos(angle)*dist,p[1]+math.sin(angle)*dist)
    twig=(p,at(length*.35,a+side*.40),at(length*.79,rot-side*.16),at(length))
    k=source
    branches=ribbon(twig,3.8,1.65,'green')
    leaves=''
    for n,(t2,delta,scale) in enumerate([(.40,-.84,.43),(.60,.82,.48),(.79,-.57,.51),(1,0,.55)]):
        end=cubic(twig,t2)
        sc=scale*(.91+.09*(j%3)+.04*level)
        leaf_id=k if n>0 or level==0 else IDX[(sideidx,level-1)]
        lr=math.degrees(rot+delta)+90
        leaves+=leaf(end,lr,leaf_id,db[leaf_id]['shape'],sc,False)
    return branches,leaves
def shell(active,levels):
    mass=sum(levels)+int(active)
    m=min(1,mass/9)
    trunk=[(493,499),(474-3*m,462),(504-3*m,427),A[0]]
    s=''
    if active:
        s+=ribbon([(493,499),(480,488),(467,492),(454,490)],3+9*m,1.05,'bark')
        s+=ribbon([(493,498),(509,489),(523,487),(533,491)],3+8*m,1.10,'bark')
    small_wood='';small_leaves='';major=''
    fruits=leaf(A[0],ROT[0],0,0,SCALE[0],active)
    if active:
        for sidx,amount in enumerate(levels,1):
            for level,curve in enumerate(EDGES[sidx][:min(3,amount+1)]):
                key=IDX[(sidx,level)]
                onward=level<amount
                base=(11.5+8*m if level==0 else 7+5*m)
                if sidx==2:base+=3*m
                if level<amount-1:base+=4
                end=2.2 if not onward else (4.5+5*m)
                major+=ribbon(curve,base,end,'bark')
                if onward:
                    n=2 if mass<4 else (3 if mass<7 else 4)
                    for j in range(n):
                        bits= spray(curve,j,sidx,level,key)
                        small_wood+=bits[0]
                        small_leaves+=bits[1]
                fruits+=leaf(A[key],ROT[key],key,db[key]['shape'],SCALE[key],onward)
    s+=small_wood+major+ribbon(trunk,11+39*m,3.5+19*m,'bark' if active else 'green')
    # Narrow high-side paint stroke and two growth lines bridge the main fork and the base.
    if mass>2:
        s+='<path d="M484 486 C473 462 481 439 490 417 C497 400 503 378 501 367 M500 491 C492 468 494 445 500 434" fill="none" stroke="#d8b176" stroke-width="1.25" opacity=".43" stroke-linecap="round"/>'
    return planted(s+small_leaves+fruits,mass)
for i,row in enumerate(db):
    a=math.radians(ROT[i])
    r=27*SCALE[i]
    row.update(x=round(A[i][0]+r*math.sin(a),2),y=round(A[i][1]-r*math.cos(a),2),ax=A[i][0],ay=A[i][1])
    (OUT/f'edge_{i}.svg').write_text(svg(leaf(A[i],ROT[i],i,row['shape'],SCALE[i],False,True)),encoding='utf-8')
db[0]["sprout_center"]=early_center(0)
db[0]["shoot_center"]=early_center(1)
DB.write_text(json.dumps(db,ensure_ascii=False,indent=2),encoding='utf-8')
for k,stage in enumerate(['sprout','shoot']):
    (OUT/f'{stage}.svg').write_text(svg(young_portrait(k)),encoding='utf-8')
    (OUT/f'edge_{stage}.svg').write_text(svg(young_portrait(k,True)),encoding='utf-8')
for states in itertools.product(range(4),repeat=3):
    (OUT/('stage_%d%d%d.svg'%states)).write_text(svg(shell(True,states)),encoding='utf-8')
