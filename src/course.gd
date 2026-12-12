extends Node3D

const TITLES=["First Light","The Narrows","Split Sky","Borealis","Heart of Winter"]
const ROMAN=["I","II","III","IV","V"]
const LENGTH=[1640,2020,2320,2650,3100]
const LESSON=["Follow the gold tracks. Carve through bends to build speed.","Dash through blue ice. Time it just before contact.","Jump again in midair to cross crevasses.","Hold jump to ride the wind over long drops.","Bring down the crowned raven before the trail ends."]
const SKILL=["THE DESCENT","THE ICEFALL","DOUBLE LEAP","WIND GLIDE","THE STORM CROWN"]
const ROUTES=[
 [[141,"log"],[193,"rock",2],[262,"log"],[309,"gap",14],[380,"arch"],[463,"drop",31],[685,"eye",-2],[792,"eye",4],[883,"rock",2],[983,"gap",17],[1085,"arch"],[1179,"wall"],[1270,"gate",3],[1365,"log"],[1463,"eye",-3],[1542,"arch"]],
 [[128,"rift"],[215,"rock",-2],[291,"log"],[363,"arch"],[444,"eye",3],[520,"wall"],[615,"rift"],[710,"drop",37],[886,"eye",-4],[951,"gate",-2],[1045,"arch"],[1125,"gap",18],[1207,"rift"],[1300,"pair"],[1395,"gate",3],[1480,"wall"],[1575,"log"],[1670,"rift"],[1740,"eye",-4],[1810,"arch"],[1880,"gap",18],[1950,"eye",2]],
 [[142,"gap",32],[268,"log"],[360,"eye",4],[445,"arch"],[546,"rift"],[621,"gate",-4],[706,"gap",35],[827,"wall"],[926,"drop",46],[1100,"pair"],[1184,"log"],[1254,"gate",3],[1335,"rift"],[1430,"arch"],[1510,"gap",39],[1635,"eye",-3],[1704,"wall"],[1798,"log"],[1878,"arch"],[1950,"pair"],[2032,"rift"],[2120,"gap",37],[2252,"gate",-3]],
 [[136,"gap",62],[308,"rift"],[386,"eye",2],[465,"arch"],[548,"pair"],[633,"log"],[702,"wall"],[790,"gap",69],[940,"gate",3],[1010,"arch"],[1100,"rift"],[1200,"drop",52],[1394,"pair"],[1480,"log"],[1545,"gate",-3],[1620,"gap",75],[1780,"eye",-3],[1857,"arch"],[1945,"wall"],[2010,"gate",3],[2080,"rift"],[2150,"log"],[2240,"gap",72],[2394,"pair"],[2470,"arch"],[2555,"rift"]],
 [[125,"eye",3],[189,"gate",-3],[265,"log"],[345,"arch"],[436,"gap",40],[561,"wall"],[632,"rift"],[712,"pair"],[794,"drop",48],[981,"log"],[1050,"gate",3],[1120,"arch"],[1200,"gap",73],[1356,"pair"],[1435,"rift"],[1508,"wall"],[1578,"arch"],[1652,"gate",-3],[1730,"gap",69],[1878,"eye",2],[1950,"log"],[2040,"rift"],[2120,"drop",38],[2290,"gate",3],[2360,"arch"],[2440,"pair"],[2519,"log"],[2605,"rift"],[2674,"gate",-4],[2752,"arch"],[2834,"log"],[2918,"rift"],[2990,"gate",3]]
]
const Wild=preload("res://src/wild.gd")
const GLACIERS=[[],[[452,573],[1079,1214]],[[1326,1406]],[[276,394],[1745,1850]],[[1388,1531],[1961,2071]]]
var endless=false
var walls=[]
var caves=[]
var stage:int
var distance:int
var rng=RandomNumberGenerator.new()
var models
var drops=[]
var gaps=[]
var shelves=[]
var items=[]
var checks=[]
var hills=FastNoiseLite.new()
var floor_mat
var hero
var terrain
var meadow:PackedFloat32Array
var scenery=[]
var path:PackedFloat32Array
var center:PackedFloat32Array
var cover:PackedFloat32Array
var top:int
var launch:PackedVector2Array
# Each diverging line has independent height and collision. The sign points
# at the high route. The raised centre of the island hides the opposite side.
const FORKS=[
 [[380,1],[1085,-1],[1542,1]],
 [[363,-1],[1045,1],[1810,-1]],
 [[445,1],[1254,-1],[1878,1]],
 [[465,-1],[1010,1],[2010,-1]],
 [[345,-1],[1120,1],[2674,-1]]
]
var forks=[]
var spread:PackedFloat32Array
func fork_at(s:float)->float:return sample(spread,s)
func fork_amount(s:float)->float:return absf(fork_at(s))
func route_planning():
 spread.resize(top+102)
 if stage<0:return
 for spec in (Wild.RIDGES if endless else FORKS[stage]):
  var k=spec[0]
  var side=spec[1]
  forks.append(spec)
  for u in range(-50,51):
   spread[k+100+u]=side*(1.-smoothstep(5.,49.,absf(u)))
func make_island(k,side):
 var sets={}
 for i in range(-12,13):
  var s=k+i*2.39
  var v=fork_amount(s)
  var tall=3.46+5.3*v+1.21*cos(s*.28)
  var width=4.29*v
  var p=at(s,0.,-1.1)
  var axis=frame(s)*Basis.from_euler(Vector3(rng.randf_range(-.149,.167),.08,.079*side))
  var geo="serac" if stage in [1,3] else "crag"
  var index=2+i%2 if i>0 else abs(i)%4
  var scale3=Vector3(width,tall*v,3.21)
  put_in(sets,geo+str(index),Transform3D(axis.scaled_local(scale3),p))
  if i%3==0 and stage!=1:
   var crown=p+Vector3.UP*(tall*v*.62)
   var tree=axis.scaled_local(Vector3.ONE*(.57+v*.43))
   put_in(sets,"cedar0",Transform3D(tree,crown))
   put_in(sets,"pine2",Transform3D(tree.scaled_local(Vector3(1.28,1.42,1.19)),crown))
  if i%2==0:
   for x in [-1,1]:
    var base=at(s,x*width,.12)
    var radius=rng.randf_range(.29,.97)
    put_in(sets,"rock"+str(abs(i)%4),Transform3D(frame(s).scaled_local(Vector3(radius,radius*1.66,radius*1.44)),base))
 for key in sets:
  var group=models.batch(self,key,sets[key])
  group.visibility_range_end=297.


