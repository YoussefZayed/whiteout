extends RefCounted
## Developer input driver. This has no access to the release input path.
## Every visit uses the real motor, projectiles, line of sight and objectives.
const ROUTES=[
 [[0,2],[-84,2],[0,2],[8,-27],[8,-86],[8,-27],[10,-18],[25,5],[70,8],[83,8],[57,8],[26,8],[21,-4],[0,-5]],
 [[-6,34],[-47,33],[-92,33],[-92,-8],[-90,-36],[-60,-54],[-51,-81],[-24,-79],[17,-89],[32,-87],[33,-73],[59,-73],[80,-73],[92,-56],[92,42],[80,42],[69,42],[68,23],[64,4],[27,4],[9,4.8],[4,7],[0,3]],
 [[0,61],[-37,59],[-61,57],[-61,27],[-66,5],[-53,0],[-34,0],[-32,-12],[-35,-26],[-35,-43],[-49,-44],[-87,-44],[-87,-70],[-69,-88],[-42,-89],[-15,-83],[-13,-67],[-2,-59],[0,-101],[0,-54],[0,-32],[0,0],[30,0],[49,-28],[89,-28],[89,7],[108,7],[109,33],[89,38],[64,62],[36,61],[24,65],[0,68],[0,46],[0,0]]]
const BACK=[
 [[0,50],[6.8,43],[6.8,24],[6.8,12],[10,4],[26,8],[62,8],[83,8],[83,-30],[63,-48],[40,-52],[29,-53],[29,-85],[8,-86],[8,-25],[-3,-17],[0,2],[-84,2],[-2,1],[0,-5]],
 [[-6,34],[0,34],[0,18],[0,4],[12,4],[44,12],[67,4],[92,3],[92,42],[94,-61],[94,-74],[83,-73],[59,-73],[34,-73],[29,-87],[12,-87],[-25,-85],[-51,-81],[-65,-61],[-69,-44],[-86,-35],[-92,-25],[-93,0],[-92,33],[-38,33],[-36,39],[-16,39],[0,37],[0,3]],
 [[0,64],[24,65],[42,61],[64,62],[89,44],[110,32],[110,7],[89,7],[89,-28],[54,-28],[36,-16],[1,-35],[0,-101],[0,-49],[-30,-38],[-54,-44],[-87,-44],[-87,7],[-61,27],[-61,57],[-31,57],[-32,83],[-29,107],[0,107],[0,44],[0,0]]]
# Deliberately diverge from the ground route, then rejoin it at the
# first rescue. These are only coordinates and ordinary movement inputs.
const HIGH=[
 [[-13,92],[-13,82],[-13.4,65],[-13.4,56],[-20,51],[-21,42],[-41,22],[-50,17],[-81,19],[-85,18],[-84,2]],
 [[-30,105],[-30,86],[-30,65],[-33,46],[-35,42],[-29,16],[-28,10],[-43,17],[-47,33],[-92,33]],
 [[-17,102],[-17,85],[-17,48],[-15,36],[-8,11],[-1,1],[0,57],[-37,59],[-61,57]]]
var lane
var g
var h
var index=0
var current=0
var latest=.0
var aim
var jump_age=3.
var lean_for=.0
var crashes=0
var stage=0
var verbose=false
var death=""
var ceiling=.0
var accurate=true
var slide_for=.0
var aim_lock=.0
var wait_a=.0
var hand=0
func _init(game,route=0):
 g=game
 h=game.hunt
 stage=h.stage
 lane=(ROUTES if route==0 else BACK)[stage]
 if game.test.has("roofs"):lane=HIGH[stage]+ROUTES[stage].slice([2,3,3][stage])
 verbose=game.test.has("trace")
