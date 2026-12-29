import glob,re,cv2,numpy as np
from playwright.sync_api import sync_playwright
R='/home/claude/fonts/';A='/home/claude/brawl/assets/'
ff={}
for f,k in {'metal':'metal-mania','spray':'rubik-spray-paint','ops':'black-ops-one','rye':'rye','inter':'inter','anton':'anton','barlow':'barlow-condensed','bangers':'bangers','church':'unifrakturcook','beast':'rubik-beastly'}.items():
    w='700' if f in('inter','church') else '600' if f=='barlow' else '400';g=[x for x in glob.glob(R+'fontsource-%s*/package/files/%s-latin-%s-normal.woff2'%(k,k,w))][0];ff[f]=g
css="".join("@font-face{font-family:%s;src:url('file://%s')}"%(k,v) for k,v in ff.items())
MOTH='''<svg viewBox="0 0 220 190" style="height:%s;overflow:visible"><g stroke="#071c3d" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">
<path fill="#fff" d="M104 84 L70 40 L46 26 L52 42 L30 30 L36 48 L12 44 L22 62 L6 70 L24 80 L16 96 L40 96 L58 108 Z"/><path fill="#fff" d="M116 84 L150 40 L174 26 L168 42 L190 30 L184 48 L208 44 L198 62 L214 70 L196 80 L204 96 L180 96 L162 108 Z"/>
<path fill="#cfe4ff" d="M100 104 L62 112 L40 126 L54 132 L42 146 L60 146 L60 162 L78 150 L98 136 Z"/><path fill="#cfe4ff" d="M120 104 L158 112 L180 126 L166 132 L178 146 L160 146 L160 162 L142 150 L122 136 Z"/>
<circle cx="50" cy="66" r="9" fill="#5aa7ff" stroke-width="5"/><circle cx="170" cy="66" r="9" fill="#5aa7ff" stroke-width="5"/>
<ellipse cx="110" cy="132" rx="29" ry="44" fill="#fff"/><path fill="none" d="M84 122 Q110 134 136 122 M83 140 Q110 154 137 140 M90 158 Q110 168 130 158" stroke-width="5"/>
<path fill="none" d="M98 52 Q88 22 66 14 M122 52 Q132 22 154 14"/><path d="M92 38 l-12 2 M86 28 l-12 4 M128 38 l12 2 M134 28 l12 4" stroke-width="5"/>
<circle cx="110" cy="74" r="32" fill="#fff"/><circle cx="96" cy="70" r="13" fill="#e9f4ff"/><circle cx="125" cy="70" r="13" fill="#e9f4ff"/><path fill="none" d="M108 70 h4"/><path fill="none" d="M84 58 L106 62 M137 58 L115 62"/><circle cx="98" cy="72" r="4" fill="#071c3d" stroke="none"/><circle cx="122" cy="72" r="4" fill="#071c3d" stroke="none"/><path fill="none" d="M98 96 Q110 88 122 96"/><circle cx="110" cy="85" r="4.5" fill="none" stroke="#e0a21a" stroke-width="3.5"/></g></svg>'''
flag="repeating-linear-gradient(180deg,#e2342b 0 9%,#fff 9% 18%)"
def logo(k,s):
    base="display:inline-block;white-space:nowrap;line-height:1;font-size:%dpx;padding:.12em .16em;"%s;ink="-webkit-text-stroke:.17em #08070a;paint-order:stroke fill;"
    def two(txt,font,fill,extra=""): # ink behind, painted face in front
        b="font-family:%s;%s"%(font,extra);return "<div style=\"%sposition:relative;%s\"><span style=\"%scolor:#08070a;filter:drop-shadow(0 .05em 0 #08070a)\">%s</span><span style=\"position:absolute;left:.16em;top:.12em;background:%s;-webkit-background-clip:text;background-clip:text;color:transparent\">%s</span></div>"%(base,b,ink,txt,fill,txt)
    return {'redditmod':lambda:two("REDDIT MOD","metal","linear-gradient(180deg,#ffd9a8 12%,#ff6a1a 46%,#b32200 54%,#ff7d2e 92%)"),
    'blackbloc':lambda:two("PAT","spray","linear-gradient(180deg,#fff,#c3c6cc)","transform:rotate(-1.2deg);"),
    'mom':lambda:two("MOM","bangers","linear-gradient(180deg,#fff 8%,#ff9ad0 40%,#e5207f 56%,#ff7dbd 94%)","transform:rotate(1.6deg);letter-spacing:.03em;"),
    'maga':lambda:two("BIG BEAUTIFUL BILL","ops","linear-gradient(90deg,#5b83ff 0 19.5%,#ff3b30 19.5% 77%,#fff 77%)"),
    'christian':lambda:two("Christian Man","church","linear-gradient(180deg,#fff 20%,#ffeeb0 50%,#d99f2b 62%,#ffe9a0 92%)"),
    'furry':lambda:two("FURRY MAN","beast","linear-gradient(180deg,#f1dcff 10%,#c07bff 45%,#6a3bd6 58%,#3fd8c8 92%)"),
    'magawoman':lambda:two("LIBERTY BELLE","rye","linear-gradient(180deg,#fff3c9 10%,#ffc53d 48%,#c77a10 56%,#ffd76b 92%)"),
    'bluesky':lambda:"<div style=\"%sdisplay:inline-flex;align-items:center;gap:.16em;background:linear-gradient(180deg,#0a6cff,#69a8ff);border:.07em solid #071c3d;border-radius:.2em;padding:.08em .3em .08em .2em\">%s<span style='font-family:inter;color:#fff;letter-spacing:-.035em'>Blue Skye</span></div>"%(base,MOTH%'1.02em')}[k]()
