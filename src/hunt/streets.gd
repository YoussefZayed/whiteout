extends RefCounted
## Bake snow accumulation, ambient shade, lantern spill and street wear
## onto the one-metre ground grid. No lights, decals or physics per stone.
const WAYS=[
 [[0,103,0,63,0,7,-7,-1,-33,1,-59,1,-84,2,-109,2],
  [-3,5,18,7,53,8,78,8],[0,10,-3,-4,6,-28,8,-55],
  [-85,2,-66,-31,-53,-42,-31,-61,-20,-83,1,-86],
  [8,-86,33,-85,41,-62,57,-40,69,-24,83,-17],
  [-84,2,-70,23,-43,45,-12,39,0,44,31,43,61,35,83,34],
  [-43,44,-54,72,-72,73],[-24,9,-32,-9,-32,-33]],
 [[-6,117,-6,63,-6,42,-4,30,0,22],
  [-92,60,-74,53,-58,35,-28,33,0,33,19,36,50,40,74,42,92,42],
  [-94,18,-92,-12,-73,-33,-51,-41,-51,-63,-51,-82,-43,-89,-20,-86,29,-86,51,-85],
  [-51,-82,-30,-71,-7,-49,-4,-17],[59,-73,84,-74,93,-62,92,-19,92,43,99,68],
  [-31,63,-20,46,13,31,38,10,61,5,78,25,92,43],[-71,4,-36,-3,-6,1,27,3,42,-18,52,-46]],
 [[0,111,0,65,1,33],[0,68,41,61,64,62,81,50,97,41,109,13,91,-4],
  [-61,38,-62,19,-77,0,-87,-15,-86,-36],[-82,-66,-69,-88,-44,-87,-11,-67,0,-61,0,-39],
  [0,-76,33,-68,54,-45,69,-29],[90,-8,91,28,64,45,64,61],
  [-80,1,-36,1,-25,-3],[-51,56,-27,58,0,61],[40,2,55,-6,65,-24],
  [-29,-4,-35,-21,-35,-43,-61,-44],[-11,-44,17,-35,39,-27,52,-26]]]
var edge:int
var w:int
var shelter=PackedFloat32Array()
var powder=PackedFloat32Array()
var wear=PackedFloat32Array()
var track=PackedFloat32Array()
var amber=PackedFloat32Array()

func _init(terrain,stage,lamps):
 edge=int(terrain.radius)
 w=edge*2+1
 shelter.resize(w*w)
 powder.resize(w*w)
 wear.resize(w*w)
 track.resize(w*w)
 amber.resize(w*w)
 for shape in terrain.shapes:
  if shape.bottom>.19 or shape.top<.69:continue
  if shape.kind in ["ramp","bridge"]:continue
  foundation(shape)
 for lamp in lamps:light(lamp[0],lamp[1])
 for way in WAYS[stage]:
  for j in range(2,way.size(),2):
   path(Vector2(way[j-2],way[j-1]),Vector2(way[j],way[j+1]))

func foundation(shape):
 var p:Vector2=shape.center
 var a:Vector2=shape.axis
 var box:Vector2=shape.extent
 var breadth=a.abs()*box.x+shape.axis_z().abs()*box.y
 var margin=Vector2.ONE*4.7
 var lo=(p-breadth-margin).floor()
 var hi=(p+breadth+margin).ceil()
 var mass=smoothstep(.0,5.2,shape.top)
 var base=.47 if shape.kind=="vault" else 1.
 for z in range(maxi(-edge,int(lo.y)),mini(edge,int(hi.y))+1):
  var id=(z+edge)*w+edge
  for x in range(maxi(-edge,int(lo.x)),mini(edge,int(hi.x))+1):
   var d=Vector2(x,z)-p
   var diff=Vector2(absf(d.dot(a)),absf(a.cross(d)))-box
   var r=diff.max(Vector2.ZERO).length()
   var i=id+x
   var ao=(1.-smoothstep(-.21,1.41,r))*.51+mass*(1.-smoothstep(-.77,4.71,r))*.48
   var pack=(1.-smoothstep(-.21,2.38,r))*(.48+.52*mass)
   shelter[i]=maxf(shelter[i],ao)
   powder[i]=maxf(powder[i],pack*base)

func light(p:Vector3,size:float):
 if p.y>6.1:return
 var x0=roundi(p.x)
 var y0=roundi(p.z)
 var power=size*minf(1.,6./(p.y*p.y+.5))
 for z in range(maxi(-edge,y0-4),mini(edge,y0+4)+1):
  for x in range(maxi(-edge,x0-4),mini(edge,x0+4)+1):
   var r=(p.x-x)*(p.x-x)+(p.z-z)*(p.z-z)
   var i=(z+edge)*w+edge+x
   amber[i]=minf(1.,amber[i]+power*(1.-smoothstep(.0,18.,r))/(1.+r*.33))

func path(from:Vector2,to:Vector2):
 var axis=(to-from).normalized()
 var length=to.distance_to(from)
 var margin=Vector2.ONE*5.
 var lo=(from.min(to)-margin).floor()
 var hi=(from.max(to)+margin).ceil()
 for z in range(maxi(-edge,int(lo.y)),mini(edge,int(hi.y))+1):
  var id=(z+edge)*w+edge
  for x in range(maxi(-edge,int(lo.x)),mini(edge,int(hi.x))+1):
   var p=Vector2(x,z)
   var v=p-from
   var l=clampf(v.dot(axis),.0,length)
   var bend=sin(l*PI/length)*sin(l*.118+.3*from.x)*.83
   var dist=(v-axis*l-axis.orthogonal()*bend).length()
   var i=id+x
   wear[i]=maxf(wear[i],1.-smoothstep(1.16,4.47,dist))
   track[i]=maxf(track[i],1.-smoothstep(.13,1.31,absf(dist-1.11)))

func paint(i:int)->Color:
 return Color(shelter[i],wear[i],amber[i],track[i])

func depth(i:int,noise:float)->float:
 return (.114+.17*noise)*powder[i]+noise*.107-wear[i]*.016-.027
