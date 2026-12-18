import numpy as np, json, cv2
lab = np.load('lab.npy'); comps = json.load(open('comps.json'))
comps.sort(key=lambda c: (round(c[2]/380), c[1]))
im = cv2.imread('planche2.png')
def robuste(xs, ys):
    p = np.polyfit(xs, ys, 1)
    for _ in range(6):
        r = np.abs(np.polyval(p, xs) - ys); ok = r < max(1.2, np.median(r)*2)
        p = np.polyfit(xs[ok], ys[ok], 1)
    return p
res=[]
for k,(i,x,y,w,h,a) in enumerate(comps):
    m = lab[y:y+h, x:x+w]==i
    cols = np.where(m.any(0))[0]
    bot = np.array([np.where(m[:,c])[0].max() for c in cols], float)
    W = cols[-1]-cols[0]
    L = (cols > cols[0]+0.03*W) & (cols < cols[0]+0.22*W); R = (cols < cols[-1]-0.03*W) & (cols > cols[-1]-0.22*W)
    pl = robuste(cols[L].astype(float), bot[L]); pr = robuste(cols[R].astype(float), bot[R])
    xc = (pr[1]-pl[1])/(pl[0]-pr[0]); yc = np.polyval(pl, xc)
    res.append(dict(k=k+1, box=[int(v) for v in (x,y,w,h)], sa=round(float(pl[0]),3), sb=round(float(-pr[0]),3),
        coin=[round(float(xc),1), round(float(yc),1)], gauche=round(float(xc-cols[0]),1), droite=round(float(cols[-1]-xc),1),
        yg=round(float(np.polyval(pl, cols[0])),1), yd=round(float(np.polyval(pr, cols[-1])),1)))
    print(res[-1])
    for (x0,y0) in [(cols[0], np.polyval(pl, cols[0])), (cols[-1], np.polyval(pr, cols[-1]))]:
        cv2.line(im, (int(x+x0), int(y+y0)), (int(x+xc), int(y+yc)), (0,0,255), 1)
json.dump(res, open('mesures.json','w'), indent=1)
cv2.imwrite('controle.png', im)
