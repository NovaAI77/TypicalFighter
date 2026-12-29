import cv2,os
C={'christian':(405,0,500),'furry':(225,0,690),'blackbloc':(385,0,590),'maga':(400,0,570),'redditmod':(290,0,680),'magawoman':(450,0,530),'bluesky':(350,0,590)}
for k,(x,y,s) in C.items():
    p='/home/claude/real/%s.png'%k
    if os.path.exists(p): cv2.imwrite('/home/claude/brawl/assets/face_%s.png'%k,cv2.resize(cv2.imread(p,-1)[y:y+s,x:x+s],(512,512),interpolation=cv2.INTER_AREA))
