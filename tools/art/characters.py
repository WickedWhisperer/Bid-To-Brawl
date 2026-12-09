"""Draws the eight original Bid to Brawl characters.

Run:  python3 characters.py <output folder>
Every character faces right (or front), so the game can flip them for Player 2.
"""
import math
import os
import sys

from PIL import Image, ImageDraw

from artlib import (INK, WHITE, Art, darken, ell, flame_pts, hexagon, hexc,
                    lighten, mirror, rrect, smooth, star_pts)

FIRE = hexc('#ff7a3d')
WATER = hexc('#3ea8ff')
NATURE = hexc('#5fd35f')
SHADOW = hexc('#b05cff')


# ------------------------------------------------------------ Tidebreaker
def tidebreaker():
    a = Art()
    a.glow(50, 56, 54, WATER, 0.5)
    a.shadow()
    navy, blue = hexc('#1d4a96'), hexc('#3b8ad6')
    teal, pale = hexc('#5fd0d8'), hexc('#dcf7ff')

    for x in (30, 56):                                   # legs and feet
        a.shape(rrect(x, 70, x + 14, 89, 4), grad=(blue, navy))
        a.oval(x + 7, 89.5, 10, 3.6, fill=navy)

    a.shape(smooth([(27, 38), (50, 34), (73, 38), (81, 56), (73, 78),
                    (50, 81), (27, 78), (19, 56)], 10),
            grad=(lighten(blue, .18), navy))              # torso
    a.oval(50, 60, 15, 13, grad=(lighten(teal, .35), teal))
    for i in range(3):                                    # wave marks
        y = 54 + i * 5
        a.line(smooth([(39, y), (44, y - 2), (50, y + .5), (56, y - 2), (61, y)],
                      6, closed=False), 1.1, pale, alpha=220)

    for sgn, x in ((-1, 13), (1, 75)):                    # arms
        a.shape(rrect(x, 46, x + 12, 68, 5), grad=(blue, navy))
    for x in (19, 81):                                    # fists
        a.oval(x, 73, 8.8, 8.2, grad=(lighten(navy, .25), darken(navy, .2)))
        a.gloss(ell(x - 2.5, 70, 3, 2, -30), 80)
    for sgn, x in ((-1, 21), (1, 79)):                    # shoulders
        a.oval(x, 41, 11.5, 9, rot=sgn * 18, grad=(lighten(teal, .3), blue))
        for dx, dy in ((-3, -1), (2, 1), (5, -2)):
            a.oval(x + sgn * dx, 41 + dy, 1.5, 1.2, fill=pale, sw=.6)

    a.oval(50, 27, 15.5, 13.5, grad=(lighten(blue, .3), navy))   # helmet
    a.shape(rrect(36, 24.5, 64, 33, 3.5), fill=hexc('#0a1936'))  # visor
    for x in (44.5, 55.5):
        a.glow(x, 29, 7, hexc('#7ff3ff'), .7)
        a.oval(x, 29, 3.3, 2.1, fill=hexc('#9ffaff'), stroke=None)
    crest = smooth([(40, 19), (45, 9), (55, 5), (63, 10), (59, 12), (54, 10),
                    (50, 14), (49, 20)], 8)
    a.shape(crest, grad=(WHITE, teal))
    a.gloss(ell(44, 21, 5, 2.2, -20), 90)
    a.gloss(ell(24, 38, 4, 2, -20), 90)
    a.gloss(ell(76, 38, 4, 2, 20), 70)
    return a


