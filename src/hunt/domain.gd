extends Node3D
const Layout=preload("res://src/hunt/layouts.gd")
const Terrain=preload("res://src/hunt/space.gd")
const Motor=preload("res://src/hunt/motor.gd")
const Eyes=preload("res://src/hunt/eyes.gd")
var map=Terrain.new()
var g
var models
var banner
var facades
var atmosphere=[]
var stage=0
var items=[]
var checks=[]
var distance=0
var endless=false
var fight
var group
var ghost
var bells
var body
var eyes
var start
var spawn
var heading=0.
var progress=[]
var found=0
var health=4
var finest=0
var last_safe=.0
var last_trick=""
var earned=.0
var total_travel=.0
var visited_moves={}
var lines=[]
var cleared=0
var last_step=Vector3.ZERO
var can_cross=false
var pivot_age=1.
var pivot_dir=1.
var pivot_side=1.
var hand_turn=.0
func build(game):
 g=game
 stage=g.stage
 models=g.models
 start=Layout.SPAWNS[stage]
 Layout.new(self).build()
 g.pack=g.Pack.new(models,self,true)
 g.relics=g.Relics.new(models,self)
 fight=preload("res://src/hunt/encounter.gd").new(self)
 bells=preload("res://src/hunt/bells.gd").new(self)
 group=preload("res://src/hunt/packmates.gd").new(self)
 ghost=preload("res://src/hunt/ghost.gd").new(self)
 g.sound.track("chase" if stage==0 else "eclipse")
 begin(true)
func begin(fresh):
 if fresh:
  spawn=start
  heading=.0
  g.elapsed=.0
  g.current_t=.0
  g.score=0
  g.kills=0
  g.speed_peak=.0
  g.checkpoint=0
  found=0
  total_travel=.0
  finest=0
  progress.clear()
  visited_moves.clear()
  cleared=0
  for line in lines:line.cleared=false
 else:
  g.elapsed+=3.
  total_travel+=body.travel
 body=Motor.new(map,spawn)
 last_step=body.position()
 can_cross=false
 eyes=Eyes.new(self)
 pivot_age=1.
 pivot_side=1.
 hand_turn=.0
 g.aim=Vector2(heading,[.028,-.031,-.071][stage] if fresh else .028)
 g.look=g.aim
 g.pack.reset()
 g.reset_motion()
 g.rear=false
 g.hit=.0
 g.shake=.0
 g.dash=.0
 g.glide=false
 g.howl=0.
 g.safety=1.61 if !fresh else 0.
 g.spirit=23.
 g.note_left=.0
 g.shot=.0
 g.confirmed=.0
 g.s=total_travel
 g.speed=.0
 g.cooldown=.0
 g.slide=.0
 g.ground=true
 g.chain=.0
 g.combo=0
 g.danger=.0
 g.target=null
 g.ridge_air=false
 g.cave_fill=.0
 g.low=false
 g.death_time=0.
 g.firing=false
 health=4
 last_safe=.0
 fight.reset(fresh)
 bells.reset(fresh)
 group.reset(fresh)
 ghost.reset(fresh)
 g.switch("ready")
 preview(.0,true)
func preview(dt,snap=false):
 g.relics.display(.0,g.current_t)
 fight.update(dt,false)
 group.track(dt)
 eyes.update(dt,dt,snap)
func flip():
 if pivot_age<.412 or g.rear or body.rope:return
 pivot_age=.0
 pivot_dir=pivot_side
 g.sound.brush(pivot_dir,.293)
 if body.wall:body.wall_jump(false)

func turn(dt,move):
 hand_turn=.0
 if pivot_age>=.412:return
 var was=smoothstep(.0,.162,pivot_age)
 pivot_age+=dt
 var now=smoothstep(.0,.162,pivot_age)
 var change=PI*pivot_dir*(now-was)
 # Apply each increment in addition to mouse input. The player can
 # correct the turn in flight and finish aiming at a moving raven.
 g.aim.x+=change
 hand_turn=sin(now*PI)*pivot_dir
 if body.ground and move.y<-.42 and !body.dash:
  body.carving=false
  var pace=body.v.length()
  var retained=exp(-(1. if body.sliding else 2.21)*minf(dt,.162)*absf(hand_turn))
  body.v=body.v.rotated(change)*retained
  if pace>9. and was<.51 and now>=.51:
   g.pack.mist_burst(body.position(),11,.73)

func new_move(type):
 # A vault at a new spot scores. Grinding the same rail still grants
 # momentum but cannot inflate the high score.
 var cell=Vector2i((body.p/10.).floor())
 if !visited_moves.has(type):visited_moves[type]={}
 if visited_moves[type].has(cell):return false
 visited_moves[type][cell]=true
 return true

func score_move(type,weight):
 eyes.event(type,weight)
 match type:
  "arrival":bells.arrive()
  "grasp":g.sound.play("paw",.49,1.18)
  "jump":g.sound.play("leap",.41,1.17)
  "bound","vault","kick","climb","rebound","thread","roll","wall":
   g.sound.play("paw" if type in ["wall","vault","climb"] else "rush",.51,1.19)
   if new_move(type):g.reward(135,6.)
   g.add_flow(5.)
   g.toast({"bound":"BOUND","vault":"PAW VAULT","kick":"KICK OFF","wall":"WALL RUN","thread":"LOW PASS","rebound":"REBOUND","roll":"SOFT LANDING","climb":"CLAW UP"}[type],.72)
  "slide":g.sound.play("rush",.4,.91)
  "carve":
   if new_move(type):g.reward(125,4.)
   g.add_flow(4.)
   var spray=body.flat().normalized().cross(Vector3.UP)*(-weight*4.)
   g.pack.mist_burst(body.position(),10,.83,spray)
   g.sound.brush(weight,.42)
   g.toast("CARVE",.83)
  "block":
   g.shake=.27
   g.flow*=.6
   g.sound.play("hit",.29,.89)
  "dash":g.sound.play("rush",.62,1.22)
  "land":
   g.sound.play("land",.426*weight,1.08)
   g.pack.mist_burst(body.position(),5,.69)
  "skim":
   if new_move(type):g.reward(45,2.)
   g.sound.brush(1.,.17)
