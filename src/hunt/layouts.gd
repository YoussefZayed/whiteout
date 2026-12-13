extends "res://src/hunt/landmarks.gd"
const NAMES=["Lantern Pass","Glass Harbor","The Sky Keep"]
const REGION=["THE HIGH VILLAGE","THE FROZEN LAKE","THE STORM CITADEL"]
const PAR=[54.,69.,88.]
const SPAWNS=[Vector3(0,0,91),Vector3(-6,0,105),Vector3(0,0,102)]
const EXITS=[Vector3(0,0,-5),Vector3(0,3.2,3),Vector3(0,4.8,0)]
const SCOUTS=[
 [Vector3(-84,0,2),Vector3(8,3.5,-86),Vector3(83,4.1,8)],
 [Vector3(-92,4.5,33),Vector3(-51,0,-81),Vector3(59,3.6,-73),Vector3(92,0,42)],
 [Vector3(-61,3.3,57),Vector3(-87,5.6,-44),Vector3(0,6.,-101),Vector3(89,4.7,-28),Vector3(64,0,62)]]
const PLACE_NAMES=[
 ["Pine court","Bell roof","East watch"],
 ["Cedar quay","Blue cove","Ice house","The landing"],
 ["West court","Watchtower","High altar","East hall","The low gate"]]
const GUARDS=[
 [[0,4,49],[-25,4,26],[27,5,16],[-58,4,3],[-86,4,-11],[-36,6,-48],[6,8,-67],[28,5,-83],[66,7,-26],[68,8,11],[89,7,34],[32,4,58]],
 [[-6,4,66],[-24,6,51],[-58,5,41],[-74,9,27],[-72,6,-26],[-40,6,-56],[-16,4,-82],[44,8,-62],[68,8,-45],[89,6,6],[72,4,39],[49,6,67],[3,8,-15],[23,4,27]],
 [[0,6,60],[-41,9,52],[43,6,59],[-71,8,25],[-72,10,-31],[-47,8,-78],[1,12,-82],[23,7,-71],[61,8,-44],[74,9,-22],[84,6,28],[64,6,45],[39,7,4],[-25,10,-16],[2,8,28]]]
const BARRIERS=[
 [[0,48,0,8],[-53,2,90,8],[8,-53,0,9],[56,8,90,10]],
 [[-6,72,0,7],[-52,33,90,10],[-51,-61,0,6],[38,-73,90,8],[91,25,0,9],[22,3,90,7]],
 [[0,65,0,9],[-61,35,0,8],[-60,-44,90,10],[0,-71,0,10],[67,-28,90,8],[63,37,0,7]]]
# Coordinates give the landing plane under each bell and the axis of its yoke.
const CHIMES=[
 [],
 [[-6,0,46,0],[-30,4.37,66,0],[14,3.9,70,90],[-87,4.5,27,0],
  [-24,4.1,-34,0],[-58,0,-32,0],[28,3.8,-53,0],[55,3.6,-68,45],
  [60,3.9,-14,90],[64,0,39,90],[-5,3.2,7,0]],
 [[-17,5.21,77,0],[-56,3.3,62,90],[-69,0,13,0],[-45,5.21,-17,90],
  [-81,5.6,-39,90],[17,5.21,-67,0],[0,6.,-95,0],[16,5.21,-39,0],
  [83,4.7,-32,90],[43,5.21,17,90],[83,0,53,45],[0,4.8,11,0]]]
const Q=PI*.5
func build():
 terrain.radius=[125.,136.,139.][world.stage]
 seed=world.stage
 match world.stage:
  0:village()
  1:harbor()
  2:keep()
 for station in CHIMES[world.stage]:
  yoke(Vector3(station[0],station[1],station[2]),deg_to_rad(station[3]))
 for j in SCOUTS[world.stage]:
  shrine(plane(j),j.y,.0)
 chimneys()
 perimeter()
 if visuals:
  dress_town()
  bake_valley()
  finish()