func flat(p:Vector3)->Vector2:return Vector2(p.x,p.z)
func select(now,travel):
 var best=100.
 var pick=null
 var from=g.camera.position
 for v in h.fight.targets:
  if not v.active:continue
  var dir=v.point-from
  var d=dir.length()
  if d>48.:continue
  var angle=absf(travel.angle_to(flat(dir)))
  var value=angle*22.+d*.52
  match v.kind:
   "ice":
    if angle>.52 or d>36.:continue
    value-=9.
   "king":
    if h.found<h.fight.shrines.size():continue
    value-=24.
   "raven":
    if angle>1.12 or d>31.:continue
    value+=7.
   "seal":
    if angle>1.1 and d>4.6:continue
    value-=17.
  if value>best or h.map.ray(from,v.point,v.block)<.991:continue
  best=value
  pick=v
 return pick
func next(dt):
 if g.state!="run":return
 var b=h.body
 var point=lane[index]
 var destination=Vector2(point[0],point[1])
 var offset=destination-b.p
 var final=index==lane.size()-1
 var tolerance=1.93 if !final else 1.1
 if offset.length()<tolerance:
  for seal in h.fight.shrines:
   if !seal.visited and flat(seal.spot).distance_to(destination)<.5:
    tolerance=.0
 if offset.length()<tolerance and !final:
  latest=g.elapsed
  index+=1
  if verbose:print("  visit ",index," p=",b.position()," saved=",h.progress," hp=",h.health," hits=",h.fight.hits," s=",g.elapsed)
  point=lane[index]
  destination=Vector2(point[0],point[1])
  offset=destination-b.p
 var facing=offset.normalized()
 var travel=(offset-b.v*.053).normalized()
 if travel==Vector2.ZERO:travel=facing
 var move=travel
 if (final or tolerance==.0) and offset.length()<1.8:move=Vector2.ZERO
 # Cut the fastest corners with a little anticipation.
 if index<lane.size()-1 and offset.length()<4.21:
  var next_point=lane[index+1]
  var following=Vector2(next_point[0],next_point[1])-destination
  if following.normalized().dot(facing)>-.34:
   move=travel.lerp(following.normalized(),.23).normalized()
 if g.elapsed>latest+9. and !final:
  death="stuck"
  return
 if g.elapsed>latest+14. and final:
  death="gate"
  return
 jump_age+=dt
 slide_for-=dt
 var velocity=b.v.length()
 var look=clampf(velocity*.28,2.,9.)
 if jump_age>.51 and b.ground:
  var next=1.
  while next<=look:
   var near=b.p+move*next
   var start=h.map.ground_at(near)
   var gap=start< -1. and h.map.surface(near,b.y+.5)<b.y-5.
   if g.test.has("roofs") and b.y>2.51:
    for line in h.lines:
     var near_edge=line.a if move.dot(line.axis)>.0 else line.b
     var separation=flat(near_edge)-near
     if absf(separation.dot(line.axis))<.79 and absf(separation.cross(line.axis))<line.width*.55 and absf(near_edge.y-b.y)<1.:
      gap=true
   if gap and next<=maxf(1.31,velocity*.124):
    jump_age=.0
    g.jump_buf=.15
    break
   for obj in h.map.near(near):
    if !obj.enabled:continue
    var q=obj.local(near)
    if !obj.contains(q,.37) or obj.height(q)<b.y+.69 or obj.bottom>b.y+1.31:continue
    if obj.kind=="vault" and !obj.contains(obj.local(b.p),-.1):
     g.jump_buf=.15
     jump_age=.0
    if obj.kind=="lintel":slide_for=.414
    if obj.kind=="shard" and next<2.8 and b.cooldown<=0.:g.dash_buf=.16
   next+=.68
 g.low=slide_for>0.
 g.jump_down=jump_age<.167
 for it in h.fight.shrines:
  if it.visited or !it.active or b.cooldown>.0:continue
  var to_wolf=flat(it.spot)-b.p
  if to_wolf.length()<7.8 and absf(it.spot.y-b.y)<1.8 and to_wolf.dot(move)>.1:
   move=to_wolf.normalized()
   g.dash_buf=.13
 aim=select(b.position(),move)
 if aim!=null:
  var point0=aim.point
  if aim.kind in ["king","raven"]:point0+=aim.vel*.041
  var line=point0-g.camera.position
  g.firing=true
  facing=flat(line).normalized()
  g.aim.y=lerpf(g.aim.y,-atan2(line.y,flat(line).length()),1.-exp(-dt*22.))
 else:
  g.firing=false
  g.aim.y=lerpf(g.aim.y,.043,1.-exp(-dt*8.))
 var yaw=atan2(facing.x,-facing.y)
 var change=angle_difference(g.aim.x,yaw)
 g.aim.x+=clampf(change*(1.-exp(-dt*(22. if aim else 14.))),-dt*5.8,dt*5.8)
 g.aim.y=clampf(g.aim.y,-1.42,1.37)
 # Take the first bell in the Harbor on the clockwise run only.
 if stage==1 and index==0 and lane==ROUTES[1] and b.p.y<68. and b.p.y>57.6 and !b.rope:
  var bell=h.bells.sites[0]
  var line=bell.point-g.camera.position
  g.aim.x=atan2(line.x,-line.z)
  g.aim.y=-atan2(line.y,flat(line).length())
  h.bells.request=.13
  g.jump_buf=.0
 # Counter the last flashes during the duel. Stay on the altar by
 # redirecting each dodge back toward the central axis.
 if stage==2 and final and b.p.length()<11. and b.cooldown<=.0:
  for attack in h.fight.charges:
   if attack.pounce>.101 or attack.lock.position.distance_to(b.position())>6.11:continue
   g.dash_buf=.122
   move=Vector2.LEFT if b.p.x>.0 else Vector2.RIGHT
   break
 if g.spirit>=100. and g.elapsed>7. and !g.in_focus:g.power()
 g.clock+=dt
 var before=h.health
 h.drive(dt,move.rotated(-g.aim.x))
 if verbose:
  if before>h.health:print("  hit ",g.elapsed," at ",b.position()," hp=",h.health)
  for e in b.events:
   if e[0] in ["jump","wall","roll","slide","vault","thread","block","dash","pull","arrival"]:
    print("   ",e[0]," ",b.position())
  if g.test.has("detail") and floori(g.elapsed*10.)>current:
   current=floori(g.elapsed*10.)
   print(" step ",current," ",b.position()," hp=",h.health," v=",b.v," shots=",h.fight.shots," aim=",aim.kind if aim else "none"," target=",g.target.kind if g.target else "none")
 if g.state=="lost":death=g.lost_reason
