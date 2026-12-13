extends SceneTree
# Run with --script tools/prologue_checks.gd -- prologue title.
# Supplying a user argument keeps tests separate from the player's save.
var g
var checks=0
var failed=0

func expect(ok,why):
 checks+=1
 if !ok:
  push_error(why)
  failed+=1

func _initialize():
 if !OS.get_cmdline_user_args().has("prologue"):
  push_error("Run with -- prologue title to isolate test preferences")
  quit(1)
  return
 call_deferred("run")

func key(code):
 var ev=InputEventKey.new()
 ev.keycode=code
 ev.pressed=true
 g._input(ev)

func start(action):
 g.ui.select(action)
 expect(g.state=="load","Menu dispatch: "+action)
 for i in 12:g._process(1./60.)
 while g.warmup:
  await process_frame
  g.warmed()
 await process_frame

func run():
 g=load("res://run.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 for tick in 18:g._process(1./60.)
 await process_frame
 expect(g.arrival>0. and g.state=="menu","Show the title shot on first visit")
 expect(!g.ui.buttons.is_empty() and g.ui.buttons[0][1]=="play" and g.ui.focus==0,"Avalanche Chase first and selected")
 var mouse=InputEventMouseMotion.new()
 mouse.position=g.ui.buttons[1][0].get_center()+g.ui.pad
 g._input(mouse)
 expect(g.ui.focus==0,"Ignore pointer drift over the hidden menu")
 key(KEY_ESCAPE)
 expect(g.arrival==0. and g.state=="menu","Skip just the title")
 for name in ["levels","guide"]:
  g.ui.select(name)
  expect(!g.ui.show_hunt and g.state==name,"Trails first in "+name)
  g.ui.select("flip")
  expect(g.ui.show_hunt,"Can still select Pack Hunt in "+name)
  g.ui.back()
 expect(!g.intro_seen(),"Browsing menus never consumes the intro")
 await start("play")
 expect(g.state=="intro" and g.stage==0,"New game opens on First Light")
 var at=g.gap
 var phases={}
 var stable=true
 for i in 890:
  if g.state!="intro":break
  phases[g.intro.shot]=true
  if g.s!=0. or g.elapsed!=0. or g.gap!=at or g.score!=0 or g.frames.run_peak!=0:stable=false
  if !g.camera.transform.is_finite():stable=false
  g._process(1./60.)
 expect(stable and phases.size()==5,"Five shots without advancing gameplay or recording stalls")
 expect(g.state=="ready" and !g.intro and g.intro_seen(),"A complete viewing ends ready")
 var framing=g.camera.transform
 for i in 30:g._process(1./60.)
 expect(g.elapsed==0. and g.s==0. and g.state=="ready","Idle at the start until player input")
 expect(framing.is_equal_approx(g.camera.transform),"Camera is continuous into the starting view")
 g.restart()
 expect(g.state=="ready" and !g.intro,"Restart bypasses the film")
 await start("play")
 expect(g.state=="ready" and !g.intro,"Second run goes straight to controls")
 g.unlocked=3
 g.hunt_open=1
 g.prefs.set_value("score","2",4181)
 for trigger in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE,MOUSE_BUTTON_LEFT,KEY_W]:
  await start("intro")
  expect(g.stage==3 and g.state=="intro","Replay on the active trail")
  for j in (713 if trigger==KEY_ESCAPE else 64):g._process(1./60.)
  if trigger==MOUSE_BUTTON_LEFT:
   var event=InputEventMouseButton.new()
   event.button_index=MOUSE_BUTTON_LEFT
   event.pressed=true
   g._input(event)
  else:key(trigger)
  expect(g.state==("run" if trigger==KEY_W else "ready") and !g.intro,"Skip with "+str(trigger))
  expect(!g.firing and !g.to_shoot and !g.jump_down and !g.jump_buf and g.aim==Vector2.ZERO,"Skip input consumed")
  expect(g.unlocked==3 and g.hunt_open==1 and g.prefs.get_value("score","2")==4181,"Keep the save when replaying")
  expect(g.s==0. and g.elapsed==0. and g.attempts==0,"Start from a clean run after skipping")
 g.prefs.erase_section_key("story","intro")
 await start("map1")
 expect(g.state=="intro" and g.stage==1,"First launch from Choose level")
 var before=g.intro.time
 for tick in 60:g._process(1./15.)
 expect(is_equal_approx(g.intro.time-before,4.) and g.s==0.,"Match the score at 15fps while physics waits")
 key(KEY_P)
 expect(g.state=="intro" and g.quality==g.Pacer.PERFORMANCE,"Graphics shortcut during the cinematic")
 key(KEY_P)
 key(KEY_V)
 expect(g.frames.stats and g.state=="intro","Performance overlay during the cinematic")
 key(KEY_V)
 g.finish_intro(false)
 expect(g.state=="ready" and !g.intro_seen(),"Focus loss does not mark a film watched")
 await start("free")
 expect(g.state=="ready" and !g.intro and g.endless,"Free run bypasses the film")
 await start("hunt0")
 expect(g.state=="ready" and !g.intro and g.hunt!=null,"Pack Hunt bypasses the film")
 g.pause_game()
 g.ui.select("guide")
 expect(g.ui.show_hunt,"In-district help still starts on Pack Hunt")
 g.ui.back()
 await start("home")
 expect(g.state=="menu" and !g.arrival and g.next_trail()==3,"Returning home keeps the main trail and skips title")
 await start("play")
 expect(g.stage==3 and g.state=="intro","Existing save launches the unlocked trail")
 key(KEY_UP)
 expect(g.state=="run","Up skips directly to play")
 print("PROLOGUE CHECKS ",checks-failed," passed ",failed," failed")
 g.sound.hush()
 g.queue_free()
 await process_frame
 quit(1 if failed else 0)