# ----------------------------------------------------------------- Quarry
def quarry():
    a = Art()
    a.glow(50, 56, 54, NATURE, 0.42)
    a.shadow()
    stone, dark = hexc('#938b7b'), hexc('#5a5448')
    moss, moss_l = hexc('#4fae43'), hexc('#8de26a')

    for x in (30, 55):                                    # legs
        a.shape(smooth([(x, 70), (x + 15, 70), (x + 17, 88), (x - 2, 88)], 6),
                grad=(stone, dark))
    a.shape(smooth([(23, 42), (40, 33), (62, 33), (78, 41), (82, 64),
                    (70, 81), (32, 81), (19, 63)], 10),
            grad=(lighten(stone, .2), dark))              # body boulder
    for pts in ([(35, 48), (42, 56), (38, 66)], [(62, 46), (58, 58), (65, 70)],
                [(46, 70), (52, 76)]):                    # cracks
        a.line(smooth(pts, 6, closed=False), .9, INK[:3], alpha=200)

    for sgn, x in ((-1, 12), (1, 88)):                    # arms and fists
        a.shape(smooth([(x - 7, 46), (x + 7, 46), (x + 9, 66), (x - 9, 66)], 6),
                grad=(stone, dark))
        a.shape(smooth([(x - 11, 66), (x, 62), (x + 11, 66), (x + 9, 80),
                        (x - 9, 80)], 7), grad=(lighten(stone, .15), dark))

    for pts in ([(25, 44), (36, 38), (44, 44), (40, 52), (28, 52)],
                [(58, 70), (68, 66), (74, 72), (66, 78)]):  # moss patches
        a.shape(smooth(pts, 7), grad=(moss_l, moss), sw=1)
    a.oval(60, 44, 3.4, 2.4, fill=moss_l, sw=.8)

    a.shape(smooth([(35, 30), (40, 18), (60, 18), (66, 30), (60, 40),
                    (40, 40)], 9), grad=(lighten(stone, .25), dark))   # head
    for x in (43.5, 56.5):
        a.glow(x, 29, 6.5, hexc('#e3ff6a'), .65)
        a.shape(rrect(x - 3.4, 26.4, x + 3.4, 31.6, 1.6), fill=hexc('#e3ff6a'), sw=.8)
    a.line(smooth([(43, 36), (50, 38), (57, 36)], 6, closed=False), 1, INK[:3])
    a.line(smooth([(50, 19), (49, 12), (53, 7)], 6, closed=False), 1.4, moss, ink=True)
    for x, y, rot in ((53, 7, -35), (49.5, 10.5, 40)):    # sprout leaves
        a.oval(x + 3, y, 4.2, 2.2, rot=rot, grad=(moss_l, moss), sw=.9)
    a.gloss(ell(46, 22, 5, 2, -15), 80)
    a.gloss(ell(30, 42, 4, 2, -25), 70)
    return a


# -------------------------------------------------------------- Emberwolf
def emberwolf():
    a = Art()
    a.glow(50, 58, 56, FIRE, 0.5)
    a.shadow(48, 91, 34, 4)
    fur, fur_d = hexc('#c2402f'), hexc('#7a1d2b')
    f1, f2 = hexc('#ffb23c'), hexc('#ff5a1f')

    a.shape(flame_pts(20, 56, 22, 40, -8), grad=(f1, f2), sw=1.2)       # tail
    a.shape(flame_pts(20, 56, 12, 26, -6), fill=hexc('#fff0a6'), stroke=None)
    for x in (27, 58):                                                  # far legs
        a.shape(smooth([(x, 60), (x + 10, 60), (x + 10, 82), (x + 13, 88),
                        (x - 1, 88), (x + 1, 80)], 5),
                grad=(fur_d, darken(fur_d, .35)), sw=1.2)
    a.shape(smooth([(20, 54), (28, 42), (46, 38), (64, 42), (70, 56), (64, 68),
                    (46, 73), (30, 70)], 10), grad=(lighten(fur, .12), fur_d))
    for x in (36, 66):                                                  # near legs
        a.shape(smooth([(x, 58), (x + 11, 58), (x + 11, 80), (x + 15, 89),
                        (x - 2, 89), (x + 1, 79)], 5),
                grad=(lighten(fur, .08), fur_d), sw=1.3)
        a.oval(x + 6.5, 89.5, 8.5, 3, fill=darken(fur_d, .25), sw=1)
    for x in (36, 66):                                                  # paw fire
        a.shape(flame_pts(x + 6.5, 90, 8, 11), grad=(f1, f2), sw=.7)
    a.oval(63.5, 58, 4.6, 8.5, rot=-8, grad=(hexc('#ffd9a0'), hexc('#e98a5a')),
           stroke=None, alpha=235)                                      # chest

    for x, y, w, h, lean in ((58, 46, 12, 22, -3), (52, 44, 11, 18, -4),
                             (64, 42, 11, 20, 2)):                      # mane
        a.shape(flame_pts(x, y, w, h, lean), grad=(f1, f2), sw=1)
    a.shape(smooth([(64, 40), (72, 31), (84, 32), (90, 40), (96, 46), (93, 53),
                    (82, 55), (70, 52)], 9), grad=(lighten(fur, .2), fur))   # head
    a.shape([(66, 33), (65, 17), (75, 29)], grad=(lighten(fur, .1), fur_d), sw=1.2)
    a.shape([(74, 30), (77, 14), (84, 31)], grad=(lighten(fur, .2), fur_d), sw=1.2)
    a.shape([(68, 31), (67, 22), (73, 29)], fill=f1, stroke=None)
    a.oval(95, 47, 2.4, 2, fill=INK, stroke=None)                        # nose
    a.shape([(78, 38), (84, 36), (86, 41), (80, 43)], fill=hexc('#fff176'), sw=.8)
    a.oval(82, 39.8, 1.5, 1.5, fill=INK, stroke=None)
    a.line([(77, 35), (86, 37)], 1.3, INK[:3])                           # angry brow
    for x in (86, 90):                                                   # teeth
        a.shape([(x, 52.5), (x + 1.8, 52.5), (x + .9, 56)], fill=WHITE, sw=.4)
    a.gloss(ell(76, 36, 4, 1.6, -10), 80)
    return a