func summary():
 var b=h.body
 var grounded=100.*b.grounded_time/maxf(.00001,b.grounded_time+b.air_time)
 print("HUNT END stage=%d %s %s order=%s distance=%d m time=%.2f hits=%d/%d kills=%d hp=%d jumps=%d slides=%d steps=%d walls=%d stops=%d pulls=%d parries=%d gaps=%d ground=%.2f%% longest=%.2f"%( [stage,g.state,death,str(h.progress),g.s,g.elapsed,h.fight.hits,h.fight.shots,g.kills,h.health,b.jumps,b.slides,b.vaults,b.walls,b.impacts,b.pulls,h.fight.counters,h.cleared,grounded,b.longest_air]))
 if g.state!="won":
  print("  where ",b.position()," next=",index," point=",lane[index]," velo=",b.v)
  for obj in h.map.near(b.p):
   if obj.enabled and obj.contains(obj.local(b.p),1.03):print("   near ",obj.kind," at ",obj.center," top=",obj.top," bottom=",obj.bottom)
func trial(rate):
 var dt=1./rate
 g.activate()
 var count=0
 while death=="" and g.state=="run" and g.elapsed<110.:
  next(dt)
  count+=1
  if count%150==0:await g.get_tree().process_frame
 summary()
 return g.state=="won"
