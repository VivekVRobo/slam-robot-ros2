from tools.trajectory_metrics import Pose2
from tools.loop_closure_metrics import evaluate


def test_detects_return_loop():
    pts=[]
    xy=[(0,0),(1,0),(2,0),(2,1),(2,2),(1,2),(0,2),(0,1),(0,0)]
    k=0
    for a,b in zip(xy,xy[1:]):
        for j in range(10):
            t=j/10
            x=a[0]+(b[0]-a[0])*t
            y=a[1]+(b[1]-a[1])*t
            p=Pose2(x,y,0)
            pts.append((k*.1,p,p))
            k+=1
    pts.append((k*.1,Pose2(0,0,0),Pose2(0,0,0)))
    m=evaluate(pts,radius=.15,min_path=4,min_gap_samples=30)
    assert m['loop_events']>=1


def test_revisit_radius_remains_an_explicit_strict_boundary():
    pts=[]
    # Use a circular path that stays outside the revisit radius until the
    # final sampled point, so the test isolates the configured radius rather
    # than accidentally detecting an earlier near-revisit on the approach.
    center=(0,0)
    radius=2.0
    samples=50
    stop_angle=2*3.141592653589793-0.4
    for k in range(samples):
        angle=stop_angle*k/(samples-1)
        p=Pose2(center[0]+radius*__import__('math').cos(angle),
                center[1]+radius*__import__('math').sin(angle),0)
        pts.append((k*.1,p,p))
    final=Pose2(2.31,0,0)
    pts.append((samples*.1,final,final))
    strict=evaluate(pts,radius=.30,min_path=3.0,min_gap_samples=20)
    relaxed=evaluate(pts,radius=.32,min_path=3.0,min_gap_samples=20)
    assert strict['loop_events'] == 0
    assert relaxed['loop_events'] >= 1
