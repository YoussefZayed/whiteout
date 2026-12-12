extends RefCounted
# End-to-end simulation tests. They use the same controller and camera as the
# release. All progress stays in RAM whenever a developer test is active.
var game
var ok=true
var steps=0
var pilot
var dt=1./60.
func expect(condition,message):
 steps+=1
 if !condition:
  ok=false
  push_error("CHECK FAILED %s (trail %d, s %.2f)"%[message,game.stage,game.s])
func state(at,lane=0.,pace=36.):
 game.restart()
 game.s=at
 game.speed=pace
 game.x=lane
 game.y=game.course.floor_at(lane,at)
 game.relics.reset(at)
 game.relics.display(at,0.)
 game.activate()
 game.update_view(.013,true)
 pilot.last=null
func move(duration,steer=.0):
 for j in ceili(duration/dt):
  if game.state=="run":game.run(dt,steer,true,false)
func controller():
 var g=game
 state(0.)
 move(.22,1.)
 expect(g.x>1.2 and g.camera.rotation.y<-.02,"lean with keyboard")
 var first_x=g.x
 move(.34,-1.)
 expect(g.x<first_x and g.camera.rotation.y>.016,"reverse steer")
 state(0.)
 var event=InputEventMouseMotion.new()
 event.relative=Vector2(246.,-44.)
 g._input(event)
 move(.21)
 expect(g.aim.x>.27 and g.look.y<-.03 and g.x>1.22,"mouse turns head and velocity")
 state(0.)
 g.free_look=true
 g._input(event)
 move(.21)
 expect(absf(g.x)<.02 and g.look.x>.25,"free look")
 state(0.)
 g.spirit=58.
 g.focus_held=true
 move(.41)
 expect(g.dilation<.38 and g.spirit<56. and g.spirit>46.,"focus spending")
 g.focus_held=false
 move(.49)
 expect(g.dilation>.93,"release focus")
 g.spirit=100.
 g.power()
 move(.124)
 expect(g.spirit<1. and g.howl>2.7,"howl")
 state(105.,-5.76,41.)
 g.jump_buf=.15
 g.jump_down=true
 move(.58)
 expect(g.wall_side==-1 and g.y>g.course.floor_at(g.x,g.s)+2.71,"wall attachment")
 var old_speed=g.speed
 g.jump_down=false
 move(.048)
 expect(g.wall_side==0 and g.vy>1. and g.lateral>3. and g.speed>=old_speed,"wall launch")
 state(0.)
 g.low=true
 move(.26)
 g.low=false
 g.jump_buf=.15
 move(.039)
 expect(!g.ground and g.speed>38. and absf(g.vy+51.*g.flight-13.79)<.1,"slide bound impulse")
 state(1.)
 g.ground=false
 g.y+=.851
 g.vy=-13.5
 g.jumps=1
 g.jump_buf=.16
 move(.123)
 expect(g.ground==false and g.vy>8. and g.speed>38.,"buffered rebound")
 state(1.)
 g.ground=false
 g.y+=.61
 g.vy=-13.5
 g.jumps=1
 move(.106)
 g.low=true
 move(.042)
 expect(g.slide>.52 and g.speed>=38. and g.tucked,"late landing forgiveness")
 g.low=false
 state(347.,8.9)
 g.jump_buf=.15
 move(.14)
 expect(g.branch==1 and g.x>6. and g.kick==0.,"high trail does not bank kick")
 state(452.)
 move(.91)
 expect(g.ground and !g.ridge_air and g.dilation>.999,"can run down summit")
 state(456.)
 g.jump_buf=.13
 move(.42)
 expect(g.ridge_air and g.dilation>.999,"manual ridge leap at full speed")
 g.low=true
 move(1.)
 expect(g.ground and g.dilation>.999,"dive into the descent")
 g.low=false
 state(213.,-4.9)
 move(.62)
 expect(g.ground and !g.launched,"run across a drift without jumping")
 state(224.,-4.9)
 g.jump_buf=.135
 move(.31)
 expect(g.launched and !g.ground,"jump into a drift")
 state(31.)
 move(1.25)
 expect(g.dilation>.999 and absf(g.camera.rotation.y)<.08,"no forced camera or slow motion")
 state(1.)
 g.jump_buf=.17
 g.jump_down=false
 move(.52)
 expect(g.ground,"a tap comes down within half a second")
 state(1.)
 g.jump_buf=.17
 g.jump_down=false
 move(.317)
 var short_y=g.y-g.course.floor_at(g.x,g.s)
 state(1.)
 g.jump_buf=.17
 g.jump_down=true
 move(.317)
 expect(g.y-g.course.floor_at(g.x,g.s)>short_y+.68,"held leap gains height")
 g.jump_down=false
 for rift in g.course.gaps:
  state(rift[0]-9.,.0,35.6)
  g.jump_buf=.17
  g.jump_down=true
  var hit=false
  for i in ceili(1.66/dt):
   g.run(dt,0.,true,false)
   if g.hit>.01 or g.climbing_out:hit=true
  expect(!hit and g.state=="run" and g.s>rift[0]+rift[1] and g.ground,"opening ravine at cruising pace")
 g.jump_down=false
 g.pause_game()
 expect(g.state=="pause" and !g.firing,"pause")
 g.ui.back()
 expect(g.state=="run","resume")
