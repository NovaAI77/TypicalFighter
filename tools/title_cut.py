# his title picture -> assets/title.png: grey background gone, sticker text redrawn, paper behind the stamp
import cv2,numpy as np,sys,glob
from PIL import Image,ImageDraw,ImageFont
from fontTools.ttLib import TTFont
im=cv2.imread(sys.argv[1]).astype(np.float32);H,W=im.shape[:2];print(W,H);K=W/1680
f=TTFont(glob.glob('/home/claude/fonts/fontsource-anton*/package/files/anton-latin-400-normal.woff2')[0]);f.flavor=None;f.save('/tmp/anton.ttf')
# sticker: flat yellow over the old words, new words in the same tilt
SW,SH=1120,640;pil=Image.new('RGB',(SW,SH),(244,205,28));d=ImageDraw.Draw(pil);d.rounded_rectangle((44,44,SW-44,SH-44),50,outline=(22,20,16),width=16)
for t,y,w in(("WARNING",92,900),("OFFENSIVE",330,930)):
    z=60
    while True:
        ft=ImageFont.truetype('/tmp/anton.ttf',z);b=d.textbbox((0,0),t,font=ft)
        if b[2]-b[0]>w or b[3]-b[1]>214: break
        z+=4
    d.text(((SW-b[2]-b[0])/2,y-b[1]),t,font=ft,fill=(22,20,16))
st=np.array(pil)[...,::-1].astype(np.float32);rng=np.random.default_rng(2);g=cv2.resize(rng.random((80,140)).astype(np.float32),(SW,SH),interpolation=cv2.INTER_CUBIC);st*=(.93+.1*g)[...,None]
q=np.float32([[1012,366],[1153,391],[1137,472],[995,444]])*K;M=cv2.getPerspectiveTransform(np.float32([[0,0],[SW,0],[SW,SH],[0,SH]]),q)
ma=Image.new('L',(SW,SH),0);ImageDraw.Draw(ma).rounded_rectangle((6,6,SW-6,SH-6),70,fill=255);sm=cv2.warpPerspective(np.array(ma),M,(W,H),flags=cv2.INTER_AREA).astype(np.float32)/255;sw=cv2.warpPerspective(st,M,(W,H),flags=cv2.INTER_AREA,borderMode=cv2.BORDER_REPLICATE)
red=((im[...,2]>150)&(im[...,1]<60)).astype(np.float32);red=cv2.GaussianBlur(red,(3,3),0) # the drip stays on top
sm=sm*(1-red);im=im*(1-sm[...,None])+sw*sm[...,None]
# background, measured round the edge and carried across
yy,xx=np.mgrid[0:H,0:W].astype(np.float32);A=np.c_[np.ones(H*W),xx.ravel()/W,yy.ravel()/H,(xx*yy).ravel()/W/H];e=np.zeros((H,W),bool);b=int(18*K);e[:b]=e[-b:]=True;e[:,:b]=e[:,-b:]=True
B=np.dstack([(A@np.linalg.lstsq(A[e.ravel()],im[...,c][e],rcond=None)[0]).reshape(H,W) for c in range(3)]).astype(np.float32)
D=np.abs(im-B).max(2);redd=(im[...,2]-im[...,1]>28);stamp=np.zeros((H,W),np.uint8);cv2.fillPoly(stamp,[(np.float32([[455,752],[1240,628],[1272,800],[482,935]])*K).astype(np.int32)],1)
paint=(im[...,1]<75)&(im[...,2]>140)&(stamp==0)&(yy<700*K)&(yy>95*K) # the X ties the two halves together
dark=(im.max(2)<95) # everything sits inside a black outline: close it where the paint crosses, then fill it
k=int(45*K)|1;core=(dark|paint).astype(np.uint8);core=cv2.morphologyEx(core,cv2.MORPH_OPEN,np.ones((int(5*K)|1,)*2,np.uint8));pad=cv2.copyMakeBorder(core,60,60,60,60,cv2.BORDER_CONSTANT);core=cv2.morphologyEx(pad,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(k,k)))[60:-60,60:-60]
cs,_=cv2.findContours(core,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE);S=np.zeros((H,W),np.uint8)
for c in cs:
    if cv2.contourArea(c)>20000*K*K: cv2.drawContours(S,[c],-1,1,-1)
near=(D<17)&(np.abs(im-im.mean(2,keepdims=True)).max(2)<9)&~redd # the close bridged a little grey at the rim: give that back
n,l,st_,_=cv2.connectedComponentsWithStats((near|(S==0)).astype(np.uint8),connectivity=4);outside=l==l[2,2];S[outside&(near|(S==0))]=0
S=cv2.morphologyEx(S,cv2.MORPH_OPEN,np.ones((5,5),np.uint8))
curl=((im.min(2)>B.max(2)+14)&~redd&(xx>1290*K)&(xx<1505*K)&(yy>270*K)&(yy<455*K)).astype(np.uint8);S|=cv2.morphologyEx(cv2.morphologyEx(curl,cv2.MORPH_OPEN,np.ones((3,3),np.uint8)),cv2.MORPH_CLOSE,np.ones((15,15),np.uint8))
S=cv2.GaussianBlur(cv2.erode(S,np.ones((3,3),np.uint8)).astype(np.float32),(3,3),0)
a=np.clip((B[...,1]-im[...,1]-5)/(B[...,1]-5-10),0,1);C=np.where(a[...,None]>.02,(im-(1-a[...,None])*B)/np.maximum(a[...,None],.02),0).clip(0,255) # paint and shadow, unmixed from the grey
al=np.maximum(S,a);C=np.where(S[...,None]>.98,im,C*(1-S[...,None])+im*S[...,None])
P=np.zeros((H,W),np.uint8);cv2.fillPoly(P,[(np.float32([[476,768],[1226,643],[1250,790],[496,914]])*K).astype(np.int32)],255,cv2.LINE_AA);P=cv2.GaussianBlur(P,(5,5),0).astype(np.float32)/255*.94;paper=np.array((206,222,232),np.float32)*(.94+.1*cv2.resize(rng.random((60,100)).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC))[...,None]
oa=al+P*(1-al);C=(C*al[...,None]+paper*(P*(1-al))[...,None])/np.maximum(oa,1e-3)[...,None]
o=np.dstack([C,oa*255]).clip(0,255).astype(np.uint8);ys,xs=np.where(oa>.05);p=int(14*K);o=o[max(0,ys.min()-p):ys.max()+p,max(0,xs.min()-p):xs.max()+p];cv2.imwrite('/home/claude/brawl/assets/title.png',o)
bg=np.full(o.shape[:2]+(3,),(26,20,18),np.float32);v=o[...,3:]/255.;cv2.imwrite('/tmp/tl/v.png',np.vstack([(o[...,:3]*v+bg*(1-v)),]).astype(np.uint8));print(o.shape)
