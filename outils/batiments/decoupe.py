import cv2, numpy as np, json, sys
im = cv2.imread('planche2.png')
h, w = im.shape[:2]
bg = np.array([218,218,218], np.int16)
d = np.abs(im.astype(np.int16) - bg).max(axis=2)
cand = (d <= 9).astype(np.uint8)
# fond = composante du fond connectée au bord
n, lab = cv2.connectedComponents(cand, connectivity=4)
bordlabs = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:,0], lab[:,-1]]))) - {0}
fond = np.isin(lab, list(bordlabs))
obj = (~fond).astype(np.uint8)
obj = cv2.morphologyEx(obj, cv2.MORPH_OPEN, np.ones((3,3),np.uint8))
n, lab, st, cen = cv2.connectedComponentsWithStats(obj, connectivity=8)
comps = [(i, st[i]) for i in range(1, n) if st[i][4] > 5000]
print(len(comps))
for i, s in comps: print(i, s)
np.save('lab.npy', lab); json.dump([[int(i)]+[int(x) for x in s] for i,s in comps], open('comps.json','w'))
