#!/usr/bin/env python3
"""Range les widgets de bureau proprement, en évitant les zones chargées du fond d'écran.

Principe (pour que ce soit toujours joli) : les widgets sont empilés en colonnes ou en rangées
qui partent des 4 coins de l'écran, alignés sur les marges, avec exactement `gap` pixels entre eux.
Le fond d'écran sert seulement à choisir QUELS coins et QUEL sens cachent le moins l'image.

Entrée : chemin du fond, taille d'écran, marges réservées (barre, dock) et la liste des widgets en JSON
         [{"key": "clock", "w": 360, "h": 200, "scale": 1, "fixed": false, "x": 0, "y": 0}, ...]
         w/h = taille de base du widget, scale = sa taille réglée (ignorée avec --auto-scale).
         Les widgets "fixed" (ex. visualiseur audio) ne bougent pas mais leur place est réservée.
Sortie : {"clock": [x, y, échelle], ...} en pixels écran.
"""
import os
os.environ["OPENCV_LOG_LEVEL"] = "SILENT"
import argparse
import json
import cv2
import numpy as np

SCALE = 4  # analyse sur une image 4x plus petite : rapide et largement assez précis
SCALES = [1.1, 1.0, 0.95, 0.9, 0.85, 0.8]  # tailles essayées avec --auto-scale : UNE taille commune à tous les widgets
CORNERS = ["tl", "tr", "bl", "br"]


