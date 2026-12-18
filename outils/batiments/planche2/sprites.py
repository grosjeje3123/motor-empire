import numpy as np, json, cv2
K = 0.63
lab = np.load('lab.npy'); comps = json.load(open('comps.json'))
mes = json.load(open('mesures.json'))
mes[3].update(sa=0.30, sb=0.52, coin=[182.8, 411.9], gauche=182.8, droite=126.2)   # café : base cachée par la terrasse
json.dump(mes, open('mesures.json','w'), indent=1)
im = cv2.imread('planche.png')
bg = im[5,5].astype(np.int16)
noms = ['eglise','mairie','halle','cafe_angle','immeuble_angle','concession','banque','poste','monument']
out = {}
for k,(i,x,y,w,h,a) in enumerate(comps):
    r = mes[k]; sa, sb = r['sa'], r['sb']
    m = (lab[y:y+h, x:x+w]==i).astype(np.uint8)*255
    # trous de fond enfermés (grilles, colonnades)
    d = np.abs(im[y:y+h, x:x+w].astype(np.int16) - bg).max(axis=2)
    n2, l2, st2, _ = cv2.connectedComponentsWithStats((d <= 5).astype(np.uint8), connectivity=4)
    for j in range(1, n2):
        if st2[j][4] > 40: m[l2 == j] = 0
    m = cv2.erode(m, np.ones((2,2),np.uint8))
    al = cv2.GaussianBlur(m, (3,3), 0.7)
    rgba = np.dstack([im[y:y+h, x:x+w], al])
    b = 2*K/(sa+sb); sh = b*(sb-sa)/2
    pad = 2
    M = np.float32([[1,0,pad],[sh,b,pad]])
    W2 = w + 2*pad; H2 = int(np.ceil(sh*w + b*h)) + 2*pad
    pre = rgba.astype(np.float32); pre[...,:3] *= pre[...,3:4]/255
    t = cv2.warpAffine(pre, M, (W2, H2), flags=cv2.INTER_LINEAR, borderValue=(0,0,0,0))
    alpha = t[...,3:4]; col = np.where(alpha>0, t[...,:3]*255/np.maximum(alpha,1e-3), 0)
    res = np.dstack([np.clip(col,0,255), alpha]).astype(np.uint8)
    xc, yc = r['coin']
    ax, ay = xc + pad, sh*xc + b*yc + pad
    cv2.imwrite(f'/home/claude/godot/motor_empire/assets/batiments/{noms[k]}.png', res)
    out[noms[k]] = [round(ax,1), round(ay,1), r['gauche'], r['droite']]
    print(noms[k], out[noms[k]], round(b,3), round(sh,3))
json.dump(out, open('batiments.json','w'), indent=1)