func village():
 # The path from the western roof, southern arcade and bell tower
 # intersects in the open court. The hunt has no fixed visiting order.
 gate(Vector2(0,86),10.3)
 rail(Vector2(0,70),8.8)
 gate(Vector2(0,56),11.44,0.,0.,true)
 house(Vector2(-13.5,72),10.,18.,4.2)
 house(Vector2(14.3,74),9.,18.,4.7,0.,TEAL)
 house(Vector2(-16,49),15.,18.,7.4)
 house(Vector2(16,51),14.,14.,4.9,0.,TEAL)
 pass_roofs()
 incline(Vector2(16.,32.),5.43,24.,0.,4.9,PI)
 tower(Vector2(-16,46),.97,.0,3)
 tower(Vector2(27,58),1.03,.0,2)
 line_of_flags(Vector3(-10,5.,77),Vector3(11,5.64,73),.97)
 line_of_flags(Vector3(-10,7.84,43),Vector3(12,5.2,46),1.16)
 ridge(Vector2(-6.6,31.),23.,5.2)
 lintel(Vector2(0,25),8.06)
 incline(Vector2(6.8,34.5),4.3,19.,0.,3.85)
 bridge(Vector2(6.8,18.),4.3,14.,3.85)
 house(Vector2(12.,5.4),16.,11.2,3.85,0.,TEAL)
 # Across the centre: the return shrine and four radial paths.
 gate(Vector2(0.,-5),9.5,-.78,0.,true)
 gate(Vector2(-18.,.5),10.4,Q)
 tower(Vector2(-16.,-14.),1.17,.21,4)
 courtyard(Vector2(16.,-13.),4.8)
 tree(Vector2(9.,14.),.96)
 tree(Vector2(-13.,10.),1.37)
 tree(Vector2(3.,-18.),.87)
 # The western grove is ground level and has no mandatory jump.
 rail(Vector2(-34,1),9.,Q)
 house(Vector2(-42.,16.),21.,13.,3.51,.0,TEAL)
 incline(Vector2(-22.,16.),5.9,19.,0.,3.51,Q*-1.)
 bridge(Vector2(-43.,2.),5.36,15.,3.51)
 house(Vector2(-42.,-14.),16.,17.,3.51)
 incline(Vector2(-42.,-32.),6.13,19.,0.,3.51,PI)
 ridge(Vector2(-61.,-4.91),30.,4.9,Q)
 gate(Vector2(-70.,2.),9.,Q)
 guide_posts(Vector2(-69.,-9.),Vector2(-74.,14.))
 tower(Vector2(-105.,2.),1.4,0.,4)
 house(Vector2(-87.,19.),18.,13.,3.6,.0,TEAL)
 house(Vector2(-88.,-15.),17.,11.,5.9)
 courtyard(Vector2(-97.,-6.),4.67)
 courtyard(Vector2(-75.,-24.),5.64)
 courtyard(Vector2(-67.,30.),6.3)
 tree(Vector2(-28.,-6.),1.25)
 tree(Vector2(-74.,12.),1.17)
 # The northern bell house. Two long ramps plus a lower roof at the east.
 incline(Vector2(8.,-66.),6.5,20.,0.,3.5)
 house(Vector2(8.,-86.),24.,20.,3.5)
 incline(Vector2(-14.,-86.),6.2,20.,0.,3.5,Q)
 house(Vector2(29.,-85.),14.,16.,3.3,.0,TEAL)
 bridge(Vector2(21.,-86.),7.24,2.,3.37,Q)
 incline(Vector2(29.,-66.),5.,22.,.0,3.3)
 tower(Vector2(8.,-109.),1.64,.0,4)
 gate(Vector2(7.,-39.),11.)
 ridge(Vector2(.7,-51.),25.,5.83)
 rail(Vector2(9,-29),8.81)
 house(Vector2(25,-40),13.,21.,6.18)
 house(Vector2(-14,-49),17.,23.,4.06,.0,TEAL)
 standard(Vector3(-4.86,6.13,-56.),1.68,4.,.0)
 line_of_flags(Vector3(-6.,6.,-43.),Vector3(19.,6.7,-42.),1.5)
 courtyard(Vector2(-30.,-77.),6.12)
 # East watch. A fast archway and three independent approaches.
 lintel(Vector2(36.,8.),10.1,Q)
 house(Vector2(38.,-7.),17.,16.,4.14)
 house(Vector2(39.,24.),19.,18.,4.14,.0,TEAL)
 bridge(Vector2(43.,8.),5.07,14.,4.14)
 incline(Vector2(39.,43.),5.5,20.,0.,4.14)
 incline(Vector2(39.,-25.),6.,20.,0.,4.14,PI)
 house(Vector2(83.,8.),22.,23.,4.1,.0,TEAL)
 incline(Vector2(62.,8.),7.2,20.,0.,4.1,Q)
 incline(Vector2(83.,-14.),6.24,21.,0.,4.1,PI)
 incline(Vector2(83.,30.),6.31,21.,0.,4.1)
 tower(Vector2(106.,8.),1.42,.0,3)
 gate(Vector2(59.,-18.),9.12,Q)
 courtyard(Vector2(64.,26.),5.9)
 guide_posts(Vector2(70.,-5.),Vector2(69.,20.))
 # Diagonal shortcuts through the forest connect neighboring sanctuaries.
 for d in [-1.,1.]:
  courtyard(Vector2(d*48.,-56.),6.8)
  tree(Vector2(d*51.,-33.),1.2)
  tree(Vector2(d*67.,-53.),1.4)
  tree(Vector2(d*56.,-69.),1.18)
  gate(Vector2(d*54.,-41.),12.,-.78*d)
  rail(Vector2(d*67.,-32.),9.,-.77*d)
  tower(Vector2(d*83.,-77.),1.54,.18*d,3)
  house(Vector2(d*43.,72.),13.,22.,4.72,.0,TEAL if d==1 else RED)
  courtyard(Vector2(d*57.,55.),7.)
  courtyard(Vector2(d*31.,89.),5.7)
  guide_posts(Vector2(23.*d,51.),Vector2(42.*d,44.))
  gate(Vector2(d*63.,72.),11.,Q)
  ridge(Vector2(d*31.,61.),21.,4.8,-d*.25)
  tree(Vector2(5.8*d,80.),1.18)
  tree(Vector2(5.98*d,64.),.91)
  tree(Vector2(19.22*d,33.46),1.24)
  tree(Vector2(26.7*d,18.),.97)
  tree(Vector2(33.3*d,-67.),1.35)
  tree(Vector2(15.7*d,-55.),.79)