func build(bank,level,looped=false):
 endless=looped
 stage=level
 if stage>=0:
  walls=Wild.WALLS if endless else WALLS[stage]
  caves=Wild.CAVES if endless else GLACIERS[stage]
 models=bank
 rng.seed=3400+stage
 distance=Wild.LENGTH if endless else LENGTH[stage] if stage>=0 else 540
 top=distance+480
 launch.resize(top+112)
 route_planning()
 hills.seed=260+stage
 hills.frequency=.038
 hills.fractal_octaves=4
 if stage<0:drops=[[5,32]]
 else:
  var route_data=Wild.ROUTE if endless else ROUTES[stage]
  for rec in route_data:
   var s=rec[0]
   var arg=rec[2] if rec.size()>2 else 0
   if rec[1]=="drop":drops.append([s,arg])
   elif rec[1]=="gap":
    gaps.append([s,arg])
    if arg>=50:
     var side=1 if posmod(s,3)==0 else -1
     for wall in walls:
      if s>=wall[0] and s<wall[1]:side=-wall[2]
     shelves.append([s+roundi(arg*.411),side*3.69,8.25,2.63,s])
   var divide=0
   for fork in forks:
    if s==fork[0]:divide=fork[1]
   if divide!=0:
    add(s,"split",divide)
   elif rec[1]=="pair":
    add(s,"eye",-4)
    add(s+24,"eye",4)
   else:add(s,rec[1],arg)
  # Optional airborne line. A launch gives a clean way over a hazard,
  # but requires committing to an outside line before the crest.
  var lines=[[[231,-4.9],[950,5.1],[1334,-5.1]],[[260,5.],[1265,-5.],[1542,5.]],[[236,-5.],[793,5.],[1768,-5.]],[[598,5.],[1449,-5.],[1910,5.]],[[233,-5.],[946,5.],[1918,-5.],[2487,5.]]]
  var drifts=Wild.DRIFTS if endless else lines[stage]
  for route in drifts:
   add(route[0],"lift",route[1])
   for k in range(-10,4):
    var high=1.34*smoothstep(-10.,.5,k)*(1.-smoothstep(.0,3.,k))
    launch[route[0]+k+100]=Vector2(route[1],high)
   add(route[0]+31,"sunstone",route[1])
  for fissure in gaps:
   for k in range(-10,5):
    var h=(.94 if fissure[1]<22 else .73)*smoothstep(-10.,-1.,k)*(1.-smoothstep(-1.,5.,k))
    launch[fissure[0]+100+k]=Vector2(0.,h)
  if !endless:add(distance,"finish")
  var loc=87 if stage==0 else 43
  var lane=0.
  while loc<distance-52:
   var clear=true
   for rec in route_data:
    if abs(loc-rec[0])<25 or (rec[1] in ["gap","drop"] and loc-rec[0] in range(0,100)):clear=false
   for route in drifts:
    if absf(loc-route[0])<24.:clear=false
   if fork_amount(loc)>.001 or fork_amount(loc+12.)>.001:clear=false
   if clear:
    for j in 3:add(loc+j*6,"light",lane)
    lane=rng.randf_range(3.2,5.7)*(-1. if lane>=0 else 1.)
    loc+=55
   else:loc+=15
  # Standalone trunks break the apparent corridor. The space between
  # them is intentionally wider than the player's landing footprint.
  var sentinels=[
   [[12,3.4],[24,-3.1],[33,4.3],[67,4.72],[83,-4.13],[91,4.3],[209,-1.26],[283,4.7],[351,4.15],[1043,3.57],[1137,-2.57],[1232,.98],[1431,4.31],[1500,-2.17],[1590,.93]],
   [[76,-3.23],[338,4.68],[392,-2.1],[1104,2.96],[1662,4.73]],
   [[61,-3.16],[83,4.21],[397,1.9],[512,-3.12],[904,4.15],[1292,-3.75],[1394,4.63],[1746,3.6],[1920,-4.2]],
   [[68,3.1],[263,-4.2],[421,4.48],[678,-2.9],[1038,3.74],[1127,-4.2],[1984,-3.98],[2118,3.21],[2585,2.8]],
   [[61,2.98],[85,-4.21],[323,3.63],[406,-3.7],[689,3.27],[754,-3.09],[1177,4.2],[1331,-2.85],[1854,3.96],[2003,-4.27],[2413,4.91],[2709,2.93],[2891,-4.55]]
  ]
  for tree in (Wild.TREES if endless else sentinels[stage]):
   if fork_amount(tree[0])<.001:add(tree[0],"tree",tree[1])
  if !endless:place_checkpoints()
  items.sort_custom(func(a,b):return a.s<b.s)
 for i in range(-100,top+2):

  var h=sin(i*.023)*1.63+sin(i*.052)*.48-i*.033 if stage>=0 else -.018*i
  if endless and i>distance-252:
   var f=float(i-distance)
   var end=sin(f*.023)*1.63+sin(f*.052)*.48-i*.033
   h=lerpf(h,end,smoothstep(distance-252.,distance-104.,i))
  var dense=.0
  if stage>=0:
   dense=clampf(.44+.58*cos(i*.0081+stage*1.6)+.3*sin(i*.018),0.,1.)
   if stage==3:dense*=.41
   if stage==1:dense*=.36
   if stage==0:dense=1.-smoothstep(186.,394.,i)+smoothstep(993.,1210.,i)*.87
  if endless:
   dense=Wild.cover(i)
   if i>3790:
    dense*=1.-Wild.icefield(i)
    h+=Wild.height(i)
  var openness=0.
  for drop in drops:
   openness=maxf(openness,smoothstep(-20.,54.,i-drop[0])*(1.-smoothstep(262.,391.,i-drop[0])))
   h-=drop[1]*smoothstep(drop[0],drop[0]+(46 if stage>=0 else 18),i)
   dense*=smoothstep(73.,201.,abs(i-drop[0]-58))
   if stage>=0:h+=1.85*smoothstep(drop[0]-19,drop[0],i)*(1.-smoothstep(drop[0],drop[0]+24,i))
  if endless and i>3790:openness=maxf(openness,Wild.icefield(i))
  meadow.append(openness if stage>=0 else 0.)
  path.append(h)
  cover.append(dense)
 layout()
 floor_mat=models.shader("ground",{"grain":models.grain,"ice":[.0,.95,.25,.63,.16,0.][stage]})
 ground_mesh()
 scatter()
 for entry in forks:make_island(entry[0],entry[1])
 if stage>=0:granite()
 if !gaps.is_empty():fissures()
 if endless:icefalls()
 if stage>0 or endless:spires()
 if !caves.is_empty():glaciers()
 if stage<0:
  hero=models.put(self,"wolfhero",Vector3(1.659,floor_at(1.659,3.55)-.016,-3.55))
  hero.rotation.y=1.795
  hero.set_instance_shader_parameter("rest",1.)
