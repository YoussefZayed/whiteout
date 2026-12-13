extends RefCounted
## Foot contact and momentum in world coordinates. Nothing in this class
## knows which objective the player picked. Look direction is an input.
const RAD=.374
const TALL=1.31
const LOW=.574
const CLIMB=.42
const GRAVITY=53.5
const HOP=10.65
const PUSH=.129
const JUMP_LATE=.093
const BUFFER=.155
const SLIDE_CD=.69
const WALL_LIMIT=.92
const DASH_TIME=.157
const DASH_CD=1.05

var map
var rope=null
var pulls=0
var pull_rest=.0
var booked=null
var p=Vector2.ZERO
var v=Vector2.ZERO
var y=.0
var vy=.0
var ground=true
var grounded_for=0.
var air=.0
var contact=null
var coyote=.0
var jump_buffer=.0
var jump_fuel=.0
var dash_buffer=.0
var dash=.0
var cooldown=.0
var sliding=false
var crouched=false
var slide_age=.0
var slide_rest=.0
var carve_angle=.0
var carving=false
var carves=0
var was_low=false
var compressed=.0
var rebound=.0
var wall=null
var wall_n=Vector2.ZERO
var wall_side=.0
var wall_elapsed=.0
var wall_rest=.0
var scramble=null
var scramble_rest=.0
var climb_time=.0
var climb_duration=.0
var climb_base=.0
var climb_top=.0
var climb_speed=.0
var climb_n=Vector2.ZERO
var climbs=0
var kick_left=.0
var pull=.0
var crush=.0
var hard_stop=.0
var vault_time=.0
var vault_window=.0
var lost_speed=.0
var gaze=Vector2.UP
var facing=Vector2.UP
var travel=.0
var sprint=.0
var speed_limit=32.4
var boost=.0
var breeze=.0
var howling=false
var events=[]
var jumps=0
var vaults=0
var walls=0
var slides=0
var impacts=0
var grounded_time=.0
var air_time=.0
var longest_air=.0
var dodge_direction=Vector2.UP
var tunnel=null
var shoulder=null
var shoulder_time=.0
var last_trick=null
var last_trick_time=-10.
var time=.0

func _init(terrain,spawn:Vector3):
 map=terrain
 p=Vector2(spawn.x,spawn.z)
 y=spawn.y
 ground=absf(map.surface(p,spawn.y+.3)-y)<.36

func position()->Vector3:return Vector3(p.x,y,p.y)
func flat()->Vector3:return Vector3(v.x,0.,v.y)
func action(name:String,scale:float=1.):events.append([name,scale])
func jump():jump_buffer=BUFFER
func dash_request():dash_buffer=.14
func tow(path):
 booked=path

func reel(dt:float,duck:bool):
 var start=p
 rope.elapsed=minf(rope.elapsed+dt,rope.span)
 var point=rope.at(rope.elapsed/rope.span)
 var vec=Vector2(point.x,point.z)
 v=(vec-p)/dt
 vy=(point.y-y)/dt
 p=vec
 travel+=p.distance_to(start)
 y=point.y
 air+=dt
 air_time+=dt
 longest_air=maxf(longest_air,air)
 jump_buffer=maxf(.0,jump_buffer-dt)
 dash_buffer=maxf(.0,dash_buffer-dt)
 compressed=move_toward(compressed,.0,dt*4.8)
 if rope.elapsed>=rope.span:
  v=rope.dir*minf(33.,29.7+boost*.56)
  rope=null
  vy=.0
  air=.0
  ground=true
  crush=.57
  rebound=.16
  action("land",.63)
  action("arrival")
  if duck:start_slide(true)

func lift(height:float):
 vy=height
 ground=false
 air=0.
 jump_fuel=PUSH
 vault_window=.64
 coyote=.0
 jump_buffer=.0
 jumps+=1

func spring():
 var pace=v.length()
 if sliding and slide_age<.7:
  v=v.limit_length(31.)*1.097
  lift(HOP+.75)
  action("bound")
 elif rebound>.0 and pace>13.:
  v=v.limit_length(31.)*1.118
  lift(HOP+.28)
  action("rebound")
 else:
  lift(HOP)
  action("jump")
 rebound=.0
 sliding=false

