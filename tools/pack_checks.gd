extends RefCounted
## Reproduce state transitions that are rare on a successful run.
const Tether=preload("res://src/hunt/tether.gd")
var passed=0
var failed=0
var world
var fight
var g
func expect(predicate,label):
 if predicate:passed+=1
 else:
  failed+=1
  push_error("PACK CHECK FAILED district %d • %s"%[world.stage,label])

func bells():
 for item in world.bells.sites:
  var at=item.landing
  var center=Vector2(at.x,at.z)
  var map=world.map
  expect(absf(map.surface(center)-at.y)<.09,"bell %d has a solid landing"%item.id)
  var approaches=0
  for i in 16:
   var p=center+Vector2.UP.rotated(i*TAU/16.)*20.
   var floor_y=map.surface(p)
   if floor_y<-.01 or floor_y>at.y+3.:continue
   var from=Vector3(p.x,floor_y,p.y)
   if map.ray(from+Vector3.UP,item.point)<.995:continue
   if Tether.new(from,at).clear(map):approaches+=1
  expect(approaches>0,"bell %d has a clear line at 20 m"%item.id)

func gap(line,forward):
 var a=line.a if forward else line.b
 var z=line.b if forward else line.a
 var axis=line.axis if forward else -line.axis
 for distance in [1.69,3.4,.73,2.72]:
  var point=Vector2(a.x,a.z)-axis*distance
  var y=world.map.surface(point,a.y+1.03)
  if absf(y-a.y)>1.02:continue
  for held in [false,true]:
   var start=Vector3(point.x,y,point.y)
   var runner=preload("res://src/hunt/motor.gd").new(world.map,start)
   runner.v=axis*23.
   runner.jump()
   var ok=true
   for tick in 51:
    runner.drive(1./60.,Vector2.UP,atan2(axis.x,-axis.y),held,false,.0,false)
    if runner.impacts>0:ok=false
    if runner.ground:
     var delta=runner.p-Vector2(z.x,z.z)
     if ok and delta.dot(axis)>=-.104 and absf(runner.y-z.y)<1.39:
      return true
     break
 return false

func rooftops():
 for line in world.lines:
  for forward in [true,false]:
   expect(gap(line,forward),"clear the gap from %s to %s"%[line.a if forward else line.b,line.b if forward else line.a])

func turn():
 var initial=g.aim.x
 world.pivot_side=-1.
 world.flip()
 var dx=.047
 for tick in 13:
  if tick==4:g.aim.x+=dx
  world.drive(1./60.,Vector2.ZERO)
 expect(absf(initial-g.aim.x+dx-PI)<.0001,"X turns once and keeps mouse input")
 expect(world.body.travel<.001,"turn in place without drifting")
 world.flip()
 world.drive(1./60.,Vector2.ZERO)
 expect(absf(initial-g.aim.x+dx-PI)<.0001,"ignore repeat during the turn")
 world.begin(true)
 g.activate()