func place_checkpoints():
 # A cold start needs a stable landing and room to read the next obstacle.
 # Retrying the finale must leave enough trail for all three raven phases.
 var goal=444
 if stage==0:checks.append(215)
 var end=2219 if stage==4 else distance-184
 while goal<end:
  var found=-1
  for radius in 238:
   for direction in [1,-1]:
    var mark=goal+radius*direction
    if mark>end or mark<250 or (!checks.is_empty() and mark-checks.back()<318):continue
    if good_start(mark):
     found=mark
     break
   if found>=0:break
  if found<0:break
  checks.append(found)
  goal=found+500
 if stage==4:
  # A ground restart just beyond the last slope leaves the entire
  # encounter, even for someone who arrived without hitting the crown.
  if checks.size()>0 and checks.back()>1960:checks.pop_back()
  checks.append(2222)
 for mark in checks:add(mark,"check")
func good_start(mark):
 for event in items:
  var d=event.s-mark
  if d>78. or d< -165.:continue
  match event.type:
   "gap":
    if d> -event.arg-14. and d<65.:return false
   "drop":
    if d> -155. and d<53.:return false
   "split":
    if d> -54. and d<74.:return false
   "lift","sunstone":
    if d> -9. and d<32.:return false
   "tree":
    if d> -3. and d<25. and absf(event.arg)<3.71:return false
   "light":continue
   _:
    if d> -10. and d<50.:return false
 return true
func add(s,type,arg=0.):
 items.append({"s":float(s),"type":type,"arg":float(arg),"gone":false,"hp":3 if type=="wall" else (2 if type=="eye" and stage>1 else 1),"node":null,"fired":false})

func sample(values:PackedFloat32Array,s:float)->float:
 var i=clampi(floori(s)+100,0,values.size()-2)
 return lerpf(values[i],values[i+1],s-floorf(s))
func cx(s:float)->float:return sample(center,s)
func elevation(s:float)->float:return sample(path,s)
# [start, exit, heading in degrees] hand-shaped switchbacks. Entries are
# progress along the route, independent of the world X or Z position.
const BENDS=[
 [[81,157,47],[173,261,-50],[288,395,-6],[596,704,31],[729,838,-43],[872,949,13],[982,1108,58],[1114,1232,-48],[1265,1363,28],[1397,1523,-55],[1525,1636,3]],
 [[-20,95,-37],[121,221,50],[235,346,-54],[363,472,23],[502,573,52],[590,676,4],[798,921,-56],[936,1050,44],[1092,1191,-43],[1220,1340,59],[1373,1487,-48],[1522,1630,45],[1650,1786,-39],[1810,1923,58],[1932,2030,12]],
 [[0,118,42],[188,297,-45],[318,422,50],[444,548,-47],[575,684,48],[759,862,-4],[1013,1126,58],[1150,1261,-52],[1283,1382,35],[1409,1513,-55],[1568,1690,55],[1710,1817,-41],[1858,1968,57],[1990,2111,-46],[2175,2300,33]],
 [[-18,106,-41],[210,332,57],[367,482,-53],[491,610,49],[633,753,-57],[889,1010,54],[1040,1160,6],[1306,1421,-54],[1449,1566,48],[1720,1833,-54],[1840,1952,56],[2000,2120,-48],[2160,2227,-11],[2340,2456,56],[2487,2602,-45]],
 [[-13,111,56],[150,270,-53],[301,420,48],[504,620,-59],[640,761,1],[903,1006,-55],[1043,1163,54],[1303,1412,-50],[1445,1559,56],[1580,1688,-44],[1804,1940,56],[1952,2069,4],[2236,2331,-47],[2359,2464,46],[2489,2604,-47],[2630,2746,48],[2796,2914,-51],[2952,3062,28]]
]
var heading:PackedFloat32Array
var depth:PackedFloat32Array
var hairpins=[]
func layout():
 var pos=Vector2.ZERO
 var angle=0.
 var counter=0
 var from=0.
 var turns=Wild.TURNS if endless else BENDS[stage] if stage>=0 else []
 for j in turns:
  var to=deg_to_rad(j[2])
  hairpins.append([float(j[0]),float(j[1]),signf(to-from)])
  from=to
 from=0.
 for i in range(-100,top+2):
  if counter<turns.size():
   var turn=turns[counter]
   angle=lerpf(from,deg_to_rad(turn[2]),smoothstep(turn[0],turn[1],i))
   if i>=turn[1]:
    counter+=1
    from=angle
  heading.append(angle)
  center.append(pos.x)
  depth.append(pos.y)
  pos+=Vector2(sin(angle),-cos(angle))
 var zero=Vector2(center[100],depth[100])
 for i in heading.size():
  center[i]-=zero.x
  depth[i]-=zero.y