func crossing():
 # Require a clean takeoff and a landing on the other deck. Falling below,
 # passing underneath or taking a bell cannot collect the same reward.
 if !body.ground:
  if body.rope or body.scramble:can_cross=false
  return
 var end=body.position()
 if can_cross and end.distance_squared_to(last_step)>7.:
  for line in lines:
   if line.cleared:continue
   for reverse in 2:
    var approach=line.a if reverse==0 else line.b
    var landing=line.b if reverse==0 else line.a
    if absf(last_step.y-approach.y)>1.28 or absf(end.y-landing.y)>1.31:continue
    var axis=line.axis if !reverse else -line.axis
    var a=Vector2(approach.x-last_step.x,approach.z-last_step.z)
    var b=Vector2(end.x-landing.x,end.z-landing.z)
    if axis.dot(a)<-.47 or axis.dot(b)<-.47 or axis.dot(a)>9.6 or axis.dot(b)>12.9:continue
    if maxf(absf(axis.cross(a)),absf(axis.cross(b)))>line.width*.76:continue
    line.cleared=true
    cleared+=1
    body.cooldown=.0
    body.breeze=2.71
    body.v=body.v.normalized()*maxf(29.1,body.v.length())
    g.reward(440,18.)
    g.relics.burst(end,"gold",15)
    g.sound.play("bronze",.24,1.48)
    g.toast("ROOF GAP    /    DASH READY",1.22)
    break
 last_step=end
 can_cross=true

func drive(real,move):
 g.real_dt=real
 g.assisted=g.assisted or g.assist
 g.in_focus=g.focus_held and g.spirit>1. and !g.rear
 if g.in_focus:g.spirit=maxf(.0,g.spirit-real*19.)
 g.dilation=lerpf(g.dilation,.35 if g.in_focus else 1.,1.-exp(-real*16.))
 var dt=real*g.dilation
 g.elapsed+=real
 g.current_t+=dt
 g.chain=maxf(.0,g.chain-dt)
 if g.chain==.0:g.combo=0
 g.flow=maxf(.0,g.flow-dt*(19. if g.speed<5. else 6. if g.chain<=0. else .92))
 if g.flow<51.:g.rally=false
 g.fluid=lerpf(g.fluid,g.flow*.01,1.-exp(-dt*4.5))
 g.howl=maxf(.0,g.howl-dt)
 g.safety=maxf(.0,g.safety-dt)
 g.hit=maxf(.0,g.hit-dt*2.36)
 g.shake=move_toward(g.shake,0.,dt*3.84)
 g.shot=maxf(.0,g.shot-dt)
 g.confirmed=maxf(.0,g.confirmed-dt)
 g.note_left-=real
 if absf(move.x)>.3 and pivot_age>.412:pivot_side=signf(move.x)
 turn(real,move)
 if g.jump_buf>.0:body.jump()
 if g.dash_buf>.0:body.dash_request()
 g.jump_buf=.0
 g.dash_buf=.0
 bells.before(dt)
 body.drive(dt,move,g.aim.x,g.jump_down,g.low,g.fluid,g.howl>.0)
 for event in body.events:score_move(event[0],event[1])
 crossing()
 g.speed=body.v.length()
 if body.scramble:g.speed=maxf(absf(body.vy),body.climb_speed*.59)
 g.ground=body.ground
 g.slide=body.compressed
 g.dash=body.dash
 g.cooldown=body.cooldown
 g.wall_side=body.wall_side
 g.s=total_travel+body.travel
 g.speed_peak=maxf(g.speed_peak,g.speed)
 if body.y< -6.:
  g.fail("Lost over the edge")
  return
 g.relics.display(.0,g.current_t)
 g.relics.tick(dt)
 group.track(dt)
 eyes.update(dt,real)
 ghost.tick(real)
 bells.update(dt)
 fight.update(dt,true)
 if g.state=="run":fight.cast()
 finest=maxi(finest,g.combo)
func finish():
 if g.state!="run":return
 var par=Layout.PAR[stage]
 g.stars=1+int(g.attempts==0)+int(g.attempts==0 and g.elapsed<par)
 if g.assisted:g.stars=1
 g.bonus=roundi(maxf(.0,par*1.6-g.elapsed)*49.+health*260.)
 g.score+=g.bonus
 g.best=g.score>g.prefs.get_value("hunt_scores",str(stage),0)
 g.prefs.set_value("hunt_scores",str(stage),maxi(g.score,g.prefs.get_value("hunt_scores",str(stage),0)))
 g.prefs.set_value("hunt_stars",str(stage),maxi(g.stars,g.prefs.get_value("hunt_stars",str(stage),0)))
 g.prefs.set_value("hunt_times",str(stage),minf(g.elapsed,g.prefs.get_value("hunt_times",str(stage),9999.)))
 g.hunt_open=maxi(g.hunt_open,mini(stage+1,2))
 g.hunt_choice=mini(stage+1,2)
 ghost.finish()
 g.save_game()
 g.sound.play("chime",.77)
 g.sound.play("howl",.49)
 g.switch("won")
