extends RefCounted
## Build one mesh per town block. Materials use metres along a face so
## engraving, mortar and timber stay at the same scale on any structure.
const STONE=0
const WOOD=1
const RED=2
const BRASS=3
const PLASTER=4
const DECK=5
const WINDOW=6
const SNOW=7
const TILE=8
const SEAM=9
const STEEL=10
const TEAL=11
const LAMP=12
const LAKE_ICE=13
const TERRACE=14
const ICICLE=15
const PAPER=16
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
class Section:
 var pos=PackedVector3Array()
 var norm=PackedVector3Array()
 var uv=PackedVector2Array()
 var dim=PackedVector2Array()
 var dye=PackedColorArray()
 var ids=PackedInt32Array()
 var skyline=PackedInt32Array()
 var street=PackedInt32Array()
 var mass=PackedVector3Array()
 var silhouettes=PackedInt32Array()
 func add(a:Vector3,b:Vector3,c:Vector3,d:Vector3,paint:Color,start=.0,end=1.,cloth=false):
  var n=(d-a).cross(b-a).normalized()
  if n.length_squared()<.5:n=(d-c).cross(b-c).normalized()
  var w=1. if cloth else maxf(.001,a.distance_to(b))
  var h=1. if cloth else maxf(.001,a.distance_to(d))
  var size=Vector2(w,h)
  var base=pos.size()
  pos.append(a)
  pos.append(b)
  pos.append(c)
  pos.append(d)
  uv.append(Vector2(.0,start*h))
  uv.append(Vector2(w,start*h))
  uv.append(Vector2(w,end*h))
  uv.append(Vector2(.0,end*h))
  for j in 4:
   norm.append(n)
   dim.append(size)
   dye.append(paint)
  var pair=PackedInt32Array([base,base+1,base+2,base,base+2,base+3])
  ids.append_array(pair)
  # Each range shares the same vertex buffer. Keep luminous paper,
  # windows and rooflines at a distance and drop the fine metalwork.
  var emissive=roundi(paint.r*16.) in [6,9,12,16]
  if !cloth and (emissive or minf(w,h)>.088 or maxf(w,h)>1.66):
   street.append_array(pair)
   if emissive or minf(w,h)>.192 or maxf(w,h)>4.65:skyline.append_array(pair)
  # A window latch needs its highlights, but rasterizing it in every
  # shadow cascade costs more than its sub-pixel shadow contributes.
  if !cloth and (minf(w,h)>.26 or (minf(w,h)>.115 and maxf(w,h)>2.)):
   base=mass.size()
   mass.append(a)
   mass.append(b)
   mass.append(c)
   mass.append(d)
   silhouettes.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
 func bake(m,world,mat,cloth=false,close=false):
  if pos.is_empty():return
  var lods={}
  if street.size()>0 and street.size()<ids.size():lods[.059]=street
  if skyline.size()>0 and skyline.size()<street.size():lods[.128]=skyline
  var mesh=m.mesh(pos,norm,uv,ids,mat,dye,dim,lods)
  var batch=m.put(world,mesh)
  if cloth:batch.extra_cull_margin=4.8
  batch.visibility_range_end=390. if !cloth else 235.
  if close:
   batch.visibility_range_end=105.
   batch.visibility_range_end_margin=8.
   batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  elif !cloth:
   batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   if !mass.is_empty():
    # Keep the full material and engraving in the view pass. The
    # directional light only needs a tightly packed position stream.
    var streams=[]
    streams.resize(Mesh.ARRAY_MAX)
    streams[Mesh.ARRAY_VERTEX]=mass
    streams[Mesh.ARRAY_INDEX]=silhouettes
    var proxy=ArrayMesh.new()
    proxy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,streams)
    var caster=m.put(world,proxy)
    caster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