func angle_at(s:float)->float:return sample(heading,s)
func bend(s:float)->float:return (angle_at(s+4.)-angle_at(s-4.))*.125
func frame(s:float)->Basis:return Basis(Vector3.UP,-angle_at(s))
func bank_angle(s:float)->float:return clampf(bend(s)*6.55,-.16,.16)
func base_at(s:float,lane:float)->Vector3:
 var a=angle_at(s)
 # Rotate the snow track precisely around its centre. The far mountain
 # skirts transition to a world-aligned grid to avoid folded triangles.
 var r=clampf(lane,-14.,14.)
 return Vector3(cx(s)+lane+(cos(a)-1.)*r,0.,sample(depth,s)+sin(a)*r)
func floor_at(lane:float,s:float)->float:
 var edge=absf(lane)
 var high=fork_at(s)
 var split=absf(high)
 var bank=maxf(0.,edge-6.63-7.87*split)
 var rough=hills.get_noise_2d(lane+cx(s),s)
 if endless and s>distance-203.:
  var f=s-distance
  rough=lerpf(rough,hills.get_noise_2d(lane+cx(f),f),smoothstep(-203.,-89.,f))
 var open=sample(meadow,s)
 var snow=rough*(.21+minf(bank*.39,5.))+smoothstep(0.,5.,bank)*(.96+sin(s*.13)*.43)+pow(minf(bank*.019,1.),1.45)*(9.+8.*sin(lane*.037+s*.022)+5.*cos(s*.028))
 var drift=.35+.33*sin(s*.15+lane*.4)+.39*absf(sin(s*.27))
 if endless and s>distance-203.:
  var f=s-distance
  var seam=.35+.33*sin(f*.15+lane*.4)+.39*absf(sin(f*.27))
  drift=lerpf(drift,seam,smoothstep(-203.,-89.,f))
 var shoulder=smoothstep(4.7,8.27,edge-7.87*split)*drift
 var banking=-clampf(lane,-11.,11.)*bank_angle(s)
 if endless and s>3791. and edge>7.6:
  var sheer=smoothstep(7.6,11.3+rough*1.34,edge)*(1.-smoothstep(32.,89.,edge))
  banking-=Wild.icefield(s)*sheer*(31.+5.8*rough+2.1*sin(s*.057))
 if split>.001:
  var branch=smoothstep(-3.45,3.45,lane*signf(high))
  banking+=(branch*6.-1.35)*split*(1.-smoothstep(16.,37.,edge))
 var li=clampi(int(floor(s))+100,0,launch.size()-2)
 # Centred, wind-formed takeoff lips. Their crowns line up with the
 # physical gap edge, with a few centimetres of scalloping along the rim.
 var ramp=launch[li]
 if ramp.y>0. or launch[li+1].y>0.:
  var h=lerpf(ramp.y,launch[li+1].y,s-floorf(s))
  var rise=ramp.x if ramp.x!=0. else launch[li+1].x
  if rise==0.:banking+=h*(1.-smoothstep(6.31,9.25,edge))*(.98+.065*sin(lane*1.3))
  else:banking+=h*(1.-smoothstep(.16,2.12,absf(lane-rise)))
 return elevation(s)+banking+lerpf(snow+shoulder,rough*.23+sin(lane*.07+s*.018)*.13,open*(1.-smoothstep(51.,180.,bank)))
func at(s:float,lane:float,y=0.)->Vector3:
 var p=base_at(s,lane)
 p.y=floor_at(lane,s)+y
 return p
func pit(s:float) -> Variant:
 for g in gaps:
  if s>=g[0] and s<g[0]+g[1]:return g
 return null
func shelf_at(s,lane):
 for ledge in shelves:
  if absf(s-ledge[0])>ledge[2] or absf(lane-ledge[1])>ledge[3]:continue
  var v=Vector2((s-ledge[0])/ledge[2],(lane-ledge[1])/ledge[3])
  if v.length_squared()<1.:return ledge
 return null
func shelf_height(ledge,s,lane):
 # A level ice cap gives a shallow glide a reliable place to plant,
 # even in a steeply descending valley.
 return floor_at(ledge[1],ledge[0])-.31+.061*cos((s-ledge[0])*.293)-.009*(lane-ledge[1])*(lane-ledge[1])
func ground_mesh():
 var xs=[]
 for i in range(-64,65):
  var a=absf(i)
  xs.append(sign(i)*(.53*a+pow(maxf(a-26.,0.),2.)*.31))
 var w=xs.size()
 var v=PackedVector3Array()
 var n=PackedVector3Array()
 var c=PackedColorArray()
 var ids=PackedInt32Array()
 for j in range(-78,top):
  var hole=pit(j)
  for k in w:
   var lane=xs[k]
   var p=at(j,lane)
   if hole:
    var wall=minf(j-hole[0]+1,hole[0]+hole[1]-j)
    var rim=smoothstep(7.8,12.3,absf(lane)) if endless and j>3800 else smoothstep(11.,31.,absf(lane))
    p.y-=minf(wall*12.,38.)*(1.-rim)
   var idx=v.size()
   v.append(p)
   n.append(Vector3.UP)
   c.append(Color(smoothstep(7.,13.,absf(lane)),0,0))
   if k>0 and idx>=w:
    ids.append_array(PackedInt32Array([idx-w-1,idx-1,idx,idx-w-1,idx,idx-w]))
 for k in range(w,v.size()-w):
  if k%w!=0 and k%w!=w-1:n[k]=(v[k+1]-v[k-1]).cross(v[k+w]-v[k-w]).normalized()
 terrain=models.put(self,models.mesh(v,n,null,ids,floor_mat,c))
 terrain.cast_shadow=0