func wall_jump(drop:bool):
 var n=wall_n
 wall=null
 wall_rest=.27
 wall_elapsed=.0
 wall_side=.0
 kick_left=.19
 jump_fuel=.0
 jump_buffer=.0
 if drop:
  vy=-9.5
  v+=n*2.83
 else:
  v+=n*12.4
  vy=9.48
  air=.0
  action("kick")
func latch(b,n:Vector2):
 wall=b
 walls+=1
 wall_n=n
 wall_elapsed=.0
 wall_side=signf(n.x*gaze.y-n.y*gaze.x)
 vy=3.2
 jump_fuel=.0
 jump_buffer=.0
 action("wall")

func can_climb(b,at:Vector2,n:Vector2,h:float)->bool:
 # Require room to stand on the lip and a clear strip for the head.
 var next=at-n*.61
 if !b.contains(b.local(next),-.04):return false
 if map.ceiling_at(at,y,RAD)<h+TALL+.03:return false
 for other in map.near(next):
  if other==b or !other.enabled:continue
  var q=other.local(next)
  if !other.contains(q,RAD+.04):continue
  if other.bottom<h+TALL+.08 and other.height(q)>h+.026:return false
 return true

func grasp(b,n:Vector2,h:float,speed:float):
 climb_n=n
 climb_base=y
 climb_top=h
 climb_duration=clampf((h-y)/12.98,.163,.327)
 climb_speed=clampf(speed*.89,12.8,27.)
 scramble=b
 scramble_rest=.77
 climb_time=.0
 vault_window=.0
 jump_buffer=.0
 jump_fuel=.0
 coyote=.0
 dash=.0
 grounded_for=.0
 shoulder=null
 v=Vector2.ZERO
 vy=.0
 action("grasp")

func mantle(dt:float,down:bool,duck:bool,wish:Vector2):
 var t=climb_time/climb_duration
 if duck or (t<.66 and !down) or wish.dot(climb_n)>.4 or dash_buffer>.0:
  scramble=null
  v=climb_n*2.47
  vy=-5.1 if duck else 1.15
  air=.0
  return
 climb_time+=dt
 t=minf(1.,climb_time/climb_duration)
 # The forelegs take the load, then push the body up to the eave.
 var before=y
 y=lerpf(climb_base,climb_top,t*(1.48-.48*t))
 vy=(y-before)/dt
 grounded_time+=dt
 if t>=1.:
  p-=climb_n*.61
  travel+=.61
  v=-climb_n*climb_speed
  vy=.0
  contact=scramble
  scramble=null
  ground=true
  climbs+=1
  vault_time=.177
  air=.0
  crush=.47
  action("climb")

func ride(dt:float,wish:Vector2,down:bool,duck:bool):
 var pos=wall.local(p)
 var normal=wall.normal_and_depth(pos,RAD+.54)
 if wall_elapsed>WALL_LIMIT or normal.z<=0. or !down or duck or wish.dot(wall_n)>.6 or jump_buffer>0.:
  wall_jump(duck)
  return
 wall_elapsed+=dt
 var along=Vector2(-wall_n.y,wall_n.x)
 if along.dot(v)<0.:along=-along
 var pressure=clampf(1.86+6.8*(.54-normal.z),1.84,6.8)
 v=along*move_toward(absf(v.dot(along)),29.+boost,dt*25.)-wall_n*pressure
 vy=3.13-6.59*wall_elapsed
 if y>wall.height(pos)-.16:wall_jump(false)

func drive(dt:float,move:Vector2,yaw:float,down:bool,duck:bool,flow:float,howl:bool):
 events.clear()
 gaze=Vector2(sin(yaw),-cos(yaw))
 var stick=move.limit_length(1.)
 var wish=Vector2(-gaze.y,gaze.x)*stick.x-gaze*stick.y
 howling=howl
 breeze=maxf(.0,breeze-dt)
 boost=flow*4.6+(5.6 if howl else .0)+3.24*smoothstep(.0,.97,breeze)
 sprint=(21.9+boost)*(1.-maxf(.0,stick.y)*.36-.099*absf(stick.x))
 var n=maxi(1,ceili(dt*144.))
 for i in n:
  step(dt/n,wish,down,duck)
 if v.length()>3.:facing=facing.slerp(v.normalized(),1.-exp(-dt*18.)).normalized()
 else:facing=gaze