# --------------------------------------------------------------- Nightjar
def nightjar():
    a = Art()
    a.glow(48, 50, 56, SHADOW, 0.5)
    a.shadow(48, 91, 22, 3.2, 60)
    deep, mid, hi = hexc('#21143f'), hexc('#4a3984'), hexc('#7f62c8')

    for pts in ([(36, 66), (14, 84), (20, 90), (38, 78)],
                [(40, 68), (24, 90), (31, 92), (44, 76)],
                [(33, 63), (10, 74), (14, 80), (34, 72)]):               # tail
        a.shape(smooth(pts, 6), grad=(mid, deep), sw=1.1)
    far = [(48, 50), (30, 28), (16, 12), (21, 26), (9, 24), (20, 36), (10, 40),
           (26, 44), (40, 56)]
    a.shape(smooth(far, 5), grad=(lighten(mid, .1), deep), sw=1.1)                    # far wing
    a.shape(smooth([(46, 46), (46, 66), (60, 74), (68, 62), (66, 46)], 8),
            grad=(hi, deep), sw=0)
    a.shape(smooth([(36, 52), (50, 44), (68, 50), (68, 66), (50, 76), (36, 68)], 9),
            grad=(hi, deep))                                             # body
    a.shape(smooth([(42, 56), (50, 52), (60, 58), (58, 70), (48, 72)], 7),
            grad=(hexc('#d7caff'), hi), sw=.8)                           # belly
    for y in (58, 63, 68):
        a.line([(44, y), (56, y + 1.5)], .7, mid, alpha=200)
    near = [(52, 50), (62, 28), (74, 8), (73, 22), (86, 16), (79, 30), (92, 30),
            (78, 40), (80, 48), (66, 56)]
    a.shape(smooth(near, 5), grad=(lighten(hi, .22), mid), sw=1.2)                    # near wing
    for pts in ([(58, 46), (76, 22)], [(62, 48), (84, 32)], [(60, 50), (80, 42)]):
        a.line(pts, .7, hexc('#d7caff'), alpha=150)
    a.oval(68, 42, 9, 8.5, grad=(hi, mid))                               # head
    a.shape([(65, 35), (60, 26), (70, 33)], grad=(mid, deep), sw=1)      # tuft
    a.shape([(75, 41), (88, 45), (76, 49)], fill=hexc('#ffd86b'), sw=1)  # beak
    a.glow(70, 41, 7, hexc('#ff4fd8'), .7)
    a.eye(70, 41, 3.8, 3.8, hexc('#ff4fd8'), look=(.5, 0))
    a.line([(65, 37), (74, 38.5)], 1.2, INK[:3])
    for x in (46, 54):                                                   # talons
        a.line([(x, 75), (x + 2, 81), (x + 5, 82)], 1.3, hexc('#ffd86b'), ink=True, ink_w=.5)
    a.gloss(ell(66, 39, 3.5, 1.3, -20), 90)
    return a