func scatter():
 for b in range(-54,top-120,78):
  var sets={}
  for j in 270:
   var s=rng.randf_range(b,b+78)
   var dense=sample(cover,s)
   var side=1. if j%2==0 else -1.
   var lane=side*rng.randf_range(8.1,51.)
   var detail=j<127
   if cave(s)>.17:continue
   if absf(lane)<10.3+10.1*fork_amount(s) and fork_amount(s)>.02:continue
   if not detail:lane=side*rng.randf_range(51,238)
   if stage<0 and s<27 and abs(lane)<25:continue
   var roll=rng.randf()
   if pit(s) and abs(lane)<34.:continue
   if stage>=0 and sample(meadow,s)>.31 and abs(lane)<53.:continue
   var p=at(s,lane,-.21)
   var yaw=rng.randf_range(0,TAU)
   var key=str(j%4)
   if roll<.096 and detail and sample(meadow,s)<.27:
    var r=rng.randf_range(.3,1.7) if abs(lane)<15 else rng.randf_range(1.3,6.8)
    if r>1.4 and abs(lane)<10:continue
    var scale3=Vector3(r,r*rng.randf_range(.55,1.94),r*1.17)
    put_in(sets,"rock"+key,Transform3D(Basis(Vector3.UP,yaw).scaled(scale3),p))
   elif !detail or roll<.152+.79*dense:
    var size=rng.randf_range(.43,1.44)
    if j%6==0:size*=.45
    if abs(lane)<12:size*=.84
    var tr=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),p)
    if detail:
     put_in(sets,"pine"+key,tr)
     put_in(sets,"log",tr.translated_local(Vector3.UP*4.25))
    else:put_in(sets,"far",tr)
  # Extra close trunks create foreground parallax in the forest sections.
  for j in 50:
   var s=b+j*1.56+rng.randf_range(-.58,.58)
   var dense=sample(cover,s)
   if cave(s)>.02 or dense<.5 or rng.randf()>dense or pit(s) or fork_amount(s)>.001:continue
   var x=(1. if j%2 else -1.)*rng.randf_range(8.64,16.1)
   var p=at(s,x,-.55)
   var size=rng.randf_range(1.22,2.23)
   var tr=Transform3D(Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled(Vector3.ONE*size),p)
   put_in(sets,"pine"+str(j%4),tr)
   put_in(sets,"log",tr.translated_local(Vector3.UP*4.25))
  grove(sets,b)
  for k in sets:
   var batch=models.batch(self,k,sets[k],k!="far")
   batch.visibility_range_end=532. if k=="far" else 111. if k.begins_with("brush") else 259.
   scenery.append(batch)
 if stage<0:
  for j in 60:
   var p=at(rng.randf_range(3.35,5.15),rng.randf_range(-5.,5.),-.105)
   var obj=models.put(self,"rock"+str(j%4),p)
   obj.scale=Vector3.ONE*rng.randf_range(.065,.21)
func grove(sets,b):
 if stage<0:return
 for j in 85:
  var s=b+j*.916+rng.randf_range(-.85,.84)
  var density=sample(cover,s)
  if cave(s)>.02 or sample(meadow,s)>.31 or pit(s) or wall_at(s)!=0 or fork_amount(s)>.001:continue
  var side=-1. if j%2 else 1.
  var lane=side*(rng.randf_range(5.17,7.897) if j%5 else rng.randf_range(7.93,13.1))
  if rng.randf()>.057+.89*density:continue
  var p=at(s,lane,-.06)
  var angle=rng.randf_range(.0,TAU)
  var axis=Basis.from_euler(Vector3(rng.randf_range(-.137,.152),angle,rng.randf_range(-.15,.168)))
  var kind=rng.randf()
  if kind<.51:
   var size=rng.randf_range(.34,1.14)
   put_in(sets,"brush"+str(j%3),Transform3D(axis.scaled_local(Vector3.ONE*size),p))
  elif kind<.73:
   var size=rng.randf_range(.076,.257)
   put_in(sets,"pine"+str(j%4),Transform3D(axis.scaled_local(Vector3.ONE*size),p))
  else:
   var size=rng.randf_range(.11,.48)
   put_in(sets,"rock"+str(j%4),Transform3D(axis.scaled_local(Vector3(size,size*.62,size*1.23)),p))
 # Higher canopy, lower broken-off branches and exposed trunks.
 for j in 37:
  var s=b+2.1*j+rng.randf_range(-.84,.83)
  if cave(s)>.02 or pit(s) or wall_at(s)!=0 or fork_amount(s)>.001 or sample(cover,s)<rng.randf_range(.24,1.19):continue
  var side=1 if j%2==0 else -1
  var lane=side*rng.randf_range(8.21,10.18)
  var p=at(s,lane,-.42)
  var r=rng.randf_range(1.13,1.76)
  var axis=Basis.from_euler(Vector3(rng.randf_range(-.075,.12),rng.randf_range(-PI,PI),rng.randf_range(-.076,.076)))
  put_in(sets,"cedar"+str(j%3),Transform3D(axis.scaled_local(Vector3.ONE*r),p))
  if j%3:
   var scale3=Vector3(r*1.71,r*1.36,r*1.71)
   put_in(sets,"pine"+str(j%4),Transform3D(axis.scaled_local(scale3),p+Vector3.UP*rng.randf_range(.89,3.42)))
  if j%5==0:
   var tree=axis*Basis(Vector3.RIGHT,.36)
   put_in(sets,"brush2",Transform3D(tree.scaled(Vector3.ONE*1.72),p+Vector3.UP*1.663))
func put_in(sets,key,t):
 if !sets.has(key):sets[key]=[]
 sets[key].append(t)