P=[
 dict(k='redditmod',ry=122,rw=990,bg="radial-gradient(circle at 50% 38%,#ff9142 0,#d8420f 38%,#3a0d08 82%)",c='#ff6a1a',tag="HE DOES IT FOR FREE",bio="Runs 340 communities from his mom's basement. Has never lost an argument, because he deletes them.",st=[('POWER',8),('SPEED',5),('TOUGHNESS',7),('REACH',7),('TOUCHES GRASS',0)],weak="Sunlight",quote="Your appeal has been denied.",hx=0,hs=1.0,
  sp=[("S","Ban Hammer","Launches them"),("→ S","Thread Locked","Freezes them"),("← S","[ removed ]","Vanish, hit from behind"),("↓ S","Downvote","Arrow from the sky"),("RUN S","Mod Abuse","Spinning slaps")],
  mv=[("P P P","Jab, Cross, Rule One"),("K K","Kick, Roundhouse"),("→ P","Actually..."),("← P","Slap Fight"),("↓ P","Stickied"),("→ K","Final Warning"),("← K","Gatekeeper"),("↓ K","Sweep"),("RUN P","Power Trip"),("RUN K","Slide Into DMs"),("JUMP ↓ K","Pinned Post"),("JUMP S","Megathread")],call="BAN HIM!",fin="PERMABAN"),
 dict(k='blackbloc',ry=175,rw=960,bg="radial-gradient(circle at 50% 38%,#a9adb5 0,#5b5f68 40%,#14151a 84%)",c='#d7dae0',tag="PLEASE DON'T HIT HIM",bio="Showed up to smash the system. The system was closed, so he sprained an ankle on the stairs.",st=[('POWER',0),('SPEED',3),('TOUGHNESS',0),('REACH',1),('LUCK (1 IN 100)',10)],weak="Everything",quote="MOOOM!",hx=0,hs=1.0,
  sp=[("S","Water Bottle","Lands at his own feet"),("→ S","Smoke Bomb","Gasses himself"),("← S","Backup! Now!","Left on read"),("↓ S","Sit-In","Please don't"),("GRAB","My Back!","He can't lift you")],
  mv=[("P","Mighty Punch: tap"),("K","Heavy Boot: falls over"),("HIT x2","Runs away: MOOOM!"),("HIT x2","Again: SHE COMES"),("S","MOM: Wooden Spoon"),("→ S","MOM: The Slipper"),("← S","MOM: Dinner, heals 10"),("↓ S","MOM: You Are Grounded"),("RUN S","MOM: Come Here, You"),("← K","MOM: Big Hug"),("↓ P","MOM: Sit Up Straight"),("RUN K","MOM: Laundry Day")],call="GROUND HIM!",fin="GO TO YOUR ROOM"),
 dict(k='maga',ry=165,rw=980,bg="radial-gradient(circle at 50% 36%,#fff 0,#e8443a 34%,#7d0f16 62%,#111d4a 92%)",c='#ff4038',tag="SKIPPED LEG DAY SINCE 1994",bio="Can bench press a truck. Drives the truck to the gym next door. Gets all his news from his own yelling.",st=[('POWER',10),('SPEED',5),('TOUGHNESS',9),('REACH',8),('LEG DAY',1)],weak="Stairs",quote="FAKE NEWS!",hx=0,hs=1.12,
  sp=[("S","Fake News!","Yells words that hit you"),("→ S","America First","Running clothesline"),("← S","Build the Wall","Brick wall shoots up"),("↓ S","Stand Your Ground","Floor-cracking stomp"),("RUN S","America First","Same, but faster")],
  mv=[("P P P","Jab, Cross, First Amendment"),("K K","Kick, Roundhouse"),("→ P","Freedom Elbow"),("← P","Right to Bare Arms"),("↓ P","Tax Cut"),("→ K","Bootstraps"),("← K","Trade Surplus"),("↓ K","Sweep"),("RUN P","Trickle Down"),("RUN K","Red State"),("JUMP ↓ K","Don't Tread on Me"),("JUMP S","Landslide")],call="OWN HIM!",fin="SMALLER GOVERNMENT"),
 dict(k='christian',ry=165,rw=960,bg="radial-gradient(circle at 50% 34%,#fffbe6 0,#ffe08a 26%,#6fa3d8 60%,#1c3560 96%)",c='#ffd75e',tag="LOVES THY NEIGHBOR. ARMED.",bio="Brings potato salad to every fight. Will pray for you before, during and after he shoots you.",st=[('POWER',7),('SPEED',5),('TOUGHNESS',7),('REACH',10),('FORGIVENESS',2)],weak="Sundays before noon",quote="Peace be with you.",hx=0,hs=1.04,
  sp=[("S","Concealed Carry","Just shoots you. Duck!"),("→ S","Warning Shots","Three of them, all hit"),("← S","Turn the Other Cheek","Hit him, get shot"),("↓ S","Smite","Lightning. Move!"),("RUN S","Concealed Carry","Same, no warning")],
  mv=[("P P P","Jab, Cross, Amen"),("K K","Kick, Roundhouse"),("→ P","Bible Thump"),("← P","Holier Than Thou"),("↓ P","Rise Up"),("→ K","Cast Out"),("← K","Potluck"),("↓ K","Sweep"),("RUN P","Door to Door"),("RUN K","Backslider"),("JUMP ↓ K","Kneel"),("JUMP S","Baptism")],call="SAVE HIM!",fin="CALLED HOME"),
 dict(k='furry',bg="radial-gradient(circle at 50% 36%,#e7c8ff 0,#9a55e8 32%,#3a2a86 66%,#0f3a44 96%)",c='#c58bff',tag="IT'S NOT A COSTUME, DAD",bio="Suit cost $40. Told everyone it cost $4,000. Has not washed it since the convention.",st=[('POWER',7),('SPEED',6),('TOUGHNESS',8),('REACH',6),('SMELL',10)],weak="Losing his head",quote="AWOOOOO!",hx=0,hs=1.04,
  sp=[("S","Awooooo!","Howls in your face"),("→ S","Pounce","Flying dog tackle"),("← S","Shedding Season","Fur cloud, both sides"),("↓ S","Marking Territory","Puddle. They slip"),("RUN S","Pounce","Same, but faster")],
  mv=[("P P P","Jab, Cross, Fursona"),("K K","Kick, Roundhouse"),("→ P","Bad Dog"),("← P","Paw Shake"),("↓ P","Good Boy"),("→ K","Fetch"),("← K","Belly Rub"),("↓ K","Sweep"),("RUN P","Con Crunch"),("RUN K","Zoomies"),("JUMP ↓ K","Sit"),("JUMP S","Play Dead")],call="CONVERT HIM!",fin="ONE OF US"),
 dict(k='magawoman',bg="radial-gradient(circle at 50% 38%,#ffe9a8 0,#f2ab2c 36%,#8f2a18 74%,#3a0f12 96%)",c='#ffc53d',tag="SHE DID HER OWN RESEARCH",bio="Sweet as pie until you comment on her post. Runs the bake sale, the group chat and your business.",st=[('POWER',6),('SPEED',10),('TOUGHNESS',5),('REACH',6),('SHARES PER HOUR',9)],weak="Fact checks",quote="Well, bless your heart.",hx=0,hs=1.06,
  sp=[("S","Bless Your Heart","Spinning slap"),("→ S","Boot Scoot","Three kicks in a row"),("← S","Thoughts & Prayers","Heals her 10"),("↓ S","Rocket's Red Glare","Flip kick, launches"),("RUN S","Boot Scoot","Same, but faster")],
  mv=[("P P P","Jab, Cross, Well I Never"),("K K","Kick, Roundhouse"),("→ P","Talk to the Hand"),("← P","Sweet Tea"),("↓ P","Praise Hands"),("→ K","These Boots"),("← K","Mule Kick"),("↓ K","Sweep"),("RUN P","Church Pew"),("RUN K","Line Dance"),("JUMP ↓ K","Heel Drop"),("JUMP S","Trust Fall")],call="UNFRIEND HIM!",fin="UNFRIENDED"),
 dict(k='bluesky',bg="linear-gradient(180deg,#0a6cff,#5c9fff 60%,#a9cdff)",c='#2f9bff',tag="LEFT TWITTER. TELLS EVERYONE.",bio="Has blocked 41,000 people, including her dentist. Is not mad, just writing a 26-part thread about it.",st=[('POWER',7),('SPEED',3),('TOUGHNESS',10),('REACH',5),('BLOCK LIST',10)],weak="Mild disagreement",quote="That's a you problem.",hx=0,hs=1.06,
  sp=[("S","Whistleblower","Right in your ears"),("→ S","Problematic!","Megaphone, words hit you"),("← S","Safe Space","Bubble, nothing gets in"),("↓ S","Peaceful Protest","Hits you with her sign"),("RUN S","Blocked","No specials for 4 seconds")],
  mv=[("P P P","Jab, Cross, Do Better"),("K K","Kick, Roundhouse"),("→ P","Per My Last Post"),("← P","Hot Take"),("↓ P","Call Out"),("→ K","Platform Boot"),("← K","Big Feelings"),("↓ K","Sweep"),("RUN P","Dogpile"),("RUN K","Taking Up Space"),("JUMP ↓ K","Punching Down"),("JUMP S","Mass Report")],call="CANCEL HIM!",fin="CANCELED")]