func harbor():
 harbor_roofs()
 skiff(Vector2(-17.91,85.7),.33,RED)
 skiff(Vector2(5.39,87.43),-.48,TEAL)
 skiff(Vector2(-57.,9.),-.723,TEAL)
 skiff(Vector2(6.1,-61.),.823,RED)
 skiff(Vector2(98.,15.47),.39,TEAL)
 skiff(Vector2(79.,-52.),-.52,RED,false)
 skiff(Vector2(-43.,-10.5),1.39,RED,false)
 # Ice channels divide the settlement. A fast hop, wall kick, dash,
 # detour over a roof or the intact dock are all valid crossings.
 gate(Vector2(-6.,101.),11.7)
 rail(Vector2(-6,86),10.)
 gate(Vector2(-6.,62.),10.4,.0,.0,true)
 terrain.voids=[Rect2(-57,50,80,7),Rect2(-75,-27,67,7),Rect2(12,-46,53,9),Rect2(51,13,8,48),Rect2(-69,17,8,27)]
 ridge(Vector2(-12.5,54.),29.,6.2)
 ridge(Vector2(-51.,-24.),31.,4.9)
 ridge(Vector2(52.,-42.),29.,6.83)
 ridge(Vector2(51.,35.),24.,5.9,Q)
 ridge(Vector2(-65.,38.),28.,6.55,Q)
 house(Vector2(14.,73.),17.,15.,3.9,0.,TEAL)
 house(Vector2(12.,39.),21.,16.,3.9)
 bridge(Vector2(13.,56.25),5.4,18.5,3.9)
 incline(Vector2(14.,91.),6.,21.,0.,3.9)
 incline(Vector2(12.,21.),6.,20.,0.,3.9,PI)
 house(Vector2(-30.,73.),12.,21.,4.37)
 tower(Vector2(-37.,84.),1.37,-.26,3)
 for d in [-1.,1.]:
  tree(Vector2(-6.+d*16.1,80.),1.12)
  tree(Vector2(36.*d,62.),1.21)
  tower(Vector2(d*93.,-94.),1.66,.15*d,4)
  courtyard(Vector2(d*73.,-62.),6.)
  gate(Vector2(d*45.,13.),11.,.56*d)
 house(Vector2(0.,3.),21.,19.,3.2,0.,TEAL)
 incline(Vector2(.0,22.5),5.93,20.,.0,3.2)
 incline(Vector2(.0,-16.),5.93,19.,.0,3.2,PI)
 incline(Vector2(18.5,3.),6.54,16.,.0,3.2,-Q)
 gate(Vector2(.0,3.),10.,.0,3.2)
 house(Vector2(-28.,11.),14.,12.,3.2)
 bridge(Vector2(-15.75,9.),5.,10.5,3.2,Q)
 incline(Vector2(-28.,26.),5.5,18.,0.,3.2)
 house(Vector2(-92.,33.),19.,21.,4.5,0.,TEAL)
 incline(Vector2(-70.,33.),7.8,25.,0.,4.5,-Q)
 incline(Vector2(-92.,54.),6.6,21.,0.,4.5)
 incline(Vector2(-92.,12.),5.8,21.,0.,4.5,PI)
 tower(Vector2(-111.,34.),1.41,.0,3)
 lintel(Vector2(-44.,33.),10.,Q)
 guide_posts(Vector2(-80.,4.),Vector2(-102.,-.7))
 courtyard(Vector2(-81.,-24.),7.)
 house(Vector2(-24.,-40.),15.,16.,4.1)
 bridge(Vector2(-24.,-23.),5.,18.,4.1)
 house(Vector2(-24.,-7.),14.,14.,4.1)
 incline(Vector2(-24.,-58.),5.,20.,0.,4.1,PI)
 rail(Vector2(-51.,-41.),10.)
 gate(Vector2(-51.,-69.),9.)
 tower(Vector2(-53.,-106.),1.22,.06,4)
 gate(Vector2(-19.,-77.),10.,Q)
 courtyard(Vector2(2.,-69.),6.4)
 tower(Vector2(2.,-92.),1.83,.0,4)
 rail(Vector2(5.,-84.),11.,Q)
 house(Vector2(59.,-73.),22.,19.,3.6)
 incline(Vector2(59.,-53.),6.3,21.,.0,3.6)
 incline(Vector2(39.,-73.),6.4,18.,.0,3.6,Q)
 incline(Vector2(79.,-73.),6.4,18.,.0,3.6,-Q)
 house(Vector2(60.,-16.),12.,15.,3.9,0.,TEAL)
 tower(Vector2(73.,-19.),1.3,.24,3)
 house(Vector2(28.,-28.),18.,14.,3.8)
 house(Vector2(28.,-58.),16.,14.,3.8,0.,TEAL)
 bridge(Vector2(28.,-43.),6.,16.,3.8)
 incline(Vector2(28.,-11.),5.,20.,.0,3.8)
 incline(Vector2(23.,-75.),5.,20.,.0,3.8,PI)
 gate(Vector2(92.,3.),9.5,-.77)
 tower(Vector2(110.,39.),1.36,.0,3)
 rail(Vector2(92.,-21.),9.)
 courtyard(Vector2(101.,-54.),6.7)
 courtyard(Vector2(80.,62.),5.7)
 gate(Vector2(74.,42.),10.,Q)
 tower(Vector2(43.,77.),.92,-.27,3)
 guide_posts(Vector2(55.,73.),Vector2(70.,50.))
 for i in 9:
  var p=Vector2(-68.+i*17.,-106.+9.*cos(i*4.72))
  if absf(p.x)>34.:tree(p,.98+.29*sin(i))