# Ribbons of wind-polished granite along the fastest optional lines. The
# actual geometry and the interval used by wall movement share these ends.
const WALLS=[
 [[102,179,-1],[842,922,1],[1221,1306,1],[1317,1404,-1]],
 [[176,253,1],[489,552,-1],[902,985,-1],[1360,1431,1],[1522,1610,-1]],
 [[219,309,-1],[569,667,1],[673,759,-1],[1110,1212,1],[1469,1567,1],[2053,2171,-1]],
 [[553,665,-1],[754,872,1],[903,990,1],[1419,1512,-1],[1582,1717,-1],[1830,1908,1],[2192,2335,1]],
 [[143,233,-1],[399,503,1],[933,1015,1],[1168,1292,-1],[1610,1715,1],[1888,1978,-1],[2252,2331,1],[2467,2552,1],[2758,2871,-1]]
]
func wall_at(s:float)->int:
 if stage<0:return 0
 for wall in walls:
  if s<wall[0]:return 0
  if s<=wall[1]:return wall[2]
 return 0
func granite():
 var mat=models.shader("granite",{"grain":models.grain,"blue":.81 if stage in [1,3] else .11})
 for wall in walls:
  var start=wall[0]
  var stop=wall[1]
  var side=wall[2]
  var v=PackedVector3Array()
  var n=PackedVector3Array()
  var uv=PackedVector2Array()
  var ids=PackedInt32Array()
  var sets={}
  var w=28
  var rows=(stop-start)*2+1
  for j in rows:
   var s=start+j*.5
   var hand=frame(s).x*side
   var p=base_at(s,0.)
   p.y=floor_at(6.8*side,s)
   var edge=smoothstep(.0,6.,s-start)*smoothstep(.0,7.,stop-s)
   var limit=11.+3.7*sin(s*.13)+4.2*sin(s*.073)
   for k in w:
    var f=float(k)/float(w-1)
    var h=-4.+f*(limit+4.)
    if endless and s>3800. and k==0:h=-41.
    var gild=3.15+.24*sin(.39*s)+.18*cos(.21*s)
    var noise=hills.get_noise_2d(s*3.17,h*6.5)
    var seam=absf(sin(h*5.+s*.37+noise*.97))
    var b=8.24+.42*noise+.13*seam+.44*sin(s*.316)+pow(f,4.)*2.77+(1.-edge)*6.
    var point=p+hand*b+Vector3.UP*h
    if k==w-1:point+=hand*1.83-Vector3.UP*1.6
    var idx=v.size()
    v.append(point)
    n.append(-hand)
    uv.append(Vector2(s,h-gild))
    if idx>=w and k>0:
     if side>0:ids.append_array(PackedInt32Array([idx-w-1,idx,idx-1,idx-w-1,idx-w,idx]))
     else:ids.append_array(PackedInt32Array([idx-w-1,idx-1,idx,idx-w-1,idx,idx-w]))
   if j%5==0:
    var z=rng.randf_range(1.4,4.5)
    var q=p+hand*(10.51+z*.93+(1.-edge)*6.)+Vector3.UP*(limit-.84)
    var axis=frame(s)*Basis.from_euler(Vector3(rng.randf_range(-.29,.29),rng.randf_range(-.37,.37),-.18*side))
    put_in(sets,"crag"+str(2+j%2),Transform3D(axis.scaled_local(Vector3(z,1.6*z,z*1.26)),q))
    put_in(sets,"crag2",Transform3D(frame(s).scaled_local(Vector3(3.91,limit*.82,3.42)),q-Vector3.UP*limit*.42+hand*2.3))
  for k in range(w,v.size()-w):
   if k%w!=0 and k%w!=w-1:
    var norm=(v[k+1]-v[k-1]).cross(v[k+w]-v[k-w]).normalized()*side
    n[k]=norm
  var obj=models.put(self,models.mesh(v,n,uv,ids,mat))
  obj.visibility_range_end=299.
  for k in sets:
   var patch=models.batch(self,k,sets[k])
   patch.visibility_range_end=293.
func spires():
 # Successive shelves of tilted ice, fractured seracs and snow cornices.
 # Towering overhangs are left open on alternating sides for changing vistas.
 for b in range(-20,distance+90,106):
  var group={}
  var ice=endless or stage in [1,3] or (stage==4 and b<900.)
  var wall=sin(b*.018+stage)>.0
  for side in [-1,1]:
   var near=(side>0)==wall
   var amount=(18 if near else 9) if ice else (14 if near else 4)
   for j in amount:
    var s=rng.randf_range(b,b+106)
    if cave(s)>.14 or sample(meadow,s)>.47 or fork_amount(s)>.001:continue
    var w=rng.randf_range(1.86,7.85)
    var h=w*rng.randf_range(1.45,3.81)
    var lane=side*(rng.randf_range(11.1,17.)+w) if near else side*rng.randf_range(31.,65.)
    var p=at(s,lane,h*.135-1.43)
    var rot=frame(s)*Basis.from_euler(Vector3(rng.randf_range(-.19,.28),rng.randf_range(-.52,.52),side*rng.randf_range(-.104,.244)))
    var kind="serac" if ice else "crag"
    put_in(group,kind+str(j%4),Transform3D(rot.scaled_local(Vector3(w,h,w*1.27)),p))
    if j%2==0:
     var shift=Vector3(side*2.68,h*.341,-w*.591)
     put_in(group,kind+str((j+1)%4),Transform3D(rot.scaled_local(Vector3(w*.56,h*.97,w*.73)),p+rot*shift))
   if near and !ice and sample(meadow,b)<.12 and fork_amount(b+44.)<.03:
    for j in 7:
     var s=b+44.+j*2.63
     var point=at(s,side*(13.+2.*sin(s*.19)),7.24+j*.61)
     var axis=frame(s)*Basis(Vector3.FORWARD,side*.27)
     put_in(group,"crag"+str(j%4),Transform3D(axis.scaled_local(Vector3(8.82,3.2,4.9)),point))
  for key in group:
   var obj=models.batch(self,key,group[key])
   obj.visibility_range_end=339.