# --------------------------------------------------------------- Glasswing
def glasswing():
    a = Art()
    a.glow(50, 48, 54, WATER, 0.5)
    a.shadow(50, 91, 18, 3, 50)
    wing_c, vein = hexc('#8fe3ff'), hexc('#e8fbff')

    for pts in ([(48, 46), (30, 20), (8, 16), (4, 38), (18, 54), (42, 56)],
                [(52, 46), (70, 20), (92, 16), (96, 38), (82, 54), (58, 56)]):
        a.shape(smooth(pts, 9), grad=(wing_c, hexc('#4aa8e8')), alpha=190,
                stroke=hexc('#2c7dc0'), sw=1.1)                          # upper wings
    for pts in ([(48, 56), (28, 66), (18, 84), (34, 88), (46, 70)],
                [(52, 56), (72, 66), (82, 84), (66, 88), (54, 70)]):
        a.shape(smooth(pts, 8), grad=(wing_c, hexc('#4aa8e8')), alpha=170,
                stroke=hexc('#2c7dc0'), sw=1.0)                          # lower wings
    for pts in ([(46, 46), (26, 26), (12, 24)], [(44, 50), (22, 44), (10, 40)],
                [(46, 58), (30, 70), (24, 82)]):
        for p in (pts, mirror(pts)):
            a.line(smooth(p, 6, closed=False), .8, vein, alpha=210)
    for x, y in ((17, 32), (83, 32)):
        a.oval(x, y, 5.5, 5.5, fill=vein, alpha=120, stroke=WHITE, sw=.8)
        a.oval(x, y, 2.6, 2.6, fill=hexc('#3ea8ff'), stroke=None)

    a.shape(smooth([(44, 50), (50, 44), (56, 50), (55, 70), (50, 76), (45, 70)], 8),
            grad=(hexc('#bff2ff'), hexc('#4aa8e8')))                     # body
    a.shape(star_pts(50, 58, 6, .45), grad=(WHITE, hexc('#7fe3ff')), sw=.8)
    a.glow(50, 58, 9, WHITE, .7)
    for x in (46, 54):                                                   # legs
        a.line([(x, 74), (x - (3 if x < 50 else -3), 84)], 1.1, hexc('#2c7dc0'))
    for sgn in (-1, 1):                                                  # antennae
        pts = [(50 + sgn * 3, 28), (50 + sgn * 9, 14), (50 + sgn * 15, 10)]
        a.line(smooth(pts, 6, closed=False), 1, hexc('#2c7dc0'), ink=True, ink_w=.4)
        a.oval(50 + sgn * 15, 10, 2.6, 2.6, fill=hexc('#fff176'), sw=.8)
    a.oval(50, 38, 11, 10.5, grad=(hexc('#f0fbff'), hexc('#bfe9fb')))    # head
    for x in (45.5, 54.5):
        a.eye(x, 38, 3.6, 4.2, hexc('#2e9bff'), look=(0, .3))
    for x in (41, 59):
        a.oval(x, 42.5, 2.2, 1.4, fill=hexc('#ff9fb8'), alpha=200, stroke=None)
    a.line(smooth([(47.5, 44), (50, 45.8), (52.5, 44)], 5, closed=False), .9, INK[:3])
    a.gloss(ell(46, 32, 4, 1.6, -15), 110)
    return a


