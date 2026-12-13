extends RefCounted
var game
var last


var pilot=true
var practice_wall=false
var practice_low=false

func drive(g,dt):
 var first=null
 var pickup=null
 for it in g.relics.active:
  if it.gone or it.s<=g.s:continue
  if it.type=="light" and pickup==null:pickup=it
  if it.type in ["log","arch","rift","gap","gate","rock","drop","split"]:
   first=it
   break
 var t=100.
 var kind=""
 if first:
  kind=first.type
  t=(first.s-g.s)/maxf(10.,g.speed)
 var l=0.
 if pickup and pickup.s-g.s<54:l=pickup.arg
 if t<1.31 and kind=="rock":l=-4.2 if first.arg>=0 else 4.2
 if t<1.31 and kind=="gate":l=first.arg
 if t<2.2 and kind=="split":
  l=(4.+5.6*g.course.fork_amount(g.s))*first.arg*(-1 if practice_low else 1)
  kind="arch" if practice_low else "log"
 if g.attacking>0. and !(kind=="gate" and t<.93):l=4.3 if g.lock_lane<0 else -4.3
 if g.stage==0 and !g.endless and 182.<g.s and g.s<266.:l=-4.9
 var bend=g.course.bend(g.s+6.)
 if absf(l)<.6:l=clampf(bend*136.,-4.5,4.5)
 var steer=clampf((l-g.x-g.lateral*.084)*.64-g.slip*.05,-1.,1.)
 var steps=g.endless and g.s>3820.
 if !g.endless and g.stage==0 and g.s>=224. and g.s<230. and g.ground:
  g.jump_buf=.15
 var timing=.166 if kind in ["gap","drop"] else .225
 if !g.launched and t<timing and kind in ["log","gap","drop"] and first!=last:
  g.jump_buf=.15
  last=first
 if t<.246 and kind=="rift" and first!=last:
  g.dash_buf=.15
  last=first
 g.low=kind=="arch" and t<.417
 g.jump_down=(g.tier>=3 and !g.ground and !g.launched and (g.course.pit(g.s+3.)!=null or g.course.pit(g.s+13.)!=null)) or (g.tier<3 and last!=null and last.type=="gap" and absf(last.s-g.s)<26.)
 if steps and last and last.type=="gap":
  g.jump_down=last.arg>16. and g.s<last.s+last.arg-2.
  g.low=g.step_pending>=0 and g.y-g.course.floor_at(g.x,g.s)>1.12
 if !steps and g.tier>=2 and !g.ground and last and last.type=="gap" and g.jumps==1 and g.vy<-2.1 and last.arg<50.:
  g.jump_buf=.15
  last=null
 if practice_wall and !g.endless and g.stage==0 and g.s>83. and g.s<166.:
  steer=clampf((-5.89-g.x-g.lateral*.086)*.74,-1.,1.)
  if g.wall_side!=0:steer=0.
  g.jump_down=true
  if g.s>=106. and g.wall_side==0 and g.ground:g.jump_buf=.15
 g.firing=false
 var aim=null
 for it in g.relics.active:
  if it.gone or it.s<g.s+1 or it.s>g.s+72:continue
  if it.type=="eye" or it.type=="wall":
   aim=it.node.position+Vector3.UP*(1.67 if it.type=="wall" else 0)
   break
 if aim==null and g.crown>0 and g.stage==4 and g.relics.boss.visible:aim=g.relics.boss.position
 if aim!=null:
  var uv=g.camera.unproject_position(aim)/g.get_viewport().get_visible_rect().size
  var rel=uv-Vector2(.5,.5)
  var view=g.get_viewport().get_visible_rect().size
  var err=Vector2(rel.x*view.x/view.y,rel.y)*tan(g.camera.fov*PI/360.)*2.
  g.aim=(g.aim+err*(1.-exp(-dt*15.))).clamp(Vector2(-1.48,-.85),Vector2(1.48,.8))
  g.idle=0.
  g.firing=true
 if g.spirit==100. and t>1.5 and !g.ridge_air and (g.stage!=0 or g.s>730):g.power()
 if !pilot:
  g.aim=Vector2.ZERO
  steer=0.
  g.firing=false
  g.low=false
  g.jump_down=false
  g.jump_buf=0.
  g.dash_buf=0.
 g.run(dt,steer,true,false)
func run_trial(g):
 game=g
 practice_low=g.test.has("low")
 practice_wall=g.test.has("wall")
 for i in ([int(g.test[1])] if g.test.size()>1 else range(5)):
  g.load_level(i)
  print("LEVEL ",i," checks ",g.course.checks)
  for check in g.course.checks:
   if g.course.pit(check):print("BAD CHECKPOINT ",check)
  for auto in [true,false]:
   pilot=auto
   g.restart()
   g.activate()
   last=null
   var tick=0
   var failcount=0
   while g.state=="run" and tick<22000:
    var prev=g.hit
    drive(g,1./float(g.test[2]) if g.test.size()>2 else .025)
    tick+=1
    if g.hit>prev and auto:print("   Hit ",g.note," ",g.s)
    if g.state=="lost" and auto:
     print("   FAIL ",g.lost_reason," ",g.s," speed ",g.speed," Y ",g.y-g.course.elevation(g.s)," checkpoint ",g.checkpoint)
     if failcount<1:
      failcount+=1
      g.retry()
      last=null
      g.activate()
    if tick%120==0:await g.get_tree().process_frame
   print("  END ",auto," ",g.state," s=",roundi(g.s)," score ",g.score," time ",g.elapsed," kills ",g.kills," crown ",g.crown," tries ",g.attempts)