func keep():
 keep_roofs()
 for side in [-1.,1.]:
  sentinel(Vector2(side*8.61,88.9),PI+side*.31,4.83)
  sentinel(Vector2(side*16.94,-114.),PI+side*.38,5.26)
 # A four-way rooftop junction looks down onto a ring of exterior
 # courtyards. The final fight can be approached along any spoke.
 gate(Vector2(0,98),10.)
 lintel(Vector2(0,80),10.)
 gate(Vector2(0.,55.),13.,.0,.0,true)
 rail(Vector2(0.,39.),10.)
 house(Vector2.ZERO,26.,26.,4.8)
 for j in 4:
  var a=j*Q
  var dir=Vector2.UP.rotated(a)
  incline(dir*24.,6.48,22.,.0,4.8,a+PI)
  gate(dir*8.,7.98,a,4.8)
  house(dir*46.+dir.rotated(Q)*17.,13.,22.,5.21,a,TEAL)
  house(dir*72.+dir.rotated(Q)*17.,13.,19.,5.21,a)
  bridge(dir*59.75+dir.rotated(Q)*17.,5.6,5.5,5.21,a)
  if j!=3:incline(dir*92.5+dir.rotated(Q)*17.,6.6,22.,.0,5.21,a+PI)
  tower(dir*23.+dir.rotated(Q)*23.,1.14,.0,4)
  courtyard(dir*102.+dir.rotated(Q)*48.,5.8)
  tower(dir*99.+dir.rotated(Q)*95.,1.86,.244,4)
  ridge(dir*49.+dir.rotated(Q)*-6.9,26.,6.5,a)
  gate(dir*87.+dir.rotated(Q)*29.,10.,a+Q)
  rail(dir*29.+dir.rotated(Q)*29.,8.,a+.78)
  tree(dir*77.-dir.rotated(Q)*9.5,1.36)
  tree(dir*65.-dir.rotated(Q)*29.,1.52)
  tree(dir*42.+dir.rotated(Q)*33.,1.28)
  tree(dir*83.-dir.rotated(Q)*58.,1.6)
 for j in 4:
  var at=SCOUTS[2][j]
  house(plane(at),21.,20.,at.y,.0,TEAL if j%2 else RED)
  for dir in [-1.,1.]:
   incline(plane(at)+Vector2(0,21.*dir),5.94,22.,0.,at.y,0. if dir>0 else PI)
  var d=signf(at.x) if j!=2 else -1.
  incline(plane(at)-Vector2(d*22.5,0.),5.67,24.,0.,at.y,Q*d)
 gate(Vector2(64.,45.),10.)
 tower(Vector2(72.,87.),1.37,.0,4)
 rail(Vector2(-61.,23.),8.)
 lintel(Vector2(-45.,-44.),8.75,Q)
 lintel(Vector2(41.,-28.),9.4,Q)
 gate(Vector2(0.,-55.),10.7)
 for d in [-1.,1.]:
  line_of_flags(Vector3(-9.,8.,d*68.),Vector3(12.,8.4,d*72.),1.2)
  ridge(Vector2(d*36.,16.),22.,5.68,.31*d)
  gate(Vector2(d*43.,59.),10.,Q)
  courtyard(Vector2(d*50.,-62.),4.21)