css+='''*{box-sizing:border-box;margin:0}body{background:transparent;font-family:barlow}.card{position:relative;width:1000px;height:1400px;border-radius:44px;overflow:hidden;background:#0b0a0d;padding:26px}
.in{position:relative;width:100%;height:100%;border-radius:26px;overflow:hidden;border:7px solid #08070a}.dots{position:absolute;inset:0;background:radial-gradient(circle,#0009 34%,transparent 37%) 0 0/15px 15px;-webkit-mask:linear-gradient(200deg,transparent 30%,#000)}.rays{position:absolute;inset:-30%;background:repeating-conic-gradient(from 0deg at 50% 45%,#fff2 0 6deg,transparent 6deg 14deg)}
.k{display:inline-block;min-width:46px;height:46px;line-height:42px;padding:0 9px;text-align:center;font-family:anton;font-size:25px;background:#fbf3e2;color:#111;border:3px solid #08070a;border-radius:9px;box-shadow:0 4px 0 #08070a;margin-right:7px}.k.p{background:#ffd23e}.k.kk{background:#58c1ff}.k.s{background:#ff5a3c;color:#fff}.k.g{background:#8be07a}'''
AR=lambda a:'<svg viewBox="0 0 24 24" style="width:30px;height:30px;vertical-align:middle;margin-top:-5px;transform:rotate(%ddeg)"><path d="M2 9h10V3l10 9-10 9v-6H2z" fill="#111"/></svg>'%a
def keys(s):
    o=''
    s=s.replace('JUMP','AIR')
    for t in s.split():
        if t=='/': o+='<span style="margin-right:7px">/</span>';continue
        o+='<span class="k %s">%s</span>'%({'P':'p','K':'kk','S':'s','GRAB':'g'}.get(t,''),{'→':AR(0),'←':AR(180),'↓':AR(90)}.get(t,t))
    return o