func save():
 var first=fight.shrines[0]
 var shield=fight.curtains[0]
 fight.strike(shield,shield.max_hp,shield.point)
 expect(!shield.active and !shield.block.enabled,"removed ice cannot block the run")
 fight.strike(first,first.max_hp,first.point)
 expect(!first.active and !first.visited and !world.found,"breaking a seal alone never counts as a rescue")
 world.body.p=Vector2(first.spot.x,first.spot.z)
 world.body.y=first.spot.y
 fight.update(.016,true)
 expect(world.found==1 and world.progress==[0] and first.visited,"first rescue sets a checkpoint")
 var keep=g.score
 g.elapsed=10.
 world.begin(false)
 expect(world.found==1 and world.progress==[0] and !first.active,"rescue persists")
 expect(world.body.position().distance_to(first.spot)<.16,"retry at wolf")
 expect(is_equal_approx(g.elapsed,13.) and g.score==keep and world.health==4,"retry costs three seconds and refills health")
 expect(!shield.block.enabled and !shield.active,"ice stays open")
 for i in range(1,fight.shrines.size()):
  var v=fight.shrines[i]
  fight.strike(v,v.max_hp,v.point)
  fight.rescue(v)
 if fight.king:
  expect(fight.king.active and !fight.goal.visible,"king guards gate")
  fight.strike(fight.king,6,fight.king.point)
  world.begin(false)
  expect(fight.king.active and fight.king.hp==20,"keep boss damage")
  fight.strike(fight.king,20,fight.king.point)
  world.begin(false)
  expect(!fight.king.active and fight.king.hp==0,"boss stays defeated")
 expect(fight.goal.visible,"all wolves needed to return")
 world.begin(true)
 expect(!fight.goal.visible and world.found==0 and first.active and !first.visited and shield.active and shield.block.enabled and g.s==0.,"restart with a clean district")
 expect(g.score==0 and g.elapsed==0. and fight.hits==0 and fight.charges.is_empty(),"restart clears run statistics")
 if fight.king:expect(!fight.king.active and fight.king.hp==26,"king rearmed on full restart")

func strikes():
 var it=fight.birds[0]
 var feet=world.body.position()
 var from=feet+Vector3(0.,3.,-2.)
 it.point=from
 it.node.position=from
 g.dash=.0
 expect(!fight.deflect(it,feet),"a dodge requires an active dash")
 g.dash=.12
 expect(!fight.deflect(it,feet+Vector3.RIGHT*14.),"distant strikes cannot be returned")
 var health=world.health
 fight.damage(from)
 expect(world.health==health,"dash protects from a hit")
 if world.stage==2:
  it.lock.position=feet
  it.pounce=.002
  it.window=.96
  it.lock.visible=true
  fight.charges.append(it)
  fight.bird(it,.011,true)
  expect(!it.active and it.hp==0 and fight.counters==1,"perfect dodge returns the strike")
  expect(!it.lock.visible and fight.charges.is_empty(),"counter disarms the marker")
 else:expect(!fight.deflect(it,feet),"deflection unlocks at the Keep")
 g.dash=.0
 g.safety=.0
 fight.damage(from)
 fight.damage(from)
 expect(world.health==health-1,"brief immunity after damage")

func timing():
 # Supply a previous wall-clock reading instead of blocking the renderer.
 # Turning on V after a hitch must still show the correct point on the map.
 var p=g.frames
 p.stats=false
 p.last=Time.get_ticks_usec()-146000
 g.monitor()
 var info=p.peak_info
 var at=p.peak_position
 expect(!info.is_empty() and at==world.body.p,"save a slow frame even with the display closed")
 expect(p.long_frames==1 and p.run_peak>=146,"time a frame before starting the rolling average")
 world.body.p+=Vector2(3.,0.)
 p.last=Time.get_ticks_usec()-71000
 g.monitor()
 expect(p.long_frames==2 and p.peak_position==at and p.peak_info==info,"keep the longest frame location")
 p.last=Time.get_ticks_usec()-320000
 g.monitor()
 expect(p.long_frames==3 and p.peak_position==world.body.p,"a longer frame updates the map")
 g.pause_game()
 p.last=Time.get_ticks_usec()-711000
 g.monitor()
 expect(p.long_frames==3,"pause time cannot replace a peak")
 world.begin(true)
 expect(p.peak_info.is_empty() and p.long_frames==0 and p.peak_position==Vector2.ZERO,"new attempt clears the marker")
 g.activate()
func run(game):
 g=game
 for i in 3:
  if i!=0:g.load_level(6+i)
  world=g.hunt
  fight=world.fight
  bells()
  rooftops()
  g.activate()
  timing()
  turn()
  strikes()
  world.begin(true)
  g.activate()
  save()
 print("PACK CHECKS %d passed  %d failed"%[passed,failed])