func perimeter():
 var edge=terrain.radius
 for side in 4:
  var theta=side*Q
  var dir=Vector2.UP.rotated(theta)
  for j in range(-6,7):
   var p=dir*(edge-4.-3.5*sin(j*3.22+side))+dir.rotated(Q)*(edge*j/6.43)
   if (j+side*3)%5==0:tower(p,1.11+.51*absf(sin(j*1.13)),theta,3,true)
   else:tree(p,.97+.57*absf(sin(j*1.13)))
   if j%3==1:
    var tip=p-dir*9.7
    tree(tip,1.62)
    tree(tip+dir.rotated(.9)*6.3,.91)
func bake_valley():
 var edge=int(terrain.radius)
 var field=preload("res://src/hunt/streets.gd").new(terrain,world.stage,flares)
 var floor_mat=m.shader("streets",{"grain":m.grain,"ice":[.055,.67,.218][world.stage]})
 var rough=FastNoiseLite.new()
 rough.seed=981+world.stage*21
 rough.frequency=.104
 var v=PackedVector3Array()
 var n=PackedVector3Array()
 var col=PackedColorArray()
 var w=edge*2+1
 for row in range(-edge,edge+1):
  for i in range(-edge,edge+1):
   var pp=Vector2(i,row)
   var height=field.depth(v.size(),rough.get_noise_2d(i,row))
   if terrain.ground_at(pp)<.0:height=-24.
   var id=v.size()
   v.append(Vector3(i,height,row))
   n.append(UP)
   col.append(field.paint(id))
 for j in range(w,v.size()-w):
  if j%w!=0 and j%w!=w-1:n[j]=(v[j+w]-v[j-w]).cross(v[j+1]-v[j-1]).normalized()
 pave(w,v,n,col,floor_mat)
 # Break the plateau into pillars sitting in a sea of cloud.
 for side in 4:
  var u=along(side*Q)
  var z=u.cross(UP)
  beam(u*edge-z*edge-UP*16.36,u*edge+z*edge-UP*16.36,1.4,32.66,STONE)
  for j in 32:
   var p=u*(edge+.97)+z*(j/16.-1.)*edge
   var scale=Vector3(4.13,13.7,5.71)
   var key="serac" if world.stage==1 else "crag"
   batch(key+str(2+j%2),Transform3D(basis(j).scaled_local(scale),p-UP*13.87))
 for i in 52:
  var dir=along(TAU*i/52.)
  var p=dir*rng.randf_range(edge*1.49,edge*2.51)
  var radius=rng.randf_range(12.,48.)
  var height=rng.randf_range(17.,84.)
  if p.z<0. and absf(dir.x)<.38:height*=.39
  var base=p-UP*24.
  var scale=Vector3(radius,height,radius*.81)
  var key="serac" if world.stage==1 else "crag"
  batch(key+str(2+i%2),Transform3D(basis(.32*i).scaled_local(scale),base))
  for j in 13:
   var at=base+Vector3(rng.randf_range(-9.,9.),height*.75,rng.randf_range(-10.,10.))
   var size=rng.randf_range(.53,1.34)
   batch("far",Transform3D(basis(j*.23).scaled(Vector3.ONE*size),at))
 for pit in terrain.voids:
  var axis=Vector2.RIGHT if pit.size.x>pit.size.y else Vector2.DOWN
  var width=maxf(pit.size.x,pit.size.y)
  var depth=minf(pit.size.x,pit.size.y)
  for d in [-1.,1.]:
   var lip=pit.get_center()+axis.rotated(Q)*d*(depth*.5-.29)
   broken_ice(lip,axis,axis.rotated(Q)*-d,width)
