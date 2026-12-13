extends RefCounted
# Offscreen visual regression runner. Play the real simulation without
# modifying user progress. Capture after individual render steps.
func run(g):
 var args=g.test
 var stage=int(args[1])
 var samples=args[3].split(",")
 var path=g.capture_path(args[2])
 var drive=load("res://tools/pilot.gd").new()
 drive.practice_wall=args.has("wall")
 drive.practice_low=args.has("low")
 var tree=g.get_tree()
 RenderingServer.set_render_loop_enabled(false)
 Engine.max_fps=0
 if stage>=0:
  g.load_level(stage)
  while g.warmup:
   g.ui.queue_redraw()
   RenderingServer.force_draw(false,1./60.)
   await tree.process_frame
   g.warmed()
  if args.has("steps"):g.choose_entry(1)
  if args.has("sun"):g.choose_entry(2)
  if args.has("moon"):g.choose_entry(3)
  if args.has("glow"):g.choose_entry(4)
  if args.has("clear"):g.hud_mode=1
  if args.has("full"):g.hud_mode=2
  if args.has("wrap"):
   g.s=g.course.distance-113.
   g.speed=43.
   g.y=g.course.floor_at(0.,g.s)
   g.relics.reset(g.s)
   g.relics.display(g.s,0.)
   g.update_view(.02,true)
  if !args.has("ready"):g.activate()
 var hz=60.
 var dt=1./hz
 var warmup=3
 for k in warmup:
  g.ui.queue_redraw()
  RenderingServer.force_draw(false,dt)
  await tree.process_frame
 var index=0
 var start=Time.get_ticks_msec()
 var journal=FileAccess.open(path+"path.csv",FileAccess.WRITE)
 journal.store_line("frame,distance,x,turn,pitch,roll,flow,pace,time_scale,hint,wall,height")
 for k in 11000:
  g.clock+=dt
  if stage<0 or args.has("ready"):
   g.current_t=g.clock
   g.update_view(dt)
  else:
   g.rear=args.has("rear") and k>20
   drive.drive(g,dt)
   if args.has("noself"):g.runner.visible=false
   if args.has("nopack"):
    for animal in g.pack.wolves:animal.visible=false
   if args.has("noshadow"):g.sun.shadow_enabled=false
   if args.has("nosnout"):g.muzzle.visible=false
   if args.has("nopaws"):
    for paw in g.paws:paw.visible=false
   if args.has("nocontact"):g.pack.pads.visible_instance_count=0
  g.sound.mix_game(g,dt)
  g.ui.queue_redraw()
  journal.store_line("%d,%.2f,%.2f,%.3f,%.3f,%.3f,%.2f,%.2f,%.3f,%s,%d,%.3f"%[k,g.s,g.x,g.camera.rotation.y,g.camera.rotation.x,g.camera.rotation.z,g.flow,g.speed,g.dilation,g.note if g.note_left>.0 else "",g.wall_side,g.y-g.course.elevation(g.s)])
  var target=float(samples[index])
  var ahead=g.s+g.turns_done*g.course.distance if args.has("by_s") else float(k)*dt
  if args.has("by_s") or target-ahead<=.08:RenderingServer.force_draw(false,dt)
  if ahead>=target:
   var shot=g.get_viewport().get_texture().get_image()
   var output=path+samples[index]+".jpg"
   if shot:shot.save_jpg(output,.97)
   print("shot ",output," s=",roundi(g.s)," clock=",float(k)*dt," wall=",g.wall_side)
   index+=1
   if index>=samples.size():break
  if g.state in ["won","lost"]:break
  if k%6==0 or args.has("by_s"):await tree.process_frame
 journal.close()
 print("Finished atlas in ",Time.get_ticks_msec()-start," ms. Steps ",g.landings," mask ",g.step_mask," catches ",g.catches)
 RenderingServer.set_render_loop_enabled(true)