func cave(s:float)->float:
 for section in caves:
  if s>=section[0]-11. and s<=section[1]+11.:
   return smoothstep(section[0]-11.,section[0]+9.,s)*(1.-smoothstep(section[1]-9.,section[1]+11.,s))
 return 0.
func glaciers():
 var mat=models.shader("vault",{"grain":models.grain})
 var spike=models.shader("rime",{"grain":models.grain})
 for segment in caves:
  var v=PackedVector3Array()
  var n=PackedVector3Array()
  var uv=PackedVector2Array()
  var ids=PackedInt32Array()
  var shards=PackedVector3Array()
  var sn=PackedVector3Array()
  var su=PackedVector2Array()
  var si=PackedInt32Array()
  var strength=PackedColorArray()
  var sets={}
  var cols=49
  var start=segment[0]
  var stop=segment[1]
  var gen=RandomNumberGenerator.new()
  gen.seed=7623+posmod(start,distance)
  for j in range((stop-start)*2+1):
   var s=start+.5*j
   var f=s-distance if endless and s>distance-145 else s
   var p=at(s,.0)
   var tangent=frame(s)
   var edge=smoothstep(0.,10.,minf(s-start,stop-s))
   var wave=sin(.11*f)+.56*sin(.32*f+.71)
   for k in cols:
    var q=float(k)/(cols-1)
    var a=(q-.5)*3.57
    var field=hills.get_noise_2d(f*4.78,q*219.)
    var fold=sin(4.9*a+.086*f+field)+.43*cos(a*12.31-.32*f)
    var width=10.6+.97*wave+fold*.56+1.33*field+maxf(.0,.56-absf(a))*.814
    var h=14.78+wave*2.1+2.12*field+fold*1.32+2.*sin(.057*f+q)
    var y=h*cos(a)
    if absf(a)<.87:y=maxf(y,9.1+.74*sin(f*.29))
    var body=Vector3(width*sin(a),y,-.68*field)
    var lip=(1.-edge)*(2.7+2.68*field+sin(a*13.+f*.031))
    body.z+=(1. if s-start<stop-s else -1.)*lip
    body.y-=lip*.76
    if (k==0 or k==cols-1):body.y-=3.5
    var idx=v.size()
    v.append(p+tangent*body)
    n.append(tangent*Vector3(-sin(a),-cos(a),0.))
    uv.append(Vector2(f,q*36.))
    strength.append(Color(.5+.5*cos(a),edge,clampf(.5+field*.48,.0,1.),1.))
    if j>0 and k>0:ids.append_array(PackedInt32Array([idx-cols-1,idx-1,idx,idx-cols-1,idx,idx-cols]))
   if j%9==0 or edge<.63:
    for side in [-1,1]:
     var h=gen.randf_range(7.,15.)
     var limb=gen.randf_range(2.6,6.2)
     var tr=tangent*Basis.from_euler(Vector3(gen.randf_range(-.24,.12),.35,side*.195))
     var pt=p+tangent*Vector3(side*(12.6+limb),5.,0.)
     put_in(sets,"serac"+str(j%4),Transform3D(tr.scaled_local(Vector3(limb,h,4.9)),pt))
   # Draw tapered, fluted icicles from the actual surface of the vault.
   # Each cluster is rooted at a specific vertex so it cannot float.
   if gen.randf()<.49 or edge<.37:
    var col=gen.randi_range(9,39)
    var peak=v[j*cols+col]
    var outer=absf(float(col)-24.)/14.
    var max_len=maxf(.43,minf(4.8,peak.y-p.y-(8.24-2.41*outer)))
    for r in gen.randi_range(3,8):
     var root=peak+tangent*Vector3(.12*(24-col)*gen.randf_range(-.41,.18),.45,gen.randf_range(-.92,.93))
     var size=gen.randf_range(.59,max_len)
     var width=gen.randf_range(.084,.28)*(1.+size*.131)
     var offset=gen.randf_range(.0,2.36)
     for u in 6:
      var depth=u*.2
      var thick=width*(1.-depth*.96)*(1.+.23*sin(depth*12.+offset))
      for a in 9:
       var t=a*PI*.25+offset+depth*.31
       var dir=Vector3(sin(t),.0,cos(t))
       var axis=dir*thick+Vector3(depth*depth*.115,-depth*size,.0)
       var idx=shards.size()
       shards.append(root+axis)
       sn.append((dir-Vector3.UP*width/size).normalized())
       su.append(Vector2(t,depth))
       if u>0 and a>0:si.append_array(PackedInt32Array([idx-10,idx-1,idx,idx-10,idx,idx-9]))
   if j==0 or j==(stop-start)*2:
    for q in range(8,41,2):
     var cap=v[j*cols+q]
     var axis=tangent*Basis(Vector3.FORWARD,(q-24)*.067)
     var size=Vector3(gen.randf_range(2.44,3.9),gen.randf_range(4.4,6.17),gen.randf_range(3.76,8.9))
     put_in(sets,"serac"+str(q%3),Transform3D(axis.scaled_local(size),cap+axis.y*(size.y*1.048)))
  var row=models.put(self,models.mesh(shards,sn,su,si,spike))
  row.cast_shadow=0
  row.visibility_range_end=113.
  for k in range(cols,v.size()-cols):
   if k%cols!=0 and k%cols!=cols-1:
    var m=(v[k+1]-v[k-1]).cross(v[k+cols]-v[k-cols]).normalized()
    if n[k].dot(m)<0.:m=-m
    n[k]=n[k].lerp(m,.68).normalized()
  var tunnel=models.put(self,models.mesh(v,n,uv,ids,mat,strength))
  tunnel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
  tunnel.visibility_range_end=307.
  for key in sets:
   var batch=models.batch(self,key,sets[key])
   batch.visibility_range_end=312.

