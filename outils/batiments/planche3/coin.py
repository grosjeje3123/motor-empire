import numpy as np, json, cv2
lab = np.load('lab.npy'); comps = json.load(open('comps.json')); mes = json.load(open('mesures.json'))
im = cv2.imread('planche.png')
SA = 0.77
for k in [0, 3, 5, 6, 7]:
    i,x,y,w,h,a = comps[k]
    m = lab[y:y+h, x:x+w]==i
    cols = np.where(m.any(0))[0]
    bot = np.array([np.where(m[:,c])[0].max() for c in cols], float)
    W = cols[-1]-cols[0]
    R = (cols < cols[-1]-0.03*W) & (cols > cols[-1]-0.22*W)
    pr = np.polyfit(cols[R].astype(float), bot[R], 1)
    # depuis la droite, suivre la droite tant que le contour colle
    xc = cols[-1]
    for c, b in zip(cols[::-1], bot[::-1]):
        if c > cols[-1]-0.05*W: continue
        if abs(b - np.polyval(pr, c)) > 3: break
        xc = c
    yc = np.polyval(pr, xc)
    mes[k].update(sa=SA, coin=[round(float(xc),1), round(float(yc),1)], gauche=round(float(xc-cols[0]),1), droite=round(float(cols[-1]-xc),1))
    print(k+1, mes[k]['coin'])
for k,r in enumerate(mes):
    i,x,y,w,h,a = comps[k]; xc,yc = r['coin']; sa=r['sa']; sb=r['sb']
    for xe, ye in [(xc-r['gauche'], yc-sa*r['gauche']), (xc+r['droite'], yc-sb*r['droite'])]:
        cv2.line(im, (int(x+xe), int(y+ye)), (int(x+xc), int(y+yc)), (0,0,255), 2)
json.dump(mes, open('mesures.json','w'), indent=1)
cv2.imwrite('controle2.png', cv2.resize(im, None, fx=0.75, fy=0.75))