var world
var terrain
var m
var visuals=false
var rng=RandomNumberGenerator.new()
var tiles={}
var strips=Section.new()
var details={}
var greens={}
var flares=[]
var decorating=false
var seed=0
func _init(root):
 world=root
 m=root.models
 terrain=root.map
 rng.seed=965+root.stage*89
 visuals=DisplayServer.get_name()!="headless"
func chunk(at:Vector3):
 var tile=Vector2i(floori(at.x/47.),floori(at.z/47.))
 var table=details if decorating else tiles
 if not table.has(tile):table[tile]=Section.new()
 return table[tile]
func tone(mat:int,occlusion=1.)->Color:return Color(mat/16.,occlusion,rng.randf(),1.)
func vec(v:Vector2)->Vector3:return Vector3(v.x,0.,v.y)
func plane(v:Vector3)->Vector2:return Vector2(v.x,v.z)
func along(angle:float)->Vector3:return Vector3(cos(angle),0.,sin(angle))
func basis(angle:float)->Basis:return Basis(UP,-angle)
func block(p:Vector2,size:Vector2,lower:float,upper:float,a:float,kind:String,mat:int,slope=Vector2.ZERO):
 var b=terrain.insert(p,size,lower,upper,a,kind,slope)
 if visuals:
  var x=vec(b.axis)*b.extent.x
  var z=vec(b.axis_z())*b.extent.y
  var bottom=vec(p)+UP*lower
  var top=vec(p)+UP*upper
  var u=x+UP*slope.x*b.extent.x
  var f=z+UP*slope.y*b.extent.y
  faces(chunk(top),[bottom-x-z,bottom+x-z,bottom+x+z,bottom-x+z],[top-u-f,top+u-f,top+u+f,top-u+f],mat)
 return b
func faces(q,lo,hi,mat,shade=1.):
 var col=tone(mat,shade)
 q.add(hi[0],hi[1],hi[2],hi[3],col)
 col.g=shade*.61
 q.add(lo[3],lo[2],lo[1],lo[0],col)
 for k in 4:
  var n=(k+1)%4
  col.g=shade*(.96 if k%2 else .89)
  q.add(hi[n],hi[k],lo[k],lo[n],col)
func prism(p:Vector3,size:Vector3,mat,angle=.0,shade=1.):
 if !visuals:return
 var ax=along(angle)
 cuboid(p,ax*size.x*.5,UP*size.y*.5,ax.cross(UP)*size.z*.5,mat,shade)
func cuboid(p:Vector3,x:Vector3,y:Vector3,z:Vector3,mat:int,shade=1.):
 if !visuals:return
 var lo=p-y
 var hi=p+y
 faces(chunk(p),[lo-x-z,lo+x-z,lo+x+z,lo-x+z],[hi-x-z,hi+x-z,hi+x+z,hi-x+z],mat,shade)
func beam(a:Vector3,b:Vector3,width:float,depth:float,mat:int,shade=1.):
 if !visuals:return
 var y=(b-a)*.5
 var x=UP.cross(y).normalized()
 if x.length_squared()<.8:x=X
 var z=x.cross(y).normalized()
 cuboid((a+b)*.5,x*width*.5,y,z*depth*.5,mat,shade)
func batch(key,t):
 if !visuals:return
 var loc=t.origin
 var span=43. if key.begins_with("thicket") or key=="pebble" else 71.
 if key=="far":span=179.
 if key in ["crag2","crag3","serac2","serac3"]:
  span=110. if loc.y< -10. else 32.
 # Never put a spike at the bottom of an ice channel in the same
 # MultiMesh as a mountain. They have different bounds and shadow costs.
 var tile=Vector3i(floori(loc.x/span),int(span),floori(loc.z/span))
 if !greens.has(tile):greens[tile]={}
 if !greens[tile].has(key):greens[tile][key]=[]
 greens[tile][key].append(t)