func pave(w:int,v:PackedVector3Array,n:PackedVector3Array,col:PackedColorArray,mat):
 # Split the finished grid so the camera can cull streets behind it.
 # Adjacent blocks copy the same border samples, including normals and
 # baked light. All blocks are resident before the first movement.
 # The deep channels give harbor tiles much larger vertical bounds.
 # Elsewhere nine blocks keep the draw count low during a fast pivot.
 var side=ceili((w-1)/(5. if world.stage==1 else 3.))
 var patterns={}
 for z in range(0,w-1,side):
  for x in range(0,w-1,side):
   var width=mini(w-x,side+1)
   var height=mini(w-z,side+1)
   var shape=Vector2i(width,height)
   if !patterns.has(shape):
    var ids=PackedInt32Array()
    for row in range(1,height):
     for i in range(1,width):
      var id=row*width+i
      ids.append_array(PackedInt32Array([id-width-1,id-width,id,id-width-1,id,id-1]))
    patterns[shape]=ids
   var points=PackedVector3Array()
   var normals=PackedVector3Array()
   var colors=PackedColorArray()
   for row in height:
    var start=(z+row)*w+x
    points.append_array(v.slice(start,start+width))
    normals.append_array(n.slice(start,start+width))
    colors.append_array(col.slice(start,start+width))
   var patch=m.put(world,m.mesh(points,normals,null,patterns[shape],mat,colors))
   patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func broken_ice(lip:Vector2,axis:Vector2,inward:Vector2,length:float):
 # Each flank has a continuous snow cornice. Broken shelves emerge just
 # below the rim and tilt independently above the dark water.
 var walk=vec(axis)
 var n=vec(inward)
 var start=vec(lip)-walk*length*.5
 var offset=.0
 var face=start
 var heel=start-n*1.44
 var step=start-UP*.36
 var drop=start-UP*1.21
 while offset<length:
  var last=offset
  offset=minf(length,offset+rng.randf_range(.67,2.29))
  var pt=start+walk*offset
  var peak=pt+n*rng.randf_range(-.34,.29)+UP*rng.randf_range(-.076,.023)
  var foot=pt-n*rng.randf_range(1.42,1.94)-UP*.097
  var notch=peak+n*rng.randf_range(-.03,.32)-UP*rng.randf_range(.17,.463)
  var base=notch-n*rng.randf_range(.03,.32)-UP*rng.randf_range(.62,1.27)
  var q=chunk(pt)
  if n.cross(walk).y<.0:
   q.add(foot,heel,face,peak,tone(SNOW))
   q.add(peak,face,step,notch,tone(LAKE_ICE))
   q.add(notch,step,drop,base,tone(LAKE_ICE,.82))
  else:
   q.add(heel,foot,peak,face,tone(SNOW))
   q.add(face,peak,notch,step,tone(LAKE_ICE))
   q.add(step,notch,base,drop,tone(LAKE_ICE,.82))
  q.add(drop,base,base-UP*8.-n*.34,drop-UP*8.-n*.34,tone(LAKE_ICE,.53))
  for j in rng.randi_range(0,3):
   var p=notch.lerp(step,rng.randf())+n*.018
   var stick=walk*rng.randf_range(.027,.091)
   var drip=p-UP*rng.randf_range(.23,1.83)+n*.081
   q.add(p-stick,p+stick,drip+stick*.044,drip-stick*.044,tone(LAKE_ICE))
  if rng.randf()<.72:
   var size=Vector3(rng.randf_range(.81,2.18),rng.randf_range(2.1,6.5),rng.randf_range(.46,.98))
   var tilt=Basis(walk,rng.randf_range(-.17,.206))*Basis(n,rng.randf_range(-.25,.31))*basis(axis.angle())
   var spike=peak-walk*((offset-last)*.5)+n*rng.randf_range(.0,.64)
   var center=spike-UP*(size.y+rng.randf_range(.49,1.89))
   batch("serac"+str(rng.randi_range(2,3)),Transform3D(tilt.scaled_local(size),center))
  heel=foot
  face=peak
  step=notch
  drop=base