# ------------------------------------------------------------------ Solace
def solace():
    a = Art()
    a.glow(50, 52, 54, FIRE, 0.45)
    a.shadow()
    wax, wax_d = hexc('#fff3d2'), hexc('#ffc977')
    f1, f2 = hexc('#ffe27a'), hexc('#ff8a3c')

    for x in (41, 59):                                                   # feet
        a.oval(x, 87, 6, 3.4, fill=wax_d)
    a.shape(rrect(31, 38, 69, 86, 8), grad=(wax, wax_d))                 # body
    drips = smooth([(29, 40), (31, 34), (44, 34), (50, 36), (56, 34), (69, 34),
                    (71, 40), (66, 46), (63, 54), (58, 48), (50, 44), (43, 50),
                    (38, 58), (34, 48)], 6)
    a.shape(drips, grad=(WHITE, wax), sw=1.2)                            # wax drips
    a.gloss(ell(36, 62, 2.2, 10, 0), 90)

    a.glow(50, 20, 20, hexc('#ffd27a'), .6)
    a.shape(flame_pts(50, 36, 17, 30, 2), grad=(f1, f2), sw=1.3)         # flame
    a.shape(flame_pts(50, 35, 8, 17, 1.5), fill=hexc('#fffbe0'), stroke=None)

    for x in (28, 72):                                                   # arms
        a.oval(x, 62, 4.6, 6.4, fill=wax_d, sw=1.2)
    a.shape(smooth([(50, 78), (43, 72), (44, 66), (50, 68), (56, 66), (57, 72)], 8),
            grad=(hexc('#ff9fb8'), hexc('#e8456b')), sw=1)               # heart
    a.glow(50, 70, 9, hexc('#ff6f91'), .55)

    for x in (43, 57):                                                   # happy eyes
        a.line(smooth([(x - 3.5, 53), (x, 49.2), (x + 3.5, 53)], 7, closed=False), 1.3, INK[:3])
    for x in (38, 62):
        a.oval(x, 57, 3.4, 2.2, fill=hexc('#ff9fb8'), alpha=210, stroke=None)
    a.line(smooth([(46.5, 57), (50, 60), (53.5, 57)], 6, closed=False), 1.1, INK[:3])
    return a


# ------------------------------------------------------------------ Hexline
def hexline():
    a = Art()
    a.glow(50, 54, 56, SHADOW, 0.5)
    a.shadow(50, 91, 30, 4)
    cloak, cloak_d = hexc('#6a43a3'), hexc('#241247')
    mag = hexc('#ff4fd8')

    a.shape(smooth([(50, 16), (64, 26), (70, 52), (84, 88), (68, 91), (58, 86),
                    (50, 91), (42, 86), (32, 91), (16, 88), (30, 52), (36, 26)], 8),
            grad=(lighten(cloak, .12), cloak_d))                         # cloak
    a.shape(smooth([(50, 16), (60, 24), (62, 46), (50, 44), (38, 46), (40, 24)], 8),
            grad=(lighten(cloak, .3), cloak), sw=1.1)                    # hood rim
    a.oval(50, 34, 11.5, 13, fill=hexc('#0e0722'), sw=1.2)               # hood face
    for x in (45.5, 54.5):
        a.glow(x, 35, 7, mag, .8)
        a.shape(smooth([(x - 3.2, 35.8), (x, 32.8), (x + 3.2, 35.8), (x, 37.6)], 6),
                fill=hexc('#ffd0f4'), stroke=None)
    a.shape(hexagon(50, 64, 8, 0), fill=None, stroke=hexc('#ffd86b'), sw=1.2)
    a.shape(hexagon(50, 64, 3.6, 0), fill=hexc('#ffd86b'), stroke=None)
    a.line([(50, 56), (50, 53)], 1, hexc('#ffd86b'))
    for x, y in ((25, 60), (75, 60)):                                    # floating hands
        a.glow(x, y, 10, mag, .55)
        a.oval(x, y, 5, 5.5, grad=(hexc('#efe0ff'), hexc('#b895f0')), sw=1.2)
    for x, y, r, rot in ((20, 36, 6.4, 0), (82, 42, 5.2, 12), (74, 22, 4, 0),
                         (26, 18, 3.4, 20)):                             # hex runes
        a.glow(x, y, r * 2.4, mag, .45)
        a.shape(hexagon(x, y, r, rot), fill=hexc('#3a1458'), stroke=mag, sw=1.1)
        a.shape(hexagon(x, y, r * .45, rot), fill=mag, stroke=None)
    a.gloss(ell(41, 24, 3.5, 1.6, -25), 70)
    return a