def busy_map(path, sw, sh):
    img = cv2.imread(path, cv2.IMREAD_GRAYSCALE)
    if img is None:
        raise FileNotFoundError(path)
    # Même cadrage que le fond d'écran : remplir l'écran puis centrer
    h, w = img.shape
    s = max(sw / w, sh / h)
    img = cv2.resize(img, (max(sw, int(w * s)), max(sh, int(h * s))), interpolation=cv2.INTER_AREA)
    y0, x0 = (img.shape[0] - sh) // 2, (img.shape[1] - sw) // 2
    img = img[y0:y0 + sh, x0:x0 + sw]
    small = cv2.resize(img, (sw // SCALE, sh // SCALE), interpolation=cv2.INTER_AREA).astype(np.float32)
    # « Chargé » = détails/contours (montagne, arbres, objets) ; ciel et aplats = calme
    gx = cv2.Sobel(small, cv2.CV_32F, 1, 0, ksize=3)
    gy = cv2.Sobel(small, cv2.CV_32F, 0, 1, ksize=3)
    edges = cv2.GaussianBlur(np.hypot(gx, gy), (0, 0), 2)
    return edges / (edges.max() + 1e-6)


def fits(x, y, w, h, rects, gap, area):
    left, top, right, bottom = area
    if x < left or y < top or x + w > right or y + h > bottom:
        return False
    return all(x >= rx + rw + gap or x + w + gap <= rx or y >= ry + rh + gap or y + h + gap <= ry
               for (rx, ry, rw, rh) in rects)


def uneven(x, y, w, h, rects, gap):
    """Vrai si ce rectangle fait face à un voisin avec un écart proche mais différent de `gap` (moche)."""
    for (rx, ry, rw, rh) in rects:
        if y < ry + rh and ry < y + h and gap < max(rx - (x + w), x - (rx + rw)) < 3 * gap:
            return True
        if x < rx + rw and rx < x + w and gap < max(ry - (y + h), y - (ry + rh)) < 3 * gap:
            return True
    return False


class Layout:
    def __init__(self, busy, area, gap, fixed_rects):
        self.busy_int = cv2.integral(busy)
        self.area, self.gap = area, gap
        self.rects = list(fixed_rects)          # tout ce qui est posé (fixes compris)
        self.stacks = {}                        # coin -> {"orient": "v"/"h", "cursor": int, "members": [...]}
        self.result, self.cost = {}, 0.0

    def busy_of(self, x, y, w, h):
        x1, y1 = x // SCALE, y // SCALE
        x2 = min(self.busy_int.shape[1] - 1, (x + w) // SCALE)
        y2 = min(self.busy_int.shape[0] - 1, (y + h) // SCALE)
        s = self.busy_int[y2, x2] - self.busy_int[y1, x2] - self.busy_int[y2, x1] + self.busy_int[y1, x1]
        return float(s) / max(1, (x2 - x1) * (y2 - y1))

    def slot(self, corner, orient, w, h):
        """Prochaine place libre dans la pile de ce coin, dans ce sens."""
        left, top, right, bottom = self.area
        st = self.stacks.get(corner)
        cur = st["cursor"] if st else None
        if orient == "v":   # colonne : vers le bas depuis un coin du haut, vers le haut depuis un coin du bas
            x = left if corner in ("tl", "bl") else right - w
            if corner in ("tl", "tr"):
                y = top if cur is None else cur
            else:
                y = (bottom if cur is None else cur) - h
        else:               # rangée : vers le centre de l'écran
            y = top if corner in ("tl", "tr") else bottom - h
            if corner in ("tl", "bl"):
                x = left if cur is None else cur
            else:
                x = (right if cur is None else cur) - w
        return x, y

    def options(self, w, h):
        for corner in CORNERS:
            st = self.stacks.get(corner)
            for orient in ([st["orient"]] if st else ["v", "h"]):
                yield corner, orient

    def place(self, key, corner, orient, w, h, sc, cost):
        x, y = self.slot(corner, orient, w, h)
        st = self.stacks.setdefault(corner, {"orient": orient, "cursor": None, "members": [], "rects": []})
        g = self.gap
        if orient == "v":
            st["cursor"] = y + h + g if corner in ("tl", "tr") else y - g
        else:
            st["cursor"] = x + w + g if corner in ("tl", "bl") else x - g
        st["members"].append(key)
        st["rects"].append((x, y, w, h))
        self.rects.append((x, y, w, h))
        self.result[key] = [int(x), int(y), sc]
        self.cost += cost


def candidate_cost(lay, wdg, corner, orient, sc, calm, auto_scale):
    w, h = int(np.ceil(wdg["w"] * sc)), int(np.ceil(wdg["h"] * sc))
    x, y = lay.slot(corner, orient, w, h)
    if not fits(x, y, w, h, lay.rects, lay.gap, lay.area):
        return None
    st = lay.stacks.get(corner)
    own = st["rects"] if st else []
    others = [r for r in lay.rects if r not in own]
    c = lay.busy_of(x, y, w, h)
    c += 0.3 if uneven(x, y, w, h, others, lay.gap) else 0.0        # jamais d'écarts « presque collés »
    c += 0.015 * (len(st["members"]) if st else 0)                   # piles courtes : on répartit dans les coins
    if auto_scale:
        c += 0.12 * max(0.0, 1.0 - sc)                               # rétrécir seulement si ça aide vraiment
        c += 0.06 * max(0.0, sc - 1.0) if c > calm else -0.05 * (sc - 1.0)  # agrandir si la zone est calme
    return c, w, h


def greedy(busy, widgets, area, gap, fixed_rects, calm, first_choice=None, common_scale=None):
    lay = Layout(busy, area, gap, fixed_rects)
    for i, wdg in enumerate(widgets):
        scales = [common_scale] if common_scale else [wdg.get("scale", 1)]
        best = None
        for corner, orient in lay.options(0, 0):
            if i == 0 and first_choice and (corner, orient) != first_choice:
                continue
            for sc in scales:
                r = candidate_cost(lay, wdg, corner, orient, sc, calm, False)
                if r and (best is None or r[0] < best[0]):
                    best = (r[0], corner, orient, sc, r[1], r[2])
        if best is None:
            return None  # ne rentre pas dans cette organisation
        cost, corner, orient, sc, w, h = best
        lay.place(wdg["key"], corner, orient, w, h, sc, cost)
    return lay


def free_fallback(busy, widgets, area, gap, fixed_rects):
    """Dernier recours (écran trop petit pour des piles) : place libre la moins chargée, sans chevauchement."""
    lay = Layout(busy, area, gap, fixed_rects)
    left, top, right, bottom = area
    for wdg in widgets:
        sc = wdg.get("scale", 1)
        w, h = int(np.ceil(wdg["w"] * sc)), int(np.ceil(wdg["h"] * sc))
        best = None
        for y in range(top, max(top + 1, bottom - h + 1), 16):
            for x in range(left, max(left + 1, right - w + 1), 16):
                if fits(x, y, w, h, lay.rects, gap, area):
                    c = lay.busy_of(x, y, w, h)
                    if best is None or c < best[0]:
                        best = (c, x, y)
        x, y = (best[1], best[2]) if best else (left, top)
        lay.rects.append((x, y, w, h))
        lay.result[wdg["key"]] = [int(x), int(y), sc]
    return lay


def place(busy, widgets, top, bottom, side, gap, auto_scale=False):
    H, W = busy.shape
    area = (side, top, W * SCALE - side, H * SCALE - bottom)
    fixed_rects = []
    for wdg in widgets:
        if wdg.get("fixed"):
            sc = wdg.get("scale", 1)
            fixed_rects.append((int(wdg["x"]), int(wdg["y"]), int(np.ceil(wdg["w"] * sc)), int(np.ceil(wdg["h"] * sc))))
    movable = [w for w in widgets if not w.get("fixed")]
    # L'horloge d'abord (elle choisit le meilleur coin), puis du plus grand au plus petit
    movable.sort(key=lambda w: (w["key"] != "clock", -w["w"] * w["h"]))
    calm = float(np.percentile(busy, 35))

    # On essaie chaque coin/sens pour le premier widget, on garde l'organisation la moins gênante
    def best_layout(common_scale=None):
        # On essaie chaque coin/sens pour le premier widget, on garde l'organisation la moins gênante
        found = [greedy(busy, movable, area, gap, fixed_rects, calm, (c, o), common_scale)
                 for c in CORNERS for o in ("v", "h")]
        found = [l for l in found if l is not None]
        return min(found, key=lambda l: l.cost) if found else None

    lay = None
    if auto_scale and movable:
        # Taille commune : la plus grande qui donne une disposition calme (harmonie entre widgets)
        best_score = None
        for sc in SCALES:
            cand = best_layout(sc)
            if cand is None:
                continue
            avg = cand.cost / len(movable)
            score = avg + 0.15 * max(0.0, 1.0 - sc) + (0.10 * (sc - 1.0) if avg > calm else -0.02 * (sc - 1.0))
            if best_score is None or score < best_score:
                best_score, lay = score, cand
    if lay is None:
        lay = best_layout() or free_fallback(busy, movable, area, gap, fixed_rects)
    return {k: [v[0], v[1], round(v[2], 2)] for k, v in lay.result.items()}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("wallpaper")
    ap.add_argument("--screen-width", type=int, required=True)
    ap.add_argument("--screen-height", type=int, required=True)
    ap.add_argument("--top", type=int, default=60)
    ap.add_argument("--bottom", type=int, default=100)
    ap.add_argument("--side", type=int, default=24)
    ap.add_argument("--gap", type=int, default=24)
    ap.add_argument("--widgets", required=True)
    ap.add_argument("--auto-scale", action="store_true", help="choisir aussi la taille de chaque widget")
    a = ap.parse_args()
    busy = busy_map(a.wallpaper, a.screen_width, a.screen_height)
    print(json.dumps(place(busy, json.loads(a.widgets), a.top, a.bottom, a.side, a.gap, a.auto_scale)))


if __name__ == "__main__":
    main()
