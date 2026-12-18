import numpy as np, json, cv2
lab = np.load('lab.npy'); comps = json.load(open('comps.json'))
comps.sort(key=lambda c: (round(c[2]/380), c[1]))
res = json.load(open('mesures.json'))
im = cv2.imread('planche2.png')
SA = 0.352
for k in [5, 10, 11]:
    i,x,y,w,h,a = comps[k]
    m = lab[y:y+h, x:x+w]==i
    cols = np.where(m.any(0))[0]
    bot = np.array([np.where(m[:,c])[0].max() for c in cols], float)
    W = cols[-1]-cols[0]
    R = (cols < cols[-1]-0.03*W) & (cols > cols[-1]-0.22*W)
    pr = np.polyfit(cols[R].astype(float), bot[R], 1)
    # colonnes à gauche du coin probable
    left = cols < cols[0] + 0.6*W
    c = bot[left] - SA*cols[left]
    hist, edges = np.histogram(c, bins=np.arange(c.min(), c.max()+2, 1.5))
    c0 = edges[hist.argmax()] + 0.75
    xc = (pr[1]-c0)/(SA-pr[0]); yc = SA*xc + c0
    print(k+1, 'hist max', hist.max(), 'coin', round(xc,1), round(yc,1))
    r = res[k]; r.update(sa=SA, coin=[round(float(xc),1), round(float(yc),1)], gauche=round(float(xc-cols[0]),1), droite=round(float(cols[-1]-xc),1))
    cv2.line(im, (int(x+cols[0]), int(y+SA*cols[0]+c0)), (int(x+xc), int(y+yc)), (255,0,0), 1)
    cv2.line(im, (int(x+cols[-1]), int(y+np.polyval(pr, cols[-1]))), (int(x+xc), int(y+yc)), (255,0,0), 1)
json.dump(res, open('mesures.json','w'), indent=1)
cv2.imwrite('controle2.png', cv2.resize(im[400:1536, 350:1000], None, fx=0.9, fy=0.9))
