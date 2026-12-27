import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
# Fan, 10 high: thin webs between bent ribs, ragged edge, slightly cupped.
R = random.Random(8); B = Geo()
B.lathe((0,0,0), [(0,0),(1.8,0),(1.2,.7),(0,1.2)], 7, wave=.1)
def at(a, r, y=0): return V((math.sin(a)*r, .03*r*r*abs(math.sin(a)) + y, .6 + math.cos(a)*r))
N = 8; ang = [-1.25 + 2.5*i/(N-1) + R.uniform(-.06,.06) for i in range(N)]
top = [9.3*(1 - .3*(a/1.25)**2)*R.uniform(.86, 1.02) for a in ang]
bend = [R.uniform(-.1,.1) for _ in ang]
def rib(i, k): return ang[i]*min(1, .55 + .6*k) + bend[i]*math.sin(k*3.1)
for i in range(N):
    h = top[i]
    B.tube([at(rib(i,k), h*k) for k in (.06,.3,.55,.8,1)], [.55,.46,.38,.3,.16], 4, cap0=True, cap1=True)
for i in range(N-1):   # web slab: closed prism, its outer edge dips between the ribs
    cut = (.9,.62,.86,.93,.55,.88,.7)[i]
    rows = [(.1,.1),(.4,.4),(cut,cut)]
    edge = [(rib(i,k), top[i]*k) for k,_ in rows]
    m = (sum(rib(j,cut) for j in (i,i+1))/2, (top[i]+top[i+1])/2*(cut-.13))
    edge += [m] + [(rib(i+1,k), top[i+1]*k) for k,_ in reversed(rows)]
    b = len(B.v); n = len(edge)
    B.v += [at(a, r, -.13) for a, r in edge] + [at(a, r, .13) for a, r in edge]
    # quads across the slab, fanned from the two sides so it bends with the cup
    for q in ((0,1,5,6),(1,2,3),(1,3,5),(3,4,5)):
        B.f.append(tuple(b+j for j in reversed(q))); B.f.append(tuple(b+n+j for j in q))
    for j in range(n): k = (j+1) % n; B.f.append((b+j, b+k, b+n+k, b+n+j))
o = B.obj('Body')
import bmesh
bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
finish('Coral_A', [o], 800)
