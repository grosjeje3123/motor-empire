import numpy as np, json, cv2
K = 0.63; L = 685.0; SIGMA = 0.5
lab = np.load('lab.npy'); comps = json.load(open('comps.json'))
comps.sort(key=lambda c: (round(c[2]/380), c[1]))
mes = json.load(open('mesures.json'))
im = cv2.imread('planche2.png')
noms = {0:'a1',1:'a2',2:'a3',3:'b1',4:'b2',5:'b3',6:'a4',7:'a5',8:'a6',9:'b4',10:'b5',11:'b6'}
SA = 0.352
out = {}
for k,(i,x,y,w,h,a) in enumerate(comps):
    r = mes[k]
    sa = SA; sb = r['sb']
    m = (lab[y:y+h, x:x+w]==i).astype(np.uint8)*255
    m = cv2.erode(m, np.ones((2,2),np.uint8))
    al = cv2.GaussianBlur(m, (3,3), 0.7)
    rgba = np.dstack([im[y:y+h, x:x+w], al])
    b = 2*K/(sa+sb); sh = b*(sb-sa)/2
    pad = 2
    M = np.float32([[1,0,pad],[sh,b,pad]])
    W2 = w + 2*pad; H2 = int(np.ceil(sh*w + b*h)) + 2*pad
    # prémultiplier pour éviter les franges
    pre = rgba.astype(np.float32); pre[...,:3] *= pre[...,3:4]/255
    t = cv2.warpAffine(pre, M, (W2, H2), flags=cv2.INTER_LINEAR, borderValue=(0,0,0,0))
    alpha = t[...,3:4]; col = np.where(alpha>0, t[...,:3]*255/np.maximum(alpha,1e-3), 0)
    res = np.dstack([np.clip(col,0,255), alpha]).astype(np.uint8)
    xc, yc = r['coin']
    ax, ay = xc + pad, sh*xc + b*yc + pad
    n = noms[k]
    cv2.imwrite(f'/home/claude/godot/motor_empire/assets/batiments/centre_{n}.png', res)
    out[n] = dict(ancre=[round(ax,1), round(ay,1)], facade=round(2*r['gauche']*SIGMA/L,4), profondeur=round(2*r['droite']*SIGMA/L,4),
                  hauteur=round(ay*SIGMA/L,3))
    print(n, out[n], 'pentes', round(sa,3), round(sb,3))
json.dump(out, open('batiments.json','w'), indent=1)
