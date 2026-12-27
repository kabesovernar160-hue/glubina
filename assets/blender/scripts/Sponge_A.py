import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
# Barrel sponge, 5 high: ribbed vase with an open mouth and two young ones at the foot.
B = Geo()
def barrel(c, r, h, sides, wave):
    B.lathe(c, [(0,0),(r*.62,0),(r*.95,h*.35),(r,h*.65),(r*.8,h),(r*.58,h*.97),(r*.5,h*.55),(0,h*.5)], sides, wave=wave)
barrel((0,0,0), 2.3, 5, 14, .08)
barrel((2.6,-1.0,0), 1.1, 2.3, 10, .08)
barrel((-1.5,-2.1,0), .85, 1.6, 10, .08)
finish('Sponge_A', [B.obj('Body')], 800)