func districts(g,frame:int)->int:
 # Use normal player inputs, damage, scoring and cooldowns. A long take
 # shows a complete rescue, then shorter cuts show alternate approaches.
 var dt=1./60.
 var tree=g.get_tree()
 var takes=[
  [0,"pass",95,0,1800],
  [0,"roofs",0,12,417],
  [0,"mantle",0,0,145],
  [0,"seam",0,0,136],
  [1,"harbor",77,0,443],
  [2,"keep",69,0,2700]]
 for sc in takes:
  var name0=sc[1]
  g.hud_mode=0
  g.load_level(6+sc[0])
  print("DISTRICT ",name0," at ",frame)
  if name0 in ["roofs","seam"]:g.test.append(name0)
  var controls
  if name0 in ["mantle","seam"]:
   controls=load("res://tools/technique.gd").new(g)
  else:
   controls=load("res://tools/pursuit.gd").new(g,0)
  for k in sc[2]:
   g.current_t+=dt
   g.clock+=dt
   g.hunt.preview(dt)
   g.ui.queue_redraw()
   g.sound.mix_game(g,dt)
   await tree.process_frame
   frame+=1
  g.activate()
  var was_muted=g.sound.muted
  var cut=true
  for k in sc[4]:
   if g.state!="run":break
   var skip=k<sc[3] or (name0=="keep" and k>=181 and k<1710)
   g.sound.muted=was_muted or skip
   controls.next(dt)
   if !controls.death.is_empty():
    push_error("District run interrupted by "+controls.death)
    break
   if skip:
    cut=true
    continue
   if cut and g.shutter:g.shutter.values.x=.0
   cut=false
   g.ui.queue_redraw()
   g.sound.mix_game(g,dt)
   if k%120==0:print("run ",name0," ",frame," rescued ",g.hunt.found," hp ",g.hunt.health)
   await tree.process_frame
   frame+=1
  g.sound.muted=was_muted
  if name0 in ["roofs","seam"]:g.test.remove_at(g.test.size()-1)
  if g.state=="won":
   for k in 64:
    g.clock+=dt
    g.ui.queue_redraw()
    g.sound.mix_game(g,dt)
    await tree.process_frame
    frame+=1
  var body=g.hunt.body
  print("HOME ",name0," ",g.state," rescued=",g.hunt.found," gaps=",g.hunt.cleared," climbs=",body.climbs," walls=",body.walls," pulls=",body.pulls," counters=",g.hunt.fight.counters)
 return frame

func reel(g):
 # Record full-speed play with the default HUD. Each section uses its
 # own real controller and hazards. The first run starts from rest.
 var dt=1./60.
 var frame=0
 var steps_only=g.test.has("steps-only")
 Engine.max_fps=0
 if !steps_only:g.arrival=g.Prologue.ARRIVAL
 for k in (0 if steps_only else 241):
  g._process(dt)
  await g.get_tree().process_frame
  frame+=1
 var scenes=[[0,0,956],[1,385,658],[2,62,503],[3,72,345],[4,2231,2790],[5,0,4461]]
 if steps_only:scenes=[scenes[-1]]
 for sc in scenes:
  practice_wall=sc[0]==0
  practice_low=sc[0]==2
  last=null
  g.low=false
  if sc[0]==5 and !steps_only:frame=await districts(g,frame)
  if sc[0]==0:
   g.prepare_chase(0,true)
   g.load_level(0)
   print("INTRO Avalanche at ",frame)
   while g.state=="intro":
    g._process(dt)
    await g.get_tree().process_frame
    frame+=1
   print("READY Avalanche at ",frame)
   for k in 84:
    g._process(dt)
    await g.get_tree().process_frame
    frame+=1
  else:g.load_level(sc[0])
  if g.endless:
   g.choose_entry(1)
   print("BRIEF Sky Steps at ",frame)
   for k in 100:
    g.clock+=dt
    g.current_t+=dt
    g.update_view(dt)
    g.sound.mix_game(g,dt)
    g.ui.queue_redraw()
    await g.get_tree().process_frame
    frame+=1
  if sc[1]==0:g.activate()
  else:
   g.s=float(sc[1])
   g.y=g.course.floor_at(g.x,g.s)
   g.current_t=g.s/40.
   g.elapsed=g.current_t
   g.speed=39.
   g.relics.reset(g.s)
   g.relics.display(g.s,g.current_t)
   g.update_view(.02,true)
   g.switch("run")
  print("CUT ",sc[0]," at ",frame," frames")
  var out=float(sc[2])
  for k in 3500:
   if g.s>=out or g.state!="run":break
   g.clock+=dt
   var hit=g.hit
   drive(g,dt)
   if k==0 and g.shutter:g.shutter.values.x=.0
   g.sound.mix_game(g,dt)
   g.ui.queue_redraw()
   if k%60==0:print("reel ",sc[0]," ",frame," ",roundi(g.s)," ",g.state," hp ",g.crown)
   if g.hit>hit:print("contact ",g.note," ",roundi(g.s))
   if sc[0]==4 and g.crown==0:out=minf(out,g.s+106.)
   await g.get_tree().process_frame
   frame+=1
  print("OUT ",sc[0]," frame ",frame," ",g.state," s=",roundi(g.s)," crown=",g.crown," steps=",g.landings)
 print("DURATION ",frame," frames")
