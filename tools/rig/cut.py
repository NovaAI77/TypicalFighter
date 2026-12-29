import sys,cv2,numpy as np
from rembg import remove,new_session
S=None
for m in('isnet-general-use','u2net_human_seg','u2net'):
    try: S=new_session(m);print('model',m);break
    except Exception as e: print(m,str(e)[:160])
from PIL import Image
for a in sys.argv[1:]:
    k,f=a.split('=');im=Image.open(f).convert('RGB')
    o=remove(im,session=S,alpha_matting=True,alpha_matting_foreground_threshold=235,alpha_matting_background_threshold=12,alpha_matting_erode_size=8);o.save('/home/claude/real/%s.png'%k);print(k,o.size)
