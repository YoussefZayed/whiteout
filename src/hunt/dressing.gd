extends "res://src/hunt/masonry.gd"
## The same copper guardian appears over each threshold. On the walkable
## houses the silhouette stays low so the player can read the next jump.
var roofs=[]
var doors=[]
var hearths=[]
func guardian(p:Vector3,u:Vector3,k:float):
 var n=u.cross(UP)
 var x=u*k
 var y=UP*k
 var z=n*k
 var q=chunk(p)
 cuboid(p,x*.748,y*.846,z*.083,TEAL)
 for d in [-1.,1.]:
  cuboid(p+x*d*.742+z*.054,x*.043,y*.883,z*.08,BRASS)
  cuboid(p+y*d*.839+z*.054,x*.783,y*.043,z*.08,BRASS)
 var at=p+z*.117
 var brow=at+y*.243+z*.051
 var nose=at-y*.447+z*.348
 var chin=at-y*.681+z*.106
 for d in [-1.,1.]:
  var ear=at+x*.683*d+y*.631+z*.097
  var temple=at+x*.56*d-y*.023+z*.074
  var cheek=at+x*.403*d+y*.079+z*.193
  var jaw=at+x*.088*d-y*.434+z*.271
  var bridge=brow-y*.218+z*.182
  q.add(ear,brow,cheek,temple,tone(BRASS,.87))
  q.add(ear,ear-x*.159*d-y*.171,cheek,at+x*.469*d+y*.094,tone(WOOD,.64))
  q.add(brow,cheek,jaw,bridge,tone(BRASS))
  q.add(temple,cheek,jaw,chin,tone(BRASS,.63))
  q.add(jaw,bridge,bridge-x*.005*d,nose,tone(BRASS))
  q.add(jaw,nose,chin,chin+x*.015*d,tone(STEEL))
  var eye=at+x*.115*d+z*.22
  q.add(eye,eye+x*.197*d+y*.073-z*.036,eye+x*.094*d-z*.013-y*.061,eye-y*.071,tone(SEAM))
  beam(temple,chin,.045*k,.033*k,BRASS)
 var mark=at+y*.537+z*.081
 q.add(mark+y*.182,mark+x*.112,mark-y*.194,mark-x*.112,tone(SEAM))

# Actual obstacles, installed before the visual pass in every configuration.
# The spots are handpicked roof corners clear of the narrow landing zones.
func chimneys():
 var points=[
  [[-16.99,4.2,65.1],[17.4,4.7,78.5],[10.4,4.9,46.3],[-48.8,3.51,-19.2],
   [-81.,5.9,-11.4],[-93.1,3.6,23.2],[16.1,3.5,-93.2],[34.,3.3,-81.],
   [-8.5,4.06,-44.7],[44.4,4.14,-12.],[33.4,4.14,30.5],[76.1,4.1,1.]],
  [[20.7,3.9,78.1],[-34.1,4.37,78.4],[19.,3.9,44.],[-34.1,3.2,7.1],
   [-96.1,4.5,41.],[-29.,4.1,-45.],[31.9,3.8,-62.9],[66.2,3.6,-79.4],
   [63.8,3.9,-21.4],[23.2,3.8,-32.]],
  [[-12.1,5.21,80.1],[20.7,5.21,65.1],[-67.,3.3,64.1],[-94.,5.6,-38.1],
   [7.21,6.,-107.1],[96.12,4.7,-22.4],[13.6,5.21,-51.],[-21.,5.21,-40.]]]
 for d in points[world.stage]:
  var p=Vector2(d[0],d[2])
  var h=float(d[1])
  if absf(terrain.surface(p)-h)>.01:continue
  var at=vec(p)+UP*h
  block(p,Vector2(1.14,1.14),h-.26,h+1.34,.0,"vault",STONE)
  if !visuals:continue
  for i in 3:
   var w=1.42-i*.14
   prism(at+UP*(.083+i*.158),Vector3(w,.166,w),TILE if i!=1 else BRASS)
  prism(at+UP*.874,Vector3(1.19,.152,1.19),WOOD)
  prism(at+UP*1.181,Vector3(1.18,.289,1.18),STEEL)
  prism(at+UP*1.307,Vector3(1.33,.084,1.33),BRASS)
  prism(at+UP*1.344,Vector3(1.39,.091,1.39),SNOW)
  prism(at+UP*1.398,Vector3(.89,.012,.89),STEEL)
  for side in 4:
   var a=PI*.5*side
   var u=along(a)
   var port=at+UP*1.142+u.cross(UP)*.589
   for i in range(-2,3):
    prism(port+u*.174*i,Vector3(.073,.146,.051),PAPER,a)
  hearths.append(at+UP*1.41)