func standard(p:Vector3,width:float,h:float,angle:float,style=false):
 if !visuals:return
 var crossbar=along(angle)
 var arm=crossbar*(width*.5+.147)
 beam(p-arm,p+arm,.09,.083,BRASS)
 var col=Color(.0,clampf(h*.169,.0,1.),.98 if style else .14)
 var rows=18
 for j in rows:
  var f=float(j)/rows
  var t=float(j+1)/rows
  var a=p-UP*(h*f+.066)
  var b=p-UP*(h*t+.066)
  var u=crossbar*width*.5
  strips.add(a-u,a+u,b+u,b-u,col,f,t,true)
func line_of_flags(a:Vector3,b:Vector3,sag:float=1.):
 if !visuals:return
 var theta=plane(b-a).angle()
 var n=maxi(3,roundi(a.distance_to(b)*.86))
 var prev=a
 for j in range(1,n+1):
  var u=float(j)/n
  var p=a.lerp(b,u)-UP*sin(u*PI)*sag
  beam(prev,p,.02,.02,WOOD)
  if j<n:standard(p,.46,.85+.29*cos(j*1.76),theta,j%3==2)
  prev=p
func bell(p:Vector3,size:float=1.):
 if !visuals:return
 var k=size
 prism(p,Vector3(.36,.71,.36)*k,LAMP)
 for d in [-1.,1.]:
  prism(p+UP*.374*d*k,Vector3(.49,.095,.49)*k,STEEL)
  prism(p+UP*.307*d*k,Vector3(.398,.04,.398)*k,BRASS)
  for j in [-1.,1.]:prism(p+Vector3(.18*d,0,.18*j)*k,Vector3(.035,.84,.035)*k,WOOD)
 prism(p+UP*.461*k,Vector3(.476,.104,.476)*k,SNOW)
 prism(p-UP*.584*k,Vector3(.068,.405,.068)*k,RED)
 flares.append([p,k])
func tree(at:Vector2,size:float,solid=true):
 if solid:terrain.insert(at,Vector2(.51,.51)*size,-.5,9.6*size,.0,"tree")
 if !visuals:return
 var site=vec(at)-UP*.24
 var k=rng.randi_range(0,3)
 var t=Transform3D(basis(rng.randf_range(-PI,PI)).scaled(Vector3.ONE*size),site)
 batch("pine"+str(k),t)
 batch("log",t.translated_local(UP*4.32))
 if size>1.3:batch("cedar"+str(k%3),t)
 for j in 3:
  var dir=along(j*2.1)
  var rock=Vector3(.46,.28,.41)*size*rng.randf_range(.63,1.)
  batch("pebble",Transform3D(basis(j*1.24).scaled(rock),site+dir*.4*size+UP*.14))
func roof(p:Vector3,w:float,l:float,h:float,a:float,steep:float=1.):
 # Layered flared eaves with separate copper and snow profiles.
 if !visuals:return
 var x=along(a)*w*.5
 var z=x.normalized().cross(UP)*l*.5
 var q=chunk(p)
 for side in 4:
  var ext=[-x-z,x-z,x+z,-x+z]
  var v0=ext[side]
  var v1=ext[(side+1)%4]
  var peak=p+UP*h
  var steps=8
  var last_snow=tone(SNOW)
  for j in steps:
   var u=float(j)/steps
   var v=float(j+1)/steps
   var A=p+v0.lerp(v1,u)
   var B=p+v0.lerp(v1,v)
   A+=UP*pow(absf(2.*u-1.),3.6)*.59*steep
   B+=UP*pow(absf(2.*v-1.),3.6)*.59*steep
   var C=peak+(B-p)*.19
   var D=peak+(A-p)*.19
   var E=A.lerp(D,.43)-UP*.27*steep
   var F=B.lerp(C,.43)-UP*.27*steep
   var thick=UP*.24
   q.add(A,B,F,E,last_snow)
   q.add(E,F,C,D,last_snow)
   q.add(A-thick,B-thick,B,A,tone(TILE))
   q.add(E-thick,F-thick,B-thick,A-thick,tone(WOOD,.44))
   q.add(D-thick,C-thick,F-thick,E-thick,tone(TILE,.71))
   beam(A-UP*.17,B-UP*.17,.084,.089,BRASS)
   if j%2==0:
    beam(A,E,.09,.07,TILE)
    beam(E,D,.081,.07,TILE)
    beam(A-UP*.31,E-UP*.38,.122,.14,RED)
   if j==0:
    beam(A+UP*.11,E,.148,.191,BRASS)
    beam(A+UP*.1,A+UP*(.89*steep)+v0.normalized()*.51,.14,.123,BRASS)
    if w>5.8:bell(A-UP*.79,.72)
 prism(p+UP*(h-.02),Vector3(w*.23,.31,l*.23),SNOW,a)