func step(dt:float,wish:Vector2,down:bool,duck:bool):
 time+=dt
 var start=p
 var feet=y
 cooldown=maxf(.0,cooldown-dt)
 pull_rest=maxf(.0,pull_rest-dt)
 slide_rest=maxf(.0,slide_rest-dt)
 wall_rest=maxf(.0,wall_rest-dt)
 scramble_rest=maxf(.0,scramble_rest-dt)
 kick_left=maxf(.0,kick_left-dt)
 hard_stop=maxf(.0,hard_stop-dt)
 vault_time=maxf(.0,vault_time-dt)
 vault_window=maxf(.0,vault_window-dt)
 if hard_stop<=.0:lost_speed=.0
 shoulder_time=maxf(.0,shoulder_time-dt)
 rebound=maxf(.0,rebound-dt)
 crush=move_toward(crush,.0,dt*4.6)
 pull=lerpf(pull,.0,1.-exp(-dt*18.))
 dash=maxf(.0,dash-dt)
 if booked:
  if pull_rest<=.0:
   rope=booked
   scramble=null
   pull_rest=1.05
   wall=null
   wall_side=.0
   dash=.0
   dash_buffer=.0
   rebound=.0
   ground=false
   grounded_for=.0
   air=.0
   jump_fuel=.0
   jump_buffer=.0
   sliding=false
   crouched=false
   coyote=.0
   tunnel=null
   shoulder=null
   pulls+=1
   action("pull")
  booked=null
 if rope:
  if (duck and !was_low and rope.elapsed>.046) or dash_buffer>.0 and cooldown<=.0:
   # Dive or dash out of a pull. Never inherit the cable's upward speed.
   rope=null
   vy=minf(vy,.0)
   v=v.limit_length(33.4)
  else:
   reel(dt,duck)
   was_low=duck
   return
 if scramble:
  mantle(dt,down,duck,wish)
  was_low=duck
  return
 var speed=v.length()
 var crouch_forced=map.ceiling_at(p,y,RAD)<y+TALL
 if crouch_forced:jump_buffer=.0
 if ground:
  coyote=JUMP_LATE
  grounded_for+=dt
  if duck and !was_low and slide_rest<=.0 and speed>8.6:
   start_slide(false)
  if sliding and (crouch_forced or hard_stop>0. or dash>0. or dash_buffer>0.):carving=false
  if sliding and (!duck and !crouch_forced or slide_age>.89):
   if !duck and jump_buffer<=.0 and release_ready() and wish.dot(v.normalized())>.76:
    # A planted exit carries speed through a single, deliberate corner.
    # An about-face, a dash or a skid against a wall never counts.
    v=v.normalized()*clampf(speed+4.6,27.6,speed_limit+boost*.36)
    carves+=1
    action("carve",signf(carve_angle))
   sliding=false
  slide_age+=dt
 else:
  grounded_for=.0
  coyote=maxf(.0,coyote-dt)
  sliding=false
 was_low=duck
 crouched=(duck and ground) or crouch_forced
 var height=LOW if crouched else TALL
 compressed=lerpf(compressed,float(crouched),1.-exp(-dt*(23. if crouched else 16.)))
 if dash_buffer>.0 and cooldown<=.0:
  if wall:wall_jump(true)
  dodge_direction=wish.normalized() if wish.length()>.05 else gaze
  dash=DASH_TIME
  cooldown=DASH_CD
  dash_buffer=0.
  v=dodge_direction*43.
  action("dash")
 if jump_buffer>.0 and (ground or coyote>.0) and !crouch_forced:
  spring()
  height=TALL
 if wall:ride(dt,wish,down,duck)
 elif dash>.0:v=dodge_direction*43.
 else:
  var cap=sprint
  if crouched and !sliding:cap=minf(cap,8.8)
  if sliding:cap=maxf(10.2,27.+boost-18.*maxf(slide_age-.36,.0))
  var pace=v.length()
  if pace>speed_limit+boost*.36:
   v=v.limit_length(maxf(speed_limit+boost*.36,pace-136.*dt))
   pace=v.length()
  if wish.length()>.05:
   # Rotate momentum through a smooth mouse turn. A strafe or an
   # about-face still has real braking distance and clean acceleration.
   var angle=v.angle_to(wish) if pace>.01 else 0.
   var agility=11.1 if ground else 4.14
   if sliding:agility=5.08
   if kick_left>.0:agility*=.12
   if pace>3. and absf(angle)<2.01:
    var wanted=pace-minf(pace,dt*16.*smoothstep(.32,1.87,absf(angle)))
    var turn=clampf(angle,-agility*dt,agility*dt)
    if sliding and carving:
     carve_angle+=turn
     if absf(carve_angle)>2.29:carving=false
    v=v.rotated(turn).normalized()*move_toward(wanted,cap,dt*(6.82 if pace>cap else 55.8 if ground else 21.4))
   else:
    if sliding:carving=false
    v=v.move_toward(wish*cap,dt*(103. if ground and pace>4. else 68. if ground else 28.))
  else:v=v.move_toward(Vector2.ZERO,dt*(69. if ground and !sliding else 12.))
 jump_buffer=maxf(0.,jump_buffer-dt)
 dash_buffer=maxf(0.,dash_buffer-dt)
 if wall:y+=vy*dt
 elif !ground:
  if !down or vy<=0. or duck:jump_fuel=.0
  if jump_fuel>.0:
   vy+=minf(dt,jump_fuel)*34.5
   jump_fuel=maxf(0.,jump_fuel-dt)
  var gravity=GRAVITY*(1.22 if vy<0. else 1.)
  if duck and air>.066:
   vy=minf(vy,-4.)
   gravity=91.
  vy=maxf(-46.,vy-gravity*dt)
  y+=vy*dt
  air+=dt
 var candidate=p+v*dt
 var near_by=map.near(candidate)
 # Resolve lateral contact before choosing a landing plane. A moving
 # player can only step across a surface they could reach this substep.
 var was_ground=ground
 var roof=INF
 var inside_tunnel=null
 var shoulder_next=null
 var swept_floor=-INF
 for b in near_by:
  if !b.enabled:continue
  var q=b.local(candidate)
  var marker=b.kind=="wall" and down and !ground and !wall and !duck and dash<=.0 and wall_rest<=.0
  if !b.contains(q,RAD+(.47 if marker else .22)):continue
  var h=b.height(q)
  if b.bottom>=feet+height-.002:
   if b.contains(q,RAD-.04):
    roof=minf(roof,b.bottom)
    if b.kind=="lintel" and ground and b.bottom<feet+TALL and crouched:inside_tunnel=b
   continue
  # The surface underneath can rise faster than the body falls. Compare
  # both ends of the step in the ramp's local frame before testing sides.
  if b.kind=="ramp" and !ground and y<=h and b.contains(q,.103):
   var before=b.local(start)
   if feet+.012>=b.height(before) and b.contains(before,.19):
    vy=minf(.0,vy)
    swept_floor=maxf(swept_floor,h)
    continue
  if h<=maxf(y,feet)+(.0 if !ground else CLIMB)+.001 or h<=swept_floor+CLIMB:continue
  var collision=b.normal_and_depth(q,RAD)
  if collision.z<=.0:
   if marker and absf(q.y)<b.extent.y-.12 and h-y>1.09:
    var n=b.axis*signf(q.x)
    if absf(gaze.dot(n))<.68 and wish.dot(n)<.16 and absf(v.dot(b.axis_z()))>11.6:
     latch(b,n)
   if !wall and b.contains(q,RAD+.22):shoulder_next=b
   continue
  var normal=Vector2(collision.x,collision.y)
  var incoming=-v.dot(normal)
  var rise=h-y
  if b.kind=="shard" and (dash>.0 or howling):
   b.enabled=false
   continue
  # Let a slightly early jump finish with a planted vault. A late jump
  # immediately after hitting the rail can still recover some momentum.
  if b.kind in ["vault","rail"] and vault_window>.0 and rise<1.23 and incoming>.03 and !duck:
   # Passing paw plants on a short rail. The contact lowers the arc,
   # keeping the next dodge or slide close at hand.
   if vault_time<=.0:
    y=h+.036
    pull=minf(.71,pull+rise*.8)
    vy=maxf(3.1,vy*.32)
    jump_fuel=.0
    vault_time=.21
    vaults+=1
    vault_window=.0
    ground=false
    v*=1.093
    var retain=maxf(9.7,lost_speed*.74)
    if v.length()<retain:v-=normal*(retain-v.length())
    lost_speed=.0
    action("vault")
   continue
  var close=down and !ground and !duck and !wall and !scramble and incoming>.03 and dash<=.0
  if close and b.kind in ["house","wall","bridge"] and rise>.96 and rise<=4.21 and scramble_rest<=.0 and vy>-.91 and air>.029 and gaze.dot(normal)<-.67 and wish.dot(normal)<-.27:
   var at=candidate+normal*collision.z
   if can_climb(b,at,normal,h):
    candidate=at
    grasp(b,normal,h,maxf(speed,lost_speed))
    break
  if down and !ground and rise<=.96 and vy>-12. and !wall and incoming>.03 and b.kind not in ["pillar","tree","lintel","shard"]:
   y=h+.018
   pull=minf(.8,pull+rise)
   vy=0.
   jump_fuel=.0
   vault_time=.22
   if last_trick!=b or time-last_trick_time>1.:
    last_trick=b
    last_trick_time=time
    action("climb")
   continue
  candidate+=normal*collision.z
  if incoming>0.:v+=normal*incoming
  var along=v.length()
  # Transfer a glancing impact onto the tangent instead of repeatedly
  # bleeding speed into the edge when rounding a building.
  if ground and !wall and incoming>1. and along>9. and incoming<along*1.42 and dash<=.0:
   v=v.normalized()*lerpf(along,sqrt(along*along+incoming*incoming),.71)
   along=v.length()
  if down and !ground and !wall and !duck and wall_rest==.0 and b.kind in ["wall","house","cliff","tower"] and along>10.6 and rise>1.05 and absf(gaze.dot(normal))<.71:
   latch(b,normal)
  elif incoming>14. and along<8. and hard_stop<=.0:
   hard_stop=.31
   lost_speed=incoming if b.kind in ["vault","rail","house","wall"] else .0
   if b.kind=="shard":v+=normal*5.78
   dash=.0
   impacts+=1
   action("block",incoming*.036)
 if scramble:
  p=candidate
  travel+=p.distance_to(start)
  return
 if tunnel and !inside_tunnel and speed>7. and (last_trick!=tunnel or time-last_trick_time>1.):
  last_trick=tunnel
  last_trick_time=time
  action("thread")
  v*=1.12
 tunnel=inside_tunnel
 if shoulder and !shoulder_next and speed>16. and shoulder_time<=0. and !wall:
  shoulder_time=.45
  action("skim")
 shoulder=shoulder_next
 p=candidate
 travel+=p.distance_to(start)
 if y+height>roof:
  y=roof-height
  vy=minf(0.,vy)
  jump_fuel=0.
 var max_floor=maxf(swept_floor,maxf(y,feet)+(CLIMB if was_ground else .007))
 var next_floor=map.ground_at(p)
 contact=null
 for b in near_by:
  if !b.enabled:continue
  var q=b.local(p)
  if b.contains(q,.103):
   var h=b.height(q)
   if h<=max_floor and h>next_floor:
    next_floor=h
    contact=b
 var snap=.391 if was_ground else .0
 if y<=next_floor+snap and vy<=.0:
  if !was_ground:
   var fall=maxf(0.,-vy)
   if wall:wall_jump(true)
   if fall>5. or air>.172:
    action("land",clampf(fall/17.,.32,1.52))
    crush=clampf(fall/18.,.24,1.)
    rebound=.139
    if duck and v.length()>10. and slide_rest<.32:start_slide(true)
    elif fall>25.:v*=.78
  elif next_floor-y>.09:pull=minf(.46,pull+(next_floor-y))
  ground=true
  y=next_floor
  air=0.
  vy=0.
  jump_fuel=0.
 else:
  if was_ground:
   air=.0
   vy=.0
  ground=false
 if ground or wall:grounded_time+=dt
 else:
  air_time+=dt
  longest_air=maxf(air,longest_air)

func release_ready()->bool:
 return sliding and carving and absf(carve_angle)>=1.04 and slide_age<.756 and v.length()>15. and ground

func start_slide(cushion:bool):
 sliding=true
 carve_angle=.0
 carving=true
 slides+=1
 slide_age=.0
 slide_rest=SLIDE_CD
 v=v.normalized()*clampf(v.length()+(5.68 if cushion else 4.13),18.,33.)
 action("roll" if cushion else "slide")