import os
def hero(p):
    r='/home/claude/real/%s.png'%p['k']
    if os.path.exists(r): return '<div style="position:absolute;inset:0;background:radial-gradient(circle at 50%% 34%%,transparent 20%%,#000a 78%%)"></div><div style="position:absolute;inset:0;filter:drop-shadow(0 0 34px #000b)"><img src="file://%s" style="position:absolute;left:50%%;top:%dpx;width:%dpx;transform:translateX(-50%%);-webkit-mask:linear-gradient(#000 74%%,transparent 97%%);filter:contrast(1.05) saturate(1.08)"></div>'%(r,p.get('ry',140),p.get('rw',930))
    return '<img src="hero_%s_c.png" style="position:absolute;left:50%%;top:150px;height:%dpx;transform:translateX(-50%%);filter:drop-shadow(0 18px 0 #0007)">'%(p['k'],round(800*p['hs']))
def front(p):
    st=''.join('<div style="display:flex;align-items:center;margin-top:9px"><div style="width:270px;font:400 29px anton;color:#fff;letter-spacing:.02em">%s</div><div style="display:flex;gap:5px">%s</div></div>'%(n,''.join('<i style="width:42px;height:25px;transform:skewX(-14deg);border:3px solid #08070a;background:%s"></i>'%(p['c'] if i<v else '#2c2a31') for i in range(10))) for n,v in p['st'])
    return '''<div class=card id="f_%s"><div class=in style="background:%s"><div class=rays></div><div class=dots></div>
%s
<div style="position:absolute;left:0;right:0;top:22px;text-align:center"><div class=lg data-w="880">%s</div></div>
<div style="position:absolute;left:0;right:0;bottom:0;height:520px;background:linear-gradient(180deg,transparent,#0b0a0dee 26%%,#0b0a0d)"></div>
<div style="position:absolute;left:44px;right:44px;bottom:30px"><div style="display:inline-block;font:400 37px anton;background:%s;color:#08070a;padding:5px 18px 7px;transform:skewX(-8deg);border:4px solid #08070a">%s</div>
<div style="font:600 32px/1.16 barlow;color:#f3ecdd;margin:14px 0 8px">%s</div>%s<div style="display:flex;justify-content:space-between;align-items:baseline;margin-top:15px;font:600 28px barlow;color:#f3ecdd"><span style="font-family:bangers;font-size:36px;color:%s;letter-spacing:.02em">"%s"</span><span>Weakness: <b style="color:#fff">%s</b></span></div></div></div></div>'''%(p['k'],p['bg'],hero(p),logo(p['k'],120),p['c'],p['tag'],p['bio'],st,p['c'],p['quote'],p['weak'])
MOMBG="radial-gradient(circle at 74% 34%,#ffd0e6 0,#f0509c 34%,#8d1458 66%,#2b0a24 96%)"
def split(p): # two of them on one card: him in the grey half, her in the pink half
    A_="polygon(0 0,59% 0,53% 21%,58% 23%,45% 47%,51% 49%,40% 100%,0 100%)";B_="polygon(59% 0,100% 0,100% 100%,40% 100%,51% 49%,45% 47%,58% 23%,53% 21%)"
    line="59,0 53,21 58,23 45,47 51,49 40,100"
    img=lambda k,x,y,w:'<div style="position:absolute;inset:0;filter:drop-shadow(0 0 30px #000b)"><img src="file:///home/claude/real/%s.png" style="position:absolute;left:%dpx;top:%dpx;width:%dpx;-webkit-mask:linear-gradient(#000 76%%,transparent 97%%);filter:contrast(1.05) saturate(1.08)"></div>'%(k,x,y,w)
    pip=lambda v,c,rev:'<div style="display:flex;gap:4px;%s">%s</div>'%('flex-direction:row-reverse' if rev else '',''.join('<i style="width:27px;height:25px;transform:skewX(%ddeg);border:3px solid #08070a;background:%s"></i>'%(14 if rev else -14,c if i<v else '#2c2a31') for i in range(10)))
    st=''.join('<div style="display:flex;align-items:center;justify-content:space-between;margin-top:10px">%s<div style="font:400 28px anton;color:#fff;text-align:center;flex:1">%s</div>%s</div>'%(pip(a,'#d7dae0',1),n,pip(b,'#ff5fa8',0)) for n,a,b in [('POWER',0,9),('SPEED',3,4),('TOUGHNESS',0,10),('REACH',1,7),('PATIENCE',6,0)])
    tag=lambda t,c:'<div style="display:inline-block;font:400 33px anton;background:%s;color:#08070a;padding:5px 16px 7px;transform:skewX(-8deg);border:4px solid #08070a">%s</div>'%(c,t)
    return '''<div class=card id="f_%s"><div class=in style="background:#0b0a0d">
<div style="position:absolute;inset:0;clip-path:%s;background:%s"><div class=rays></div><div class=dots></div>%s</div>
<div style="position:absolute;inset:0;clip-path:%s;background:%s"><div class=rays></div><div class=dots></div>%s</div>
<svg viewBox="0 0 100 100" preserveAspectRatio="none" style="position:absolute;inset:0;width:100%%;height:100%%"><polyline points="%s" fill="none" stroke="#08070a" stroke-width="24" vector-effect="non-scaling-stroke" stroke-linejoin="miter"/><polyline points="%s" fill="none" stroke="#fff27a" stroke-width="9" vector-effect="non-scaling-stroke" stroke-linejoin="miter"/></svg>
<div style="position:absolute;left:56px;top:22px;width:400px;text-align:center"><div class=lg data-w="330" data-h="140">%s</div></div>
<div style="position:absolute;right:30px;top:22px;width:350px;text-align:center"><div class=lg data-w="310" data-h="140">%s</div></div>
<div style="position:absolute;left:0;right:0;bottom:0;height:560px;background:linear-gradient(180deg,transparent,#0b0a0dee 24%%,#0b0a0d 40%%)"></div>
<div style="position:absolute;left:40px;right:40px;bottom:28px"><div style="display:flex;justify-content:space-between">%s%s</div>
<div style="font:600 31px/1.16 barlow;color:#f3ecdd;margin:14px 0 6px">Showed up to smash the system. Sprained an ankle on the stairs. Mom heard him from the kitchen, and she has the spoon.</div>%s
<div style="display:flex;justify-content:space-between;align-items:baseline;margin-top:16px;font-family:bangers;font-size:35px;letter-spacing:.02em"><span style="color:#d7dae0">"MOOOM!"</span><span style="color:#ff7dbd">"WHO TOUCHED MY BABY?!"</span></div></div></div></div>'''%(p['k'],A_,p['bg'].replace('50% 38%','26% 38%'),img('blackbloc',-150,205,790),B_,MOMBG,img('mom',385,165,640),line,line,logo('blackbloc',120),logo('mom',120),tag("PLEASE DON'T HIT HIM",'#d7dae0'),tag("SHE WILL HIT YOU",'#ff5fa8'),st)
def back(p):
    sp=''.join('<div style="display:flex;align-items:center;height:67px;border-bottom:2px solid #ffffff1c"><div style="width:172px;white-space:nowrap">%s</div><div style="font:400 34px anton;color:%s;width:352px;white-space:nowrap">%s</div><div style="font:600 27px barlow;color:#e9e2d4">%s</div></div>'%(keys(k),p['c'],n,d) for k,n,d in p['sp'])
    mv=''.join('<div style="display:flex;align-items:center;height:59px;width:434px"><div style="width:%dpx;flex:none;white-space:nowrap">%s</div><div style="font:600 26px/1 barlow;color:#fff">%s</div></div>'%(172 if k.count(' ')<2 else 184,keys(k),n) for k,n in p['mv'])
    how="Win a round, then land the last hit of the match.<br>When it says <b style='color:%s'>%s</b> press %s"%(p['c'],p['call'],keys('S')) if p['k']!='blackbloc' else "Only Mom has one. When it says <b style='font-family:anton;font-weight:400'>GROUND HIM!</b> press %s<br>Pat: 1 punch in 100 knocks anybody out cold."%keys('S')
    return '''<div class=card id="b_%s"><div class=in style="background:#17151b"><div style="position:absolute;inset:0;opacity:.34;background:%s"></div><div class=dots style="-webkit-mask:none;opacity:.5"></div>
<div style="position:absolute;inset:22px 36px"><div style="text-align:center;height:104px"><div class=lg data-w="640" data-h="98">%s</div></div>
<div style="background:#0b0a0dd9;border:4px solid #08070a;border-radius:16px;padding:12px 24px 6px;margin-top:8px"><div style="font:400 36px anton;color:#fff">SPECIAL MOVES</div>%s</div>
<div style="background:#0b0a0dd9;border:4px solid #08070a;border-radius:16px;padding:12px 0 8px 24px;margin-top:14px"><div style="font:400 32px anton;color:#fff">%s</div><div style="display:flex;flex-direction:column;flex-wrap:wrap;height:%dpx">%s</div></div>
<div style="display:flex;gap:14px;margin-top:14px"><div style="flex:1;background:%s;border:4px solid #08070a;border-radius:16px;padding:12px 22px"><div style="font:400 34px/1.1 anton;color:#08070a">FINISHER: %s</div><div style="font:600 25px/1.28 barlow;color:#08070a;margin-top:6px;%s">%s</div></div></div>
<div style="background:#0b0a0dd9;border:4px solid #08070a;border-radius:16px;margin-top:14px;padding:12px 22px;display:flex;justify-content:space-between;align-items:center;font:600 24px barlow;color:#fff"><span>%s F or X</span><span>%s G or B</span><span>%s R or Y</span><span>%s E or LB</span><span>BLOCK: H or RB</span></div>
<div style="text-align:center;font:600 23px barlow;color:#d9d2c4;margin-top:10px">Arrows: right is toward them. Tap toward twice to run, down twice to sidestep.<br>Block at the very last moment to catch the hit and throw them.</div></div></div></div>'''%(p['k'],p['bg'],logo(p['k'],90),sp,'ATTACKS' if p['k']!='blackbloc' else 'HIM, THEN HER',59*((len(p['mv'])+1)//2),mv,p['c'],p['fin'],'' if p['k']=='blackbloc' else 'text-shadow:none',how.replace("color:%s"%p['c'],"color:#08070a;font-family:anton;font-weight:400"),keys('P'),keys('K'),keys('S'),'<span class="k g">G</span>')
for p in P:
    im=cv2.imread(R+'hero_%s.png'%p['k'],-1);ys,xs=np.where(im[...,3]>40);cv2.imwrite(R+'hero_%s_c.png'%p['k'],im[ys.min():ys.max()+1,xs.min():xs.max()+1])
h="<!doctype html><meta charset=utf8><style>%s</style>"%css+"".join("<div style='display:flex;gap:30px;margin-bottom:30px'>%s%s</div>"%(split(p) if p['k']=='blackbloc' else front(p),back(p)) for p in P)+"".join("<div><div class=nm id='n_%s' style='display:inline-block'>%s</div></div>"%(p['k'],logo(p['k'],150)) for p in P+[dict(k='mom')])
h+="<script>document.fonts.ready.then(()=>{document.querySelectorAll('.lg').forEach(e=>{const i=e.firstElementChild,w=+e.dataset.w,mh=+(e.dataset.h||150);const s=Math.min(w/i.offsetWidth,mh/i.offsetHeight);i.style.zoom=s});window.ok=1})</script>"
open(R+'cards.html','w').write(h)
with sync_playwright() as pw:
    b=pw.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--allow-file-access-from-files']);g=b.new_page(viewport={'width':2100,'height':1500});g.goto('file://'+R+'cards.html');g.wait_for_function('window.ok');g.wait_for_timeout(600)
    for p in P:
        for s in('f','b'): g.locator('#%s_%s'%(s,p['k'])).screenshot(path=A+'card_%s_%s.png'%(p['k'],'front' if s=='f' else 'back'),omit_background=True)
        g.locator('#n_'+p['k']).screenshot(path=A+'name_%s.png'%p['k'],omit_background=True)
    g.locator('#n_mom').screenshot(path=A+'name_mom.png',omit_background=True)
    b.close()
F=[np.hstack([cv2.resize(cv2.imread(A+'card_%s_%s.png'%(p['k'],s)),(500,700),interpolation=cv2.INTER_AREA) for p in P]) for s in('front','back')];cv2.imwrite('/tmp/cards.png',np.vstack(F))
n=[cv2.imread(A+'name_%s.png'%p['k'],-1) for p in P];print([x.shape for x in n])