func tower(p:Vector2,k:float,a:float,levels=3,solid=true):
 var span=k*5.2
 if solid:block(p,Vector2.ONE*span,-1.,levels*4.67*k,a,"tower",STONE)
 if !visuals:return
 var o=vec(p)
 var mat=RED if rng.randf()<.62 else TEAL
 for j in levels:
  var h=j*4.68*k
  var width=span*(1.-float(j)*.081)
  var mid=o+UP*h
  prism(mid+UP*2.1*k,Vector3(width,4.56*k,width),PLASTER if j else STONE,a)
  for d in 4:
   var b=a+d*PI*.5
   var right=along(b)
   var center=mid+right.cross(UP)*width*.501
   prism(center+UP*2.139*k,Vector3(width*.84,1.61*k,.08),WINDOW,b)
   for n in range(-2,3):
    prism(center+right*(n*width*.233)+UP*1.83*k,Vector3(.206*k,3.73*k,.271*k),mat,b)
   for hh in [1.28,3.11,3.47]:
    prism(center+UP*hh*k,Vector3(width*1.14,.177*k,.32*k),WOOD if hh<3.4 else BRASS,b)
  roof(mid+UP*3.63*k,width*1.57,width*1.57,2.04*k,a,k)
 var finial=o+UP*k*(levels*4.68+.7)
 prism(finial+UP*k*1.36,Vector3(.19,3.36,.19)*k,BRASS,a)
 for j in 7:
  var width=(.89-j*.091)*k
  prism(finial+UP*k*j*.318,Vector3(width,.128*k,width),TILE if j%2==0 else BRASS,a+.48*j)
func finish():
 if !visuals:return
 var mat=m.shader("citadel",{"grain":m.grain})
 world.facades=mat
 for q in tiles.values():q.bake(m,world,mat)
 tiles.clear()
 for q in details.values():q.bake(m,world,mat,false,true)
 details.clear()
 world.banner=m.shader("standard",{"fabric":m.grain})
 strips.bake(m,world,world.banner,true)
 for set in greens.values():
  for key in set:
   var distant=key=="far"
   var twig=key.begins_with("thicket")
   var ridge_line=key in ["crag2","crag3","serac2","serac3"] and set[key][0].origin.y< -10.
   var channel=!ridge_line and key in ["serac2","serac3"]
   var group=m.batch(world,key,set[key],!distant and !ridge_line and !twig and key!="pebble")
   group.visibility_range_end=545. if distant else 278. if key.begins_with("pine") else 402.
   if channel:
    group.visibility_range_end=81.
    group.visibility_range_end_margin=6.
   elif twig or key=="pebble":
    group.visibility_range_end=77. if twig else 99.
    group.visibility_range_end_margin=7.
 greens.clear()
 if !flares.is_empty():
  var shapes=[]
  var colors=[]
  for dot in flares:
   shapes.append(Transform3D(Basis(),dot[0]))
   colors.append(Color(dot[1],rng.randf(),.0,1.))
  var light=QuadMesh.new()
  light.material=m.shader("halo")
  var cluster=m.batch(world,light,shapes,false,colors)
  cluster.extra_cull_margin=4.
