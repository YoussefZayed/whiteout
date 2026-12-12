extends RefCounted
## Oriented spans with sloping tops. Architecture, traversal and sight lines
## all use this shape, including the free space beneath raised walkways.
const CELL=12.
class Span:
 var center:Vector2
 var extent:Vector2
 var axis:Vector2
 var top:float
 var bottom:float
 var slope:Vector2
 var kind:String
 var enabled=true
 var mark=-1
 var id=0
 func local(p:Vector2)->Vector2:
  var d=p-center
  return Vector2(d.dot(axis),axis.cross(d))
 func axis_z()->Vector2:return Vector2(-axis.y,axis.x)
 func direction(q:Vector2)->Vector2:return axis*q.x+axis_z()*q.y
 func world(q:Vector2)->Vector2:return center+direction(q)
 func height(q:Vector2)->float:
  return top+slope.dot(q.clamp(-extent,extent))
 func at(q:Vector2,h:float)->Vector3:
  var p=world(q)
  return Vector3(p.x,h,p.y)
 func contains(q:Vector2,skin:float=.0)->bool:
  return absf(q.x)<extent.x+skin and absf(q.y)<extent.y+skin
 func normal_and_depth(q:Vector2,r:float)->Vector3:
  # A circular footprint lets a glancing run flow around an outside corner.
  var outside=q-q.clamp(-extent,extent)
  var length=outside.length()
  if length>r:return Vector3.ZERO
  var diff=q.abs()-extent
  var n:Vector2
  if length>.00001:n=direction(outside/length)
  elif diff.x>diff.y:
   n=axis*(1. if q.x>=0. else -1.)
   length=diff.x
  else:
   n=axis_z()*(1. if q.y>=0. else -1.)
   length=diff.y
  return Vector3(n.x,n.y,r-length)
 func intersect(a:Vector3,b:Vector3)->float:
  # Slab intersection on a finite segment. The top plane can be tilted.
  var p=local(Vector2(a.x,a.z))
  var v=local(Vector2(b.x,b.z))-p
  var t0=.0
  var t1=1.
  for i in 2:
   if absf(v[i])<.00001:
    if absf(p[i])>extent[i]:return INF
   else:
    var u=(-extent[i]-p[i])/v[i]
    var w=(extent[i]-p[i])/v[i]
    t0=maxf(t0,minf(u,w))
    t1=minf(t1,maxf(u,w))
    if t0>t1:return INF
  var fall=b.y-a.y
  if fall>.00001:t0=maxf(t0,(bottom-a.y)/fall)
  elif fall<-.00001:t1=minf(t1,(bottom-a.y)/fall)
  elif a.y<bottom:return INF
  var rise=fall-slope.dot(v)
  var gap=top+slope.dot(p)-a.y
  if rise>.00001:t1=minf(t1,gap/rise)
  elif rise<-.00001:t0=maxf(t0,gap/rise)
  elif gap<0.:return INF
  return t0 if t0<=t1 else INF

var shapes=[]
var cells={}
var voids=[]
var radius=165.
var query_id=0
var empty=[]
func grid(p:Vector2)->Vector2i:return Vector2i((p/CELL).floor())
func near(p:Vector2)->Array:return cells.get(grid(p),empty)
func insert(p:Vector2,size:Vector2,bottom:float,top:float,angle:float,kind:String,slope=Vector2.ZERO):
 var body=Span.new()
 body.id=shapes.size()
 body.center=p
 body.extent=size*.5
 body.axis=Vector2.RIGHT.rotated(angle)
 body.bottom=bottom
 body.top=top
 body.kind=kind
 body.slope=slope
 shapes.append(body)
 var broad=body.axis.abs()*body.extent.x+body.axis_z().abs()*body.extent.y+Vector2.ONE*2.
 var low=grid(p-broad)
 var high=grid(p+broad)
 for ix in range(low.x,high.x+1):
  for iz in range(low.y,high.y+1):
   var key=Vector2i(ix,iz)
   if !cells.has(key):cells[key]=[]
   cells[key].append(body)
 return body

func ground_at(p:Vector2)->float:
 if maxf(absf(p.x),absf(p.y))>radius:return -32.
 for pit in voids:
  if pit.has_point(p):return -32.
 return 0.

func surface(p:Vector2,ceiling:float=INF)->float:
 var best=ground_at(p)
 for block in near(p):
  if not block.enabled:continue
  var q=block.local(p)
  if block.contains(q,.001):
   var h=block.height(q)
   if h<=ceiling and h>best:best=h
 return best

func ceiling_at(p:Vector2,y:float,skin:float=.27)->float:
 var best=INF
 for b in near(p):
  if b.enabled and b.bottom>y+.01 and b.bottom<best and b.contains(b.local(p),skin):
   best=b.bottom
 return best

func ray(a:Vector3,b:Vector3,ignore=null)->float:
 var p=Vector2(a.x,a.z)
 var v=Vector2(b.x-a.x,b.z-a.z)
 var steps=maxi(1,ceili(maxf(absf(v.x),absf(v.y))/CELL))
 var first=INF
 query_id+=1
 # Supercover the segment by visiting the rectangle of each short piece.
 var last=grid(p)
 for i in steps:
  var next=grid(p+v*((i+1.)/steps))
  for ix in range(mini(last.x,next.x),maxi(last.x,next.x)+1):
   for iz in range(mini(last.y,next.y),maxi(last.y,next.y)+1):
    for shape in cells.get(Vector2i(ix,iz),empty):
     if shape==ignore or !shape.enabled or shape.mark==query_id:continue
     shape.mark=query_id
     first=minf(first,shape.intersect(a,b))
  last=next
  if first<float(i+1)/steps:break
 if b.y<.0 and a.y>=.0:
  var t=a.y/(a.y-b.y)
  if ground_at(p+v*t)>=0.:first=minf(first,t)
 return first
