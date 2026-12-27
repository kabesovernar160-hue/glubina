import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
# Plates, 7 high: tiers of thick tilted shelves on a crooked stem.
B = Geo()
B.tube([(0,0,0),(.3,.2,2),(-.4,-.1,4),(.1,.1,6)], [1.7,1.0,.8,.6], 7, cap0=True, cap1=True)
for x, y, z, r, tilt, turn in ((1.6,.4,1.9,3.3,.16,.3),(-1.9,.8,3.0,3.5,.14,2.6),(.5,-1.5,4.3,3.0,.17,4.6),(.1,.4,5.8,2.6,.1,1.2)):
    b = len(B.v)
    B.lathe((0,0,0), [(0,-.75),(r*.45,-.5),(r,.05),(r*.93,.4),(r*.4,.1),(0,0)], 10, wave=.07)
    m = Matrix.Translation((x,y,z)) @ Matrix.Rotation(turn,4,'Z') @ Matrix.Rotation(-tilt,4,'Y')
    for i in range(b, len(B.v)): B.v[i] = m @ B.v[i]
finish('Coral_C', [B.obj('Body')], 800)
