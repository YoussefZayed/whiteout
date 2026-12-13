extends RefCounted
## A short arc ends with paws on the selected surface. Check the whole
## corridor, including lintels, before committing to a pull. The sight line
## to a bell alone is insufficient when crossing from a different elevation.
const RADIUS=.371
const HEIGHT=1.315
var first=Vector3.ZERO
var last=Vector3.ZERO
var dir=Vector2.ZERO
var length=.0
var span=.0
var elapsed=.0

func _init(start:Vector3,landing:Vector3):
 first=start
 last=landing
 var d=landing-start
 dir=Vector2(d.x,d.z).normalized()
 length=d.length()
 span=clampf(length/59.,.212,.49)

func at(t:float)->Vector3:
 var u=clampf(t,.0,1.)
 var p=first.lerp(last,u)
 var rise=last.y-first.y
 var climb=1.-pow(1.-u,4.) if rise>.0 else pow(u,3.)
 p.y=first.y+rise*climb+sin(u*PI)*minf(1.19,.071*length)
 return p

func clear(map)->bool:
 if length<5.4 or length>29. or dir.length_squared()<.89:return false
 var n=ceili(length/.344)
 for i in range(1,n+1):
  var feet=at(float(i)/n)
  var point=Vector2(feet.x,feet.z)
  if feet.y+.03<map.ground_at(point):return false
  for shape in map.near(point):
   if !shape.enabled or feet.y+HEIGHT<shape.bottom:continue
   var q=shape.local(point)
   if shape.contains(q,RADIUS) and shape.height(q)>feet.y+.018:return false
 var floor_y=map.surface(Vector2(last.x,last.z),last.y+.06)
 return absf(floor_y-last.y)<.061