# Cut the surface down into the gorge and trace the exposed strata with
# distinct, striated ice. A shelf uses the same ellipse as foot contact.
func fissures():
 var mat=models.shader("cleft",{"veins":models.grain})
 for gap in gaps:
  var v=PackedVector3Array()
  var n=PackedVector3Array()
  var uv=PackedVector2Array()
  var ids=PackedInt32Array()
  var cols=92
  for side in [-1.,1.]:
   var face=gap[0]+(gap[1] if side>0 else -1.)
   for row in 22:
    var depth=float(row)/21.
    for k in cols:
     var lane=(k-46)*(.21 if endless and face>3800. else .42)
     var d=face-side*(depth*(3.8+sin(lane*.8)*.57)+.41+hills.get_noise_2d(lane*11.,depth*38.)*.46)
     if endless and face>3800.:
      d-=side*(.49+.41*sin(lane*1.46+face))*(.54+.78*depth)
     var p=base_at(d,lane)
     p.y=floor_at(lane,face)-.14-36.*depth+sin(k*2.32)*.071
     var j=v.size()
     v.append(p)
     n.append((frame(d).z*side+Vector3(sin(k*.47)*.23,.24,cos(k*.46)*.13)).normalized())
     uv.append(Vector2(lane,depth))
     if k>0 and row>0:ids.append_array(PackedInt32Array([j-cols-1,j-1,j,j-cols-1,j,j-cols]))
  var cliff=models.put(self,models.mesh(v,n,uv,ids,mat))
  cliff.visibility_range_end=210.
 for ledge in shelves:
  var v=PackedVector3Array()
  var n=PackedVector3Array()
  var uv=PackedVector2Array()
  var ids=PackedInt32Array()
  var cols=65
  for row in 34:
   var depth=maxf(.0,row-12.)/21.
   var radius=smoothstep(.0,12.,minf(row,12))
   for k in cols:
    var a=TAU*k/(cols-1.)
    var r=radius*(1.+depth*.49+.079*sin(7.*a+depth*5.2)*radius+.18*sin(5.*a+depth*.97)*depth)
    var lane=ledge[1]+sin(a)*ledge[3]*r
    var d=ledge[0]+cos(a)*ledge[2]*r
    var p=base_at(d,lane)
    p.y=shelf_height(ledge,d,lane)-depth*37.
    var j=v.size()
    v.append(p)
    n.append(Vector3.UP if row<=12 else frame(d)*Vector3(sin(a),.083,-cos(a)))
    uv.append(Vector2(a*3.,-.021 if row<=12 else depth))
    if k>0 and row>0:ids.append_array(PackedInt32Array([j-cols-1,j-1,j,j-cols-1,j,j-cols]))
  var obj=models.put(self,models.mesh(v,n,uv,ids,mat))
  obj.cast_shadow=0
  obj.visibility_range_end=194.

func icefalls():
 # Narrow crown over a wide, fractured foot. All the detached pinnacles
 # and shoulders descend into the valley floor. Leave the snow cap clear.
 var gen=RandomNumberGenerator.new()
 gen.seed=30773
 var begin=3850.
 for i in Wild.STEPS.size()+1:
  var end=Wild.STEPS[i][0] if i<Wild.STEPS.size() else 4403.
  var sets={}
  for side in [-1.,1.]:
   var count=ceili((end-begin)/2.63)
   for j in count+1:
    var d=lerpf(begin+.83,end-1.58,float(j)/count)
    var foot=at(d,side*7.05)
    var axis=frame(d)
    var slope=gen.randf_range(.037,.142)
    var yaw=gen.randf_range(-.32,.28)
    var height=gen.randf_range(20.,25.)
    var tip=gen.randf_range(-.54,.36)
    var width=gen.randf_range(2.26,4.24)
    var root=foot+axis.x*side*(1.47+height*slope)+Vector3.UP*(tip-height*.928)
    var lean=axis*Basis(Vector3.BACK,side*slope)*Basis(Vector3.UP,yaw)
    put_in(sets,"serac"+str(2+j%2),Transform3D(lean.scaled_local(Vector3(width,height,3.42)),root))
    var crown=foot+axis.x*side*1.75-Vector3.UP*.84
    var crest=axis*Basis(Vector3.UP,yaw)
    put_in(sets,"serac"+str(2+j%2),Transform3D(crest.scaled_local(Vector3(1.64,gen.randf_range(.65,1.74),2.73)),crown))
    if j%3==2:
     var out=gen.randf_range(17.,34.)
     var high=gen.randf_range(11.,23.)
     var pin=foot+axis.x*side*out-Vector3.UP*(36.-high*.91)
     var shape=Vector3(gen.randf_range(3.2,6.8),high,gen.randf_range(2.1,5.2))
     var slab=axis*Basis(Vector3.BACK,side*gen.randf_range(-.23,.29))*Basis(Vector3.UP,yaw)
     put_in(sets,"serac"+str((j+i)%4),Transform3D(slab.scaled_local(shape),pin))
    if j%5==0 and (i!=5 or side<0.):
     var spur=foot+axis.x*side*5.41-Vector3.UP*16.37
     var ridge=gen.randf_range(16.2,22.13)
     put_in(sets,"serac"+str(2+j%2),Transform3D(lean.scaled_local(Vector3(2.19,ridge,2.7)),spur))
  if i>0:
   for j in 17:
    var lane=j-8.
    var p=at(begin+.35,lane)
    var len=gen.randf_range(3.2,10.5)
    var tr=frame(begin)*Basis(Vector3.FORWARD,gen.randf_range(-.095,.095))
    var offset=tr.z*gen.randf_range(.21,1.11)-Vector3.UP*(len+gen.randf_range(.2,1.74))
    put_in(sets,"serac"+str(2+j%2),Transform3D(tr.scaled_local(Vector3(gen.randf_range(.47,1.57),len,1.28)),p+offset))
  for key in sets:
   var obj=models.batch(self,key,sets[key])
   obj.visibility_range_end=278.
  if i<Wild.STEPS.size():begin=end+Wild.STEPS[i][2]
