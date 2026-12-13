extends RefCounted
func run(g):
 var tree=g.get_tree()
 var stage=int(g.test[1])
 var start=Time.get_ticks_msec()
 g.load_level(6+stage)
 var h=g.hunt
 while g.warmup:
  await tree.process_frame
  g.warmed()
  g.ui.queue_redraw()
 print("HUNT ",stage,"  shapes ",h.map.shapes.size(),"  load ms ",Time.get_ticks_msec()-start)
 if g.test.has("budget"):geometry_budget(g)
 if g.test.has("systems"):
  load("res://tools/pack_checks.gd").new().run(g)
  return
 if g.test.has("ghostcheck"):
  await load("res://tools/ghost_checks.gd").new().run(g,int(g.test[2]))
  return
 if g.test.has("huntcheck"):
  var pilot=load("res://tools/pursuit.gd").new(g,int(g.test.has("reverse")))
  var success=await pilot.trial(float(g.test[2]))
  if !success:push_error("Hunt run failed")
  return
 var path=g.capture_path(g.test[2])
 if g.test.has("graphicscheck"):
  await graphics(g,path)
  return
 if g.test.has("play"):
  await sample_play(g,path)
  return
 var views=[
  [0.,.0,91.,0.,.0],
  [.0,.0,71.,.0,-6.],
  [.0,.0,47.,.0,-5.],
  [22.,7.,56.,-25.,6.],
  [19.,12.,42.,-33.,12.],
  [-5.,14.,24.,7.,11.],
  [38.,4.8,29.,14.,6.],
  [15.,4.,12.,-77.,7.],
  [-62.,.0,2.,-90.,0.],
  [-81.,7.,31.,-18.,9.],
  [-52.,23.,-3.,52.,14.],
  [0.,44.,70.,0.,32.]]
 if g.test.size()>3:
  views=[]
  for spec in g.test[3].split(";"):views.append(spec.split_floats(","))
 g.ui.visible=false
 var k=0
 for data in views:
  h.body.p=Vector2(data[0],data[2])
  h.body.y=data[1]
  g.aim=Vector2(deg_to_rad(data[3]),deg_to_rad(data[4]))
  g.current_t=3.9+k*.13
  g.clock=g.current_t
  h.preview(.016,true)
  for j in (14 if k==0 else 5):await tree.process_frame
  g.get_viewport().get_texture().get_image().save_jpg(path+"%02d.jpg"%k,.965)
  print("Captured ",k,"  ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," calls")
  k+=1

func graphics(g,path):
 # This samples the wall time for a complete draw, including any lazy
 # shader compile, on the same moving scene across every preset change.
 var tree=g.get_tree()
 var dt=1./60.
 var pilot=load("res://tools/pursuit.gd").new(g,0)
 var trace=FileAccess.open(path+"transitions.csv",FileAccess.WRITE)
 trace.store_line("frame,mode,update_ms,frame_ms,draws,triangles")
 RenderingServer.set_render_loop_enabled(false)
 Engine.max_fps=0
 for k in 5:
  g.ui.queue_redraw()
  await tree.process_frame
  RenderingServer.force_draw(false,dt)
 g.activate()
 var choices={16:0,26:3,36:1,46:0,56:4,66:2,76:0}
 for k in 87:
  var start=Time.get_ticks_usec()
  if choices.has(k):g.choose_graphics(choices[k])
  var change=(Time.get_ticks_usec()-start)*.001
  pilot.next(dt)
  g.ui.queue_redraw()
  await tree.process_frame
  RenderingServer.force_draw(false,dt)
  var elapsed=(Time.get_ticks_usec()-start)*.001
  trace.store_line("%d,%d,%.3f,%.3f,%d,%d"%[k,g.quality,change,elapsed,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
  if choices.has(k):print("SWITCH ",k,"  ",g.frames.label(),"  setup ",change," ms  frame ",elapsed," ms")
 trace.close()
 g.get_viewport().get_texture().get_image().save_jpg(path+"transition.jpg",.96)
 RenderingServer.set_render_loop_enabled(true)

# Render the real camera on a sample of frames, simulating at 60 Hz.
# Draw extra frames before each sample to prime velocity and exposure.
func sample_play(g,path):
 if g.test.has("race"):
  RenderingServer.set_render_loop_enabled(false)
  var record=load("res://tools/pursuit.gd").new(g,0)
  await record.trial(60.)
  print("RECORDED ",g.hunt.ghost.duration()," s")
  g.restart()
  g.hunt.ghost.toggle()
  g.frames.notice_age=.0
 var script=load("res://tools/pursuit.gd").new(g,int(g.test.has("reverse")))
 if g.test.has("technique"):script=load("res://tools/technique.gd").new(g)
 var samples=g.test[3].split(",")
 var tree=g.get_tree()
 var hz=60.
 var dt=1./hz
 var index=0
 var monitor=g.test.has("perf")
 var vp=g.get_viewport().get_viewport_rid()
 if monitor:RenderingServer.viewport_set_measure_render_time(vp,true)
 RenderingServer.set_render_loop_enabled(false)
 Engine.max_fps=0
 for j in 5:
  g.ui.queue_redraw()
  RenderingServer.force_draw(false,dt)
  await tree.process_frame
 var log=FileAccess.open(path+"play.csv",FileAccess.WRITE)
 var bench=FileAccess.open(path+"frames.csv",FileAccess.WRITE) if monitor else null
 if bench:bench.store_line("frame,ms,simulation_ms,draws,primitives,x,z,shots,health,saved")
 log.store_line("frame,x,y,z,yaw,pitch,speed,health,found,score,aim,move,grounded")
 if g.test.has("clear"):g.hud_mode=1
 g.ui.visible=!g.test.has("clean")
 g.activate()
 if g.test.has("map"):
  var tab=InputEventKey.new()
  tab.keycode=KEY_TAB
  tab.pressed=true
  Input.parse_input_event(tab)
  Input.flush_buffered_events()
 if g.test.has("chaseghost"):
  for j in 13:g.hunt.drive(dt,Vector2.ZERO)
 var last=Time.get_ticks_usec()
 var simulation=.0
 var draw=.0
 var gpu=.0
 for j in 4200:
  var start=Time.get_ticks_usec()
  script.next(dt)
  g.ui.queue_redraw()
  g.sound.mix_game(g,dt)
  var b=g.hunt.body
  var elapsed=Time.get_ticks_usec()-start
  simulation+=elapsed
  log.store_line("%d,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%d,%d,%d,%s,%s,%s"%[j,b.p.x,b.y,b.p.y,g.aim.x,g.aim.y,g.speed,g.hunt.health,g.hunt.found,g.score,g.target.kind if g.target else "",g.note if g.note_left>.0 else "",b.ground])
  var frame=roundi(float(samples[index])*hz)
  var drawing=monitor or frame-j<=5
  if drawing:
   await tree.process_frame
   RenderingServer.force_draw(false,dt)
  if monitor:
   bench.store_line("%d,%.4f,%.4f,%d,%d,%.2f,%.2f,%d,%d,%d"%[j,(Time.get_ticks_usec()-start)*.001,elapsed*.001,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),b.p.x,b.p.y,g.hunt.fight.shots,g.hunt.health,g.hunt.found])
   draw+=RenderingServer.viewport_get_measured_render_time_cpu(vp)
   gpu+=RenderingServer.viewport_get_measured_render_time_gpu(vp)
   if j%60==59:
    var now=Time.get_ticks_usec()
    print("HUNT BENCH %2d fps=%4d  simulation=%.2f ms  cpu=%.2f  gpu=%.2f  draws=%d  tri=%.2fM"%[(j+1)/60,60000000./(now-last),simulation/60000.,draw/60.,gpu/60.,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)*.000001])
    simulation=.0
    draw=.0
    gpu=.0
    last=now
  if j>=frame:
   var shot=g.get_viewport().get_texture().get_image()
   if shot:shot.save_jpg(path+samples[index]+".jpg",.969)
   index+=1
   if index==samples.size():break
  if g.state in ["won","lost"] or !script.death.is_empty():break
  if j%6==0 and !drawing:await tree.process_frame
 log.close()
 if bench:bench.close()
 script.summary()
 RenderingServer.set_render_loop_enabled(true)

# Total geometry before per-pass visibility, grouped by asset. Draw calls
# and rendered primitives for each moving view are reported by "perf".
func geometry_budget(g):
 var seen={}
 var key={}
 for name0 in g.models.cache:key[g.models.cache[name0]]=name0
 for obj in g.hunt.find_children("*","GeometryInstance3D",true,false):
  var count=1
  var mesh
  if obj is MeshInstance3D:mesh=obj.mesh
  elif obj is MultiMeshInstance3D:
   mesh=obj.multimesh.mesh
   count=obj.multimesh.visible_instance_count
   if count<0:count=obj.multimesh.instance_count
  if !mesh or !(mesh is ArrayMesh):continue
  var material=obj.material_override if obj.material_override else mesh.surface_get_material(0)
  var group=key.get(mesh,"")
  if group=="" and material is ShaderMaterial:group=material.shader.resource_path.get_file().get_basename()
  if group.is_empty():group="misc"
  if !seen.has(group):seen[group]=[0,0,0]
  var triangles=mesh.surface_get_array_index_len(0)/3
  seen[group][0]+=1
  seen[group][1]+=count
  seen[group][2]+=triangles*count
 for group in seen:
  print("ASSET %7d  %-18s %5d batches   %5d instances"%[seen[group][2],group,seen[group][0],seen[group][1]])