func test_shelves():
 var g=game
 for ledge in g.course.shelves:
  state(ledge[0]-3.3,ledge[1],36.)
  g.ground=false
  g.y=g.course.shelf_height(ledge,g.s,g.x)+.685
  g.vy=-8.
  g.jumps=1
  g.jump_down=false
  g.cooldown=1.56
  move(.14)
  expect(g.shelf_touch and g.ground and g.cooldown<.01 and g.spirit>=12.,"ice shelf landing")
  g.jump_buf=.165
  g.jump_down=true
  move(.08)
  expect(!g.ground and g.jumps==1 and g.vy>8.,"shelf takeoff")
  g.jump_down=false
  state(ledge[0]-3.3,ledge[1],36.)
  g.ground=false
  g.y=g.course.shelf_height(ledge,g.s,g.x)+.685
  g.vy=-8.
  g.jumps=1
  g.jump_down=true
  move(.20)
  expect(!g.ground and g.jumps==1 and g.vy>7. and g.spirit>=12.,"held jump chains off ice shelf")
  g.jump_down=false
func restarts():
 var g=game
 for check in g.course.checks:
  expect(!g.course.pit(check) and g.course.fork_amount(check)<.02,"safe footing")
  g.saved=[check,0.,0,0,0.,0.,36]
  g.checkpoint=check
  g.retry()
  g.activate()
  pilot.last=null
  var count=0
  while g.state=="run" and count<ceili(122./dt):
   pilot.drive(g,dt)
   count+=1
   if count%320==0:await g.get_tree().process_frame
  print("Retry ",check," -> ",g.state,"  ",g.s," crown ",g.crown)
  expect(g.state=="won","recovery from %d"%check)
func two_sides():
 var g=game
 for lower in [false,true]:
  g.restart()
  g.activate()
  pilot.practice_low=lower
  pilot.practice_wall=false
  pilot.last=null
  var count=0
  var crossed=0
  var missed=0
  var clean=0
  var in_flow=false
  var span=0.
  while g.state=="run" and count<ceili(111./dt):
   var previous=g.s
   var hp=g.hit
   pilot.drive(g,dt)
   if g.rally:in_flow=true
   if g.hit>hp and g.s>260.:missed+=1
   if crossed<g.course.forks.size():
    var next=g.course.forks[crossed]
    if previous<next[0] and g.s>=next[0]:
     expect(g.x*next[1]*(-1 if lower else 1)>4.2,"committed %s fork at %d"%["low" if lower else "high",next[0]])
     crossed+=1
     if hp>=g.hit:clean+=1
   span+=g.speed*dt
   count+=1
   if count%320==0:await g.get_tree().process_frame
  print("Line ", "low" if lower else "high"," ",g.state," splits ",clean,"/",crossed," at ",roundi(1./dt)," Hz, impacts ",missed)
  expect(crossed==g.course.forks.size() and clean==crossed,"cleared both sides")
  expect(g.state=="won" and in_flow and span>1000.,"playable from start")
  if g.stage==4:expect(g.crown==0,"crown broken")
 pilot.practice_low=false
