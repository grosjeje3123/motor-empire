import cv2, numpy as np, json
im = cv2.imread('planche.png')
xs = [(3, 338), (344, 680), (685, 1021)]; ys = [(3, 381), (387, 765), (771, 1149), (1155, 1533)]
lab_all = np.zeros(im.shape[:2], np.int32); comps = []
k = 0
for (y0, y1) in ys:
    for (x0, x1) in xs:
        c = im[y0:y1, x0:x1]
        bg = np.median(np.concatenate([c[0], c[-1], c[:, 0], c[:, -1]]), axis=0).astype(np.int16)
        d = np.abs(c.astype(np.int16) - bg).max(axis=2)
        n, lab = cv2.connectedComponents((d <= 9).astype(np.uint8), connectivity=4)
        bord = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
        obj = (~np.isin(lab, list(bord))).astype(np.uint8)
        obj = cv2.morphologyEx(obj, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
        n, l2, st, _ = cv2.connectedComponentsWithStats(obj, connectivity=8)
        i = 1 + int(np.argmax(st[1:, 4]))
        k += 1
        lab_all[y0:y1, x0:x1][l2 == i] = k
        x, y, w, h, a = st[i]
        comps.append([k, int(x + x0), int(y + y0), int(w), int(h), int(a)])
        print(comps[-1])
np.save('lab.npy', lab_all); json.dump(comps, open('comps.json', 'w'))