func dress_town():
 var before=rng.state
 rng.seed=17922+866*world.stage
 decorating=true
 for row in roofs:eaves(row[0],row[1],row[2],row[3],row[4],row[5])
 for row in doors:threshold(row[0],row[1],row[2],row[3],row[4])
 decorating=false
 if world.stage==0:
  for cord in [[-8.43,4.15,67.,9.68,4.59,69.],[-8.,7.36,46.,9.3,4.89,52.],
   [-47.,3.4,9.4,-48.,3.4,-5.4],[-39.,3.4,9.4,-39.,3.4,-5.4],
   [-7.5,4.,-51.,18.5,6.12,-49.],[32.,4.1,15.3,33.,4.1,1.4],
   [44.,4.1,15.3,43.,4.1,1.4],[-82.,5.84,-9.6,-83.,3.4,12.5]]:
   garland(Vector3(cord[0],cord[1],cord[2]),Vector3(cord[3],cord[4],cord[5]))
 smoke()
 rng.state=before

func threshold(p:Vector3,a:float,h:float,w:float,trim:int):
 var u=along(a)
 var n=u.cross(UP)
 var awning=p+UP*(h+.189)+n*.431
 cuboid(awning,u*(w*.5+.375),UP*.066+n*.026,n*.36-UP*.096,TILE)
 cuboid(awning+UP*.081,u*(w*.5+.412),UP*.041+n*.019,n*.389-UP*.093,SNOW)
 prism(awning+n*.353-UP*.116,Vector3(w+.783,.074,.082),BRASS,a)
 var latch=p+n*.283+UP*(h*.444)
 for d in [-1.,1.]:
  prism(latch+u*d*.187,Vector3(.102,.329,.065),BRASS,a)
  var side=awning+u*d*(w*.5+.133)
  beam(side-n*.197-UP*.452,side+n*.21-UP*.119,.082,.093,trim)
 var hanger=awning-UP*.191+n*.058
 beam(hanger-u*w*.55,hanger+u*w*.55,.059,.059,BRASS)
 # Split fabric curtains with a single emblem across the whole doorway.
 for panel in 4:
  var x=hanger+u*w*(panel*.25-.497)
  var length=minf(.931,h*.283)
  for j in 6:
   var f=j/6.
   var top=x-UP*(f*length+.044)
   var low=top-UP*length/6.
   var width=u*w*.244
   var paint=Color(.31+panel*.167,.154,.96 if trim==TEAL else .27)
   strips.add(top,top+width,low+width,low,paint,f,(j+1.)/6.,true)
 var end=awning+u*(w*.5+.242)+n*.192
 beam(end,end-UP*.42,.039,.037,WOOD)
 paper_lamp(end-UP*.66,.76)