func jump_line():
 var g=game
 g.restart()
 var right=InputEventKey.new()
 right.keycode=KEY_RIGHT
 right.pressed=true
 var wheel=InputEventMouseButton.new()
 wheel.button_index=MOUSE_BUTTON_WHEEL_UP
 wheel.pressed=true
 for i in g.Wild.ENTRIES.size():
  expect(g.entry==i and g.s==g.Wild.ENTRIES[i][0],"starting point %d"%i)
  expect(g.ground and !g.course.pit(g.s) and g.usage_distance()==0.,"starting footing and distance")
  g._input(right)
 expect(g.entry==0,"start selection loops")
 g._input(wheel)
 expect(g.entry==g.Wild.ENTRIES.size()-1,"reverse by wheel")
 g._input(right)
 g._input(right)
 g.activate()
 g._input(right)
 expect(g.entry==1,"arrow steers after launch")
 pilot.last=null
 for tick in ceili(18./dt):
  pilot.drive(g,dt)
  if g.s>4432.:break
  if tick%360==0:await g.get_tree().process_frame
 print("Sky Steps ",g.landings,"/8 mask ",g.step_mask," saves ",g.catches)
 expect(g.step_mask==255 and g.landings==8 and g.catches==0,"perfect chain")
 g.restart()
 expect(g.prefs.get_value("wild","steps",0)==8,"steps record")
 expect(g.entry==1 and g.s==3824. and g.landings==0 and g.step_mask==0,"repeat Sky Steps")
 g.activate()
 move(4.)
 expect(g.catches>0 and g.landings==0,"a wind save is not a landing")
 g.restart()
 g.choose_entry(-1)
func looping():
 var g=game
 expect(g.tier==4 and g.endless,"open movement")
 await jump_line()
 var delta=g.course.at(0.,0.)-g.course.at(g.course.distance,0.)
 for d in [-38.,-15.,-1.,0.,3.,32.,55.]:
  for x in [-6.,.0,6.]:
   var p=g.course.at(g.course.distance+d,x)+delta
   expect(p.distance_to(g.course.at(d,x))<.132,"seam continuity at %.1f m, lane %.1f"%[d,x])
 state(g.course.distance-8.,.0,39.)
 g.flow=90.
 g.combo=6
 g.chain=3.
 g.score=117
 move(.45)
 expect(g.turns_done==1 and g.flow>82. and g.combo>=6 and g.score>=117 and g.s<22.,"uninterrupted loop")
 state(1164.,0.,32.)
 move(.73)
 expect(g.climbing_out and g.catches>0,"catch in gap")
 move(2.61)
 expect(g.state=="run" and g.ground,"recover from gap")
 state(0.)
 pilot.pilot=false
 var tick=0
 while g.state=="run" and g.turns_done==0 and tick<ceil(158./dt):
  pilot.drive(g,dt)
  tick+=1
  if tick%320==0:await g.get_tree().process_frame
 expect(g.turns_done==1 and g.catches>=8 and g.best_clean>93,"unassisted loop after mistakes")
 print("Free run crossings ",g.turns_done," recoveries ",g.catches," longest clean stretch ",g.best_clean)
 if g.test.has("laps"):await endurance()
func endurance():
 # Run through complete changes of light and at least two changes of
 # obstacle pattern, without reloading a scene or restoring a checkpoint.
 var g=game
 g.restart()
 g.activate()
 pilot.pilot=true
 pilot.last=null
 var previous=[]
 for lap in 3:
  var current=[]
  for it in g.course.items:
   if it.has("options"):current.append(it.type)
  expect(!current.is_empty() and current!=previous,"fresh pattern on lap %d"%lap)
  previous=current
  var before=g.usage_distance()
  var score=g.score
  var count=0
  var jumps=0
  var alarm=false
  while g.state=="run" and g.turns_done==lap and count<ceili(198./dt):
   var was_ground=g.ground
   var last_m=g.usage_distance()
   pilot.drive(g,dt)
   if g.usage_distance()<last_m or !is_finite(g.y):alarm=true
   if was_ground and !g.ground:jumps+=1
   count+=1
   if count%360==0:await g.get_tree().process_frame
  var advance=g.usage_distance()-before
  print("Lap ",lap+1,": ",roundi(advance)," metres, ",jumps," launches, ",g.score-score," points")
  expect(g.turns_done==lap+1 and g.state=="run" and !alarm,"continuous distance")
  expect(g.score>score and advance>4400. and jumps>=9,"lap traversal")
func run(g):
 game=g
 g.set_process(false)
 pilot=load("res://tools/pilot.gd").new()
 var index=int(g.test[1])
 dt=1./float(g.test[2])
 g.load_level(index)
 print("Testing trail ",index," at ",roundi(1./dt)," Hz")
 test_shelves()
 if index==0:controller()
 if index==5:await looping()
 else:
  await two_sides()
  if !g.test.has("short"):await restarts()
 print("CHECKS ",steps," ", "PASS" if ok else "FAIL")
 g.sound.hush()
 await g.get_tree().process_frame
 g.get_tree().quit(0 if ok else 1)