# ------------------------------------------------------------------ Tangle
def tangle():
    a = Art()
    a.glow(50, 54, 54, NATURE, 0.5)
    a.shadow(50, 91, 26, 4)
    g1, g2 = hexc('#78d364'), hexc('#2b8247')
    vine = hexc('#3e9a4c')
    pink, pink_d = hexc('#ff8fc7'), hexc('#d03a95')

    for sgn in (-1, 1):                                                  # root feet
        for dx in (6, 14):
            pts = [(50 + sgn * dx, 80), (50 + sgn * (dx + 5), 88), (50 + sgn * (dx + 10), 90)]
            a.line(smooth(pts, 6, closed=False), 3, g2, ink=True, ink_w=.8)
    arm_l = [(33, 68), (20, 66), (10, 56), (10, 44), (18, 40), (23, 45), (19, 49)]
    for p in (arm_l, mirror(arm_l)):                                     # vine arms
        a.line(smooth(p, 8, closed=False), 3, vine, ink=True, ink_w=.8)
    for x, y, rot in ((14, 60, -30), (9, 48, 30), (84, 60, 30), (91, 48, -30)):
        a.oval(x, y, 5, 2.6, rot=rot, grad=(hexc('#9be67d'), g2), sw=.9)
    for x, y in ((12, 52), (88, 52), (16, 62), (84, 62)):                # thorns
        a.shape([(x - 1.6, y + 1.6), (x, y - 2.6), (x + 1.6, y + 1.6)],
                fill=hexc('#d9f2a4'), sw=.6)

    a.shape(smooth([(28, 66), (36, 54), (50, 50), (64, 54), (72, 66), (66, 82),
                    (50, 86), (34, 82)], 10), grad=(lighten(g1, .15), g2))   # bulb body
    a.gloss(ell(38, 62, 4, 7, 20), 80)
    for x, y in ((56, 70), (62, 62), (44, 76)):                          # spots
        a.oval(x, y, 2.2, 2.2, fill=hexc('#a8ee8a'), alpha=170, stroke=None)

    for i in range(8):                                                   # petals
        ang = i * 45 + 22
        px = 50 + 15.5 * math.cos(math.radians(ang))
        py = 33 + 15.5 * math.sin(math.radians(ang))
        a.oval(px, py, 8.2, 5.2, rot=ang, grad=(lighten(pink, .3), pink_d), sw=1.1)
    a.oval(50, 33, 13, 13, fill=hexc('#ffe27a'), grad=(hexc('#fff1a8'), hexc('#ffc23c')), sw=1.2)
    a.eye(50, 33, 9, 9.4, hexc('#4cd36b'), look=(0, .15))                # big eye
    a.shape(smooth([(39, 27), (50, 21), (61, 27)], 6, closed=False) + [(61, 29), (50, 25), (39, 29)],
            fill=hexc('#2b8247'), sw=1)                                  # upper lid
    a.sparkle(66, 18, 3.2, WHITE, 220)
    return a


CHARACTERS = {
    'tidebreaker': tidebreaker, 'quarry': quarry, 'emberwolf': emberwolf,
    'nightjar': nightjar, 'glasswing': glasswing, 'solace': solace,
    'hexline': hexline, 'tangle': tangle,
}


def main(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    thumbs = []
    for name, fn in CHARACTERS.items():
        img = fn().save(os.path.join(out_dir, f'{name}.png'))
        thumbs.append(img)
        print('wrote', name)

    # contact sheet for a quick look (not used by the game)
    sheet = Image.new('RGBA', (4 * 256, 2 * 256), (24, 20, 40, 255))
    for i, img in enumerate(thumbs):
        t = img.resize((256, 256), Image.LANCZOS)
        sheet.alpha_composite(t, dest=((i % 4) * 256, (i // 4) * 256))
    sheet.save(os.path.join(out_dir, '_contact_sheet.png'))


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else 'out')