func eaves(mid:Vector3,w:float,l:float,h:float,a:float,trim:int):
 for k in 4:
  var b=a+k*PI*.5
  var u=along(b)
  var n=u.cross(UP)
  var width=w if k%2==0 else l
  var depth=l if k%2==0 else w
  var at=mid+n*depth*.5
  var cap=at+UP*h
  var edge=cap+n*.348
  prism(edge-UP*.106,Vector3(width+.44,.124,.251),TILE,b)
  var count=ceili(width/.81)
  var last=edge-u*(width*.5+.176)
  var foot=at-u*width*.5+n*.224
  var high=foot+UP*.18
  var toe=foot+n*.367-UP*.089
  var wind=rng.randf_range(1.,7.)
  for j in count:
   var r=(j+1.)/count
   var depth0=.06+.081*absf(sin(7.*r+wind))+.04*rng.randf()
   var next=edge+u*(width+.352)*(r-.5)+n*rng.randf_range(-.046,.123)+UP*(depth0-.129)
   var q=chunk(next)
   q.add(last-n*.394+UP*.032,next-n*.394+UP*.032,next+n*.071,last+n*.071,tone(SNOW))
   q.add(last+n*.071,next+n*.071,next+n*.034-UP*depth0,last+n*.034-UP*depth0,tone(SNOW,.91))
   if j%2==1:
    beam(next-UP*.205-n*.262,next-UP*.627-n*.078,.124,.109,trim)
    prism(next-UP*.194,Vector3(.128,.158,.107),BRASS,b)
   if rng.randf()<.49:
    for j0 in rng.randi_range(2,5):
     var base=last.lerp(next,rng.randf())-UP*.093+n*.056
     var dx=u*rng.randf_range(.021,.053)
     var dz=n*rng.randf_range(.033,.097)
     var dp=base-UP*rng.randf_range(.154,.783)
     q.add(base-dx,base+dz,dp+dz*.135,dp-dx*.068,tone(ICICLE))
     q.add(base+dz,base+dx,dp+dx*.078,dp+dz*.135,tone(ICICLE))
   last=next
   var next_foot=at+u*width*(r-.5)+n*.167
   var drift=.084+.17*pow(absf(cos(wind+6.42*r)),2.)+rng.randf_range(.0,.131)
   var foot_cap=next_foot+UP*drift
   var end=next_foot+n*(drift*1.481)+n*rng.randf_range(.032,.33)-UP*.086
   q.add(high,foot_cap,end,toe,tone(SNOW,.88))
   toe=end
   high=foot_cap

func paper_lamp(p:Vector3,k:float):
 var q=chunk(p)
 var hoops=[Vector2(.14,.441),Vector2(.28,.319),Vector2(.325,.118),Vector2(.312,-.219),Vector2(.247,-.379),Vector2(.142,-.426)]
 for i in 8:
  var m0=along(i*PI*.25)*k
  var m1=along((i+1)*PI*.25)*k
  var old=p+m0*.14+UP*.441*k
  var end=p+m1*.14+UP*.441*k
  for j in range(1,hoops.size()):
   var line=p+UP*hoops[j].y*k
   var start=line+m0*hoops[j].x
   var stop=line+m1*hoops[j].x
   q.add(old,end,stop,start,tone(PAPER))
   old=start
   end=stop
 prism(p+UP*.443*k,Vector3(.281,.072,.262)*k,STEEL)
 prism(p-UP*.453*k,Vector3(.292,.082,.283)*k,STEEL)
 prism(p-UP*.641*k,Vector3(.048,.364,.056)*k,RED)
 flares.append([p,k*.69])

func garland(a:Vector3,b:Vector3):
 # Allow a full jump below the lowest lantern, including over a bridge.
 var n=roundi(a.distance_to(b)*.528)
 var sag=clampf(a.distance_to(b)*.041,.36,.91)
 var raise_by=.0
 for j in range(1,n):
  var r=float(j)/n
  var point=a.lerp(b,r)-UP*sin(r*PI)*sag
  var ground=terrain.surface(plane(point),7.61)
  raise_by=maxf(raise_by,ground+4.29-point.y)
 if raise_by>.0:
  for base in [a,b]:
   beam(base-UP*.12,base+UP*(raise_by+.116),.096,.089,WOOD)
   prism(base+UP*(raise_by+.114),Vector3(.142,.116,.149),BRASS)
  a+=UP*raise_by
  b+=UP*raise_by
 var prev=a
 for j in range(1,n+1):
  var r=float(j)/n
  var here=a.lerp(b,r)-UP*sin(r*PI)*sag
  beam(prev,here,.021,.021,WOOD)
  if j<n:paper_lamp(here-UP*.336,.78 if j%2 else .93)
  prev=here

func smoke():
 if hearths.is_empty():return
 var transforms=[]
 var data=[]
 for pos in hearths:
  var offset=rng.randf()
  for j in 13:
   transforms.append(Transform3D(Basis.IDENTITY,pos))
   data.append(Color(j/13.,offset,rng.randf(),rng.randf()))
 var plane_mesh=QuadMesh.new()
 var mat=m.shader("hearth",{"vapour":preload("res://art/mist.png"),"night":float(world.stage==1)})
 mat.render_priority=-11
 plane_mesh.material=mat
 world.atmosphere.append(mat)
 var clouds=m.batch(world,plane_mesh,transforms,false,data)
 clouds.extra_cull_margin=24.
