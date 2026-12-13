extends Node3D
const Layout=preload("res://src/hunt/layouts.gd")
const Terrain=preload("res://src/hunt/space.gd")
const Motor=preload("res://src/hunt/motor.gd")
const Eyes=preload("res://src/hunt/eyes.gd")
var map=Terrain.new()
var g
var models
var banner
var stage=0
var items=[]
var checks=[]
var distance=0
var endless=false
var fight
var group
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
var retries=0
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
 else:
  g.elapsed+=3.
  total_travel+=body.travel
 body=Motor.new(map,spawn)
 eyes=Eyes.new(self)
 g.aim=Vector2(heading,.028)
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
 g.switch("ready")
 preview(.0,true)
func preview(dt,snap=false):
 g.relics.display(.0,g.current_t)
 fight.update(dt,false)
 group.track(dt)
 eyes.update(dt,dt,snap)
func score_move(type,weight):
 eyes.event(type,weight)
 match type:
  "arrival":bells.arrive()
  "jump":g.sound.play("leap",.41,1.17)
  "bound","vault","kick","climb","rebound","thread","roll","wall":
   g.sound.play("paw" if type in ["wall","vault","climb"] else "rush",.51,1.19)
   g.reward(135,6.)
   g.add_flow(5.)
   g.toast({"bound":"BOUND","vault":"PAW VAULT","kick":"KICK OFF","wall":"WALL RUN","thread":"LOW PASS","rebound":"REBOUND","roll":"SOFT LANDING","climb":"CLAW UP"}[type],.72)
  "slide":g.sound.play("rush",.4,.91)
  "block":
   g.shake=.27
   g.flow*=.6
   g.sound.play("hit",.29,.89)
  "dash":g.sound.play("rush",.62,1.22)
  "land":
   g.sound.play("land",.426*weight,1.08)
   g.pack.mist_burst(body.position(),5,.69)
  "skim":
   g.reward(45,2.)
   g.sound.brush(1.,.17)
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
 if g.jump_buf>.0:body.jump()
 if g.dash_buf>.0:body.dash_request()
 g.jump_buf=.0
 g.dash_buf=.0
 bells.before(dt)
 body.drive(dt,move,g.aim.x,g.jump_down,g.low,g.fluid,g.howl>.0)
 for event in body.events:score_move(event[0],event[1])
 g.speed=body.v.length()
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
 g.save_game()
 g.sound.play("chime",.77)
 g.sound.play("howl",.49)
 g.switch("won")
