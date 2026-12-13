extends Node3D
var web=OS.has_feature("web")
const Pacer=preload("res://src/frame_pacing.gd")
var frames=Pacer.new()
var quality_link=false
var warmup
var native_renderer=false
var had_pointer=false
var models
var camera=Camera3D.new()
var env=Environment.new()
var sun=DirectionalLight3D.new()
var post
var shutter
var last_view=Transform3D.IDENTITY
var sky
var clock=0.
var test=OS.get_cmdline_user_args() if OS.is_debug_build() else PackedStringArray()
func _ready():
 Engine.max_fps=165
 models=preload("res://src/models.gd").new()
 add_child(camera)
 camera.near=.04
 camera.far=980
 camera.fov=57.
 var we=WorldEnvironment.new()
 we.environment=env
 native_renderer=RenderingServer.has_method("get_rendering_device") and RenderingServer.call("get_rendering_device")!=null
 models.compatibility=!native_renderer
 if native_renderer:
  shutter=load("res://src/shutter.gd").new()
  we.compositor=ClassDB.instantiate("Compositor")
  we.compositor.compositor_effects=[shutter]
 add_child(we)
 env.background_mode=Environment.BG_SKY
 sky=models.shader("sky",{"mountain":preload("res://art/range0.png"),"clouds":models.grain})
 env.sky=Sky.new()
 env.sky.sky_material=sky
 env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
 env.sky.radiance_size=Sky.RADIANCE_SIZE_256
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("a2b9ef")
 env.ambient_light_energy=.52
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=.77
 env.glow_enabled=true
 env.glow_intensity=.437
 env.glow_bloom=.0
 env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
 if native_renderer:env.ssao_enabled=true
 env.ssao_radius=.72
 env.ssao_intensity=2.4
 add_child(sun)
 add_child(rim)
 rim.omni_range=18.
 rim.light_color=Color("8dcdff")
 rim.omni_attenuation=1.31
 rim.visible=false
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=110
 sun.shadow_bias=.046
 sun.shadow_normal_bias=.9
 sun.light_angular_distance=.45
 var dir=Vector3(.24,.16,-.958).normalized()
 sun.look_at(-dir)
 sun.light_color=Color("ffce94")
 sun.light_energy=2.45
 post=models.shader("speed",{"air":Vector3(.78,.57,.51),"sunlight":Vector3(1.,.61,.28),"veil":.003})
 var quad=QuadMesh.new()
 quad.size=Vector2(2.,2.)
 var screen=models.put(camera,quad)
 screen.cast_shadow=0
 screen.extra_cull_margin=10000.
 screen.material_override=post
 post.render_priority=-110
 add_child(sound)
 runner=models.put(self,"wolfmid")
 runner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
 runner.scale=Vector3.ONE*1.07
 muzzle=models.put(camera,"muzzle")
 muzzle.cast_shadow=0
 muzzle.visible=false
 for side in [-1,1]:
  var paw=models.put(camera,"paw")
  paw.cast_shadow=0
  paw.visible=false
  paws.append(paw)
 get_tree().auto_accept_quit=false
 if test.is_empty():
  prefs.load("user://pack.cfg")
  if !web and !prefs.get_value("options","fullscreen",true) and !OS.get_cmdline_args().has("--fullscreen"):
   get_window().mode=Window.MODE_WINDOWED
 unlocked=clampi(prefs.get_value("story","open",0),0,4)
 hunt_open=clampi(prefs.get_value("hunt","open",0),0,2)
 hunt_choice=hunt_open
 sound.master=prefs.get_value("options","sound",.71)
 sound.music=prefs.get_value("options","music",.54)
 sensitivity=prefs.get_value("options","mouse",.92)
 motion=prefs.get_value("options","motion",1.)
 hud_mode=prefs.get_value("options","display",0)
 head_steering=prefs.get_value("options","steering",true)
 quality=clampi(prefs.get_value("options","quality",Pacer.ULTRA),0,4)
 if web or test.has("webtest"):
  # Prior web saves wrote Ultra for everybody, including untouched settings.
  # Preserve explicit choices from the current settings screen.
  if quality==Pacer.ULTRA and !prefs.get_value("options","graphics_chosen",false):quality=Pacer.AUTO
  for arg in OS.get_cmdline_user_args():
   if arg.begins_with("quality="):
    var preset=Pacer.MODES.find(arg.trim_prefix("quality=").capitalize())
    if preset>=0:
     quality_link=true
     quality=preset
   if arg=="fps":frames.stats=true
 frames.choose(quality)
 assist=prefs.get_value("options","assist",false)
 apply_graphics()
 get_window().size_changed.connect(func():frames.resized=.24)
 ui=preload("res://src/hud.gd").new()
 ui.game=self
 add_child(ui)
 if (test.is_empty() or test.has("title")) and !prefs.get_value("story","arrival",false):
  arrival=Prologue.ARRIVAL
 load_level(-1)
 if test.has("scene") and test.size()>=4:load_level(int(test[1]))
 if test.has("trial"):call_deferred("trial")
 if test.has("check"):call_deferred("check_game")
 if test.has("atlas"):call_deferred("atlas")
 if test.has("reel"):call_deferred("record_reel")
 if test.has("hunt") or test.has("huntcheck") or test.has("huntreel"):call_deferred("probe_hunt")
 if test.has("bench") and test.size()>=4:call_deferred("benchmark")

const Course=preload("res://src/course.gd")
const Relics=preload("res://src/relics.gd")
const Pack=preload("res://src/pack.gd")
const Prologue=preload("res://src/prologue.gd")
var arrival=.0
var intro
var opening_pending=false
var sound=preload("res://src/resonance.gd").new()
var ui
var prefs=ConfigFile.new()
var course
var hunt
var hunt_open=0
var hunt_choice=0
var pack
var relics
var state="menu"
var return_to="menu"
var stage=-1
var tier=0
var endless=false
const Wild=preload("res://src/wild.gd")
var entry=0
var landings=0
var step_mask=0
var step_pending=-1
var step_pulse=0.
var turns_done=0
var clean_meters=0.
var best_clean=0
var catches=0
var climbing_out=false
var just_wrapped=false
var cave_fill=0.
var day_key=0.
var rim=OmniLight3D.new()
var unlocked=0
var chosen=0
var ready_delay=0.
var s=0.
var x=0.
var y=0.
var speed=0.
var lateral=0.
var vy=0.
var ground=true
var jumps=0
var jump_buf=0.
var dash_buf=0.
var paws=[]
var reach=0.
var flight=0.
var launched=false
var ridge_air=false
var dash=0.
var cooldown=0.
var howl=0.
var spirit=0.
var glide=false
var rear=false
var previous_rear=false
var slide=0.
var aim=Vector2.ZERO
var look=Vector2.ZERO
var idle=0.
var shot=0.
var shake=0.
var stomp=0.
var hit=0.
var safety=0.
var gap=100.
var danger=0.
var storm_speed=0.
var elapsed=0.
var score=0
var combo=0
var chain=0.
var kills=0
var attempts=0
var checkpoint=0
var saved=[]
var note=""
var note_left=0.
var lost_reason=""
var next_hazard
var target
var confirmed=0.
var current_t=0.
var crown=36
var attacking=0.
var lock_lane=0.
var attack_cd=0.
var killer=null
var sun_color=Vector3.ONE
var air=Vector3.ONE
var base=Vector3.ONE
var night=0.
var sensitivity=.92
var motion=1.
var hud_mode=0
var quality=2
var assist=false
var assisted=false
var frozen=false
var loading=-2
var fov=68.
var jump_down=false
var firing=false
var abyss=0.
var low=false
var to_shoot=false
var best=false
var stars=0
var bonus=0
var death_time=0.
var speed_peak=0.
var test_counter=0
func save_game():
 if not test.is_empty():return
 prefs.set_value("story","open",unlocked)
 prefs.set_value("hunt","open",hunt_open)
 prefs.set_value("options","sound",sound.master)
 prefs.set_value("options","music",sound.music)
 prefs.set_value("options","mouse",sensitivity)
 prefs.set_value("options","motion",motion)
 prefs.set_value("options","display",hud_mode)
 prefs.set_value("options","steering",head_steering)
 if !quality_link:prefs.set_value("options","quality",quality)
 prefs.set_value("options","assist",assist)
 prefs.set_value("options","fullscreen",get_window().mode!=Window.MODE_WINDOWED)
 prefs.save("user://pack.cfg")
func choose_graphics(index:int,shortcut=false):
 quality_link=false
 quality=posmod(index,Pacer.MODES.size())
 frames.choose(quality,shortcut)
 prefs.set_value("options","graphics_chosen",true)
 apply_graphics()
func apply_graphics():
 if state=="run":frames.change_frame=Engine.get_process_frames()
 var vp=get_viewport()
 var grade=frames.level
 frames.scale=frames.resolution(get_window().size,native_renderer)
 vp.scaling_3d_scale=frames.scale
 var temporal=native_renderer and grade>=2 and frames.scale<.99
 vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2 if temporal else Viewport.SCALING_3D_MODE_BILINEAR
 vp.mesh_lod_threshold=[2.8,2.1,1.45,1.][grade]
 if shutter:shutter.enabled=grade>=2
 if native_renderer:
  env.ssao_enabled=grade>=2
  vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if grade>0 and !temporal else Viewport.SCREEN_SPACE_AA_DISABLED
 env.glow_enabled=(native_renderer and grade>=1) or grade==3
 sun.shadow_enabled=(native_renderer and grade>=1) or grade>=2
 var cascades=native_renderer and grade==3
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if cascades else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.directional_shadow_split_1=.1 if cascades else .238
 sun.directional_shadow_max_distance=[38.,53.,76.,123. if cascades else 97.][grade]
 if sun.shadow_enabled:
  var pixels=([1024,2048,4096,8192] if native_renderer else [1024,1536,2048,4096])[grade]
  RenderingServer.directional_shadow_atlas_set_size(pixels,false)
 post.set_shader_parameter("ultra",grade>=2 if native_renderer else grade==3)
 post.set_shader_parameter("grade",grade)
 models.level=grade
 if is_instance_valid(course):budget_scene()
func budget_scene():
 if !course or DisplayServer.get_name()=="headless":return
 var grade=frames.level
 # Only visit the batches when changing presets or loading a new stage.
 for node in course.find_children("*","GeometryInstance3D",true,false):
  if !node.has_meta("reach"):
   if node.visibility_range_end<=.0:continue
   node.set_meta("reach",node.visibility_range_end)
  var end=node.get_meta("reach")
  var minimum=65. if end>120. else 36.
  node.visibility_range_end=clampf(end*[.43,.61,.87,1.][grade],minimum,end)
 if pack:pack.budget(grade)
func monitor():
 var live=state in ["run","ready"]
 var visible=live or stage<0 or state=="intro"
 var peak=frames.run_peak
 var count=frames.long_frames
 var changed=frames.tick(visible,state=="run")
 if frames.long_frames>count and (count==0 or frames.run_peak>peak):
  mark_slow_frame()
 if changed:apply_graphics()
func mark_slow_frame():
 # Local, per-attempt context only. Most frames never allocate a string.
 var location="%d m"%roundi(s)
 if hunt:
  frames.peak_position=hunt.body.p
  location="X %d   Z %d"%[roundi(hunt.body.p.x),roundi(hunt.body.p.y)]
 var action="Running" if speed>1. else "Still"
 if Engine.get_process_frames()-frames.change_frame<=1:action="Graphics change"
 elif hunt and Input.is_key_pressed(KEY_TAB):action="Map"
 elif hunt and hunt.pivot_age<.23:action="Quick turn"
 elif dash>.0:action="Dash"
 elif wall_side:action="Wall run"
 elif shot>.0:action="Cast"
 elif slide>.1:action="Slide"
 elif !ground:action="Airborne"
 frames.peak_info="%s   /   %s   /   %s   /   %s"%[ui.format_time(elapsed),location,action,frames.LEVELS[frames.level]]
func prepare_render():
 if stage<0 or !((!native_renderer and test.is_empty()) or web or test.has("preflight")):return
 if DisplayServer.get_name()=="headless":return
 warmup=preload("res://src/warmup.gd").new()
 warmup.prepare(self)
 ui.queue_redraw()
func warmed()->bool:
 if !warmup:return true
 if !warmup.advance(self):return false
 warmup=null
 ready_delay=.12
 frames.reset_window(.31)
 return true
func lens(exposure:float,focus:float,iris:float,charge:float):
 if shutter:
  shutter.values=Vector4(exposure,focus,iris,charge)
  return
 # Reproject this frame into the last view. A cut always has zero exposure.
 var view=camera.global_transform
 var relative=last_view.affine_inverse()*view
 last_view=view
 post.set_shader_parameter("previous_view",Projection(relative))
 post.set_shader_parameter("lens",Vector3(exposure,maxf(.21,focus),iris))
func switch(mode):
 if mode!="menu":finish_arrival()
 if mode=="ready":frames.start_attempt()
 if mode in ["run","ready"]:frames.last=0
 state=mode
 ui.focus=0
 ui.buttons.clear()
 firing=false
 to_shoot=false
 jump_buf=0.
 jump_down=false
 dash_buf=0.
 ready_delay=.14
 var desired=Input.MOUSE_MODE_CAPTURED if state in ["run","ready","intro"] and test.is_empty() else Input.MOUSE_MODE_VISIBLE
 if desired==Input.MOUSE_MODE_VISIBLE:had_pointer=false
 if Input.mouse_mode!=desired:Input.mouse_mode=desired
func next_trail():
 return chosen if prefs.has_section_key("score","4") else unlocked
func intro_seen():
 return prefs.get_value("story","intro",false)
func prepare_chase(which,replay=false):
 prepare(which,replay or !intro_seen())
func prepare(which,film=false):
 loading=which
 opening_pending=film
 switch("load")
func finish_arrival():
 if arrival<=0.:return
 arrival=0.
 prefs.set_value("story","arrival",true)
 save_game()
func finish_intro(mark_seen=true):
 if !intro:return
 intro.close(self)
 intro=null
 if mark_seen and !intro_seen():
  prefs.set_value("story","intro",true)
  save_game()
 switch("ready")
 update_view(0.,true)
 frames.reset_window(.31)
 ui.queue_redraw()
func save_free():
 if !endless:return
 var record=prefs.get_value("wild","clean",0)
 var highest=prefs.get_value("wild","steps",0)
 if landings>highest:prefs.set_value("wild","steps",landings)
 if best_clean>record:
  prefs.set_value("wild","clean",best_clean)
 if best_clean>record or landings>highest:save_game()
func usage_distance():
 return s+turns_done*course.distance-(float(Wild.ENTRIES[entry][0]) if endless else 0.)
func choose_entry(dir):
 if !endless or state!="ready":return
 entry=posmod(entry+dir,Wild.ENTRIES.size())
 sound.play("tick",.39,1.+entry*.04)
 restart()
 ui.queue_redraw()
func load_level(which):
 var film=opening_pending and which>=0 and which<5
 opening_pending=false
 save_free()
 if course:
  remove_child(course)
  course.queue_free()
  course=null
 if which>=0:
  if frames.enter_course():apply_graphics()
 else:frames.reset_window(.46)
 endless=which==5
 hunt=null
 if which>=6:
  stage=which-6
  tier=4
  hunt_choice=stage
  attempts=0
  assisted=assist
  hunt=preload("res://src/hunt/domain.gd").new()
  course=hunt
  add_child(course)
  hunt.build(self)
  budget_scene()
  prepare_render()
  return
 tier=4 if endless else which
 stage=0 if endless else which
 course=Course.new()
 add_child(course)
 course.build(models,stage,endless)
 pack=Pack.new(models,course)
 relics=null
 if stage>=0:relics=Relics.new(models,course)
 var palette=[
  [Vector3(.05,.123,.382),Vector3(.496,.344,.243),Vector3(1.,.529,.192),.0,.329,.126],
  [Vector3(.037,.137,.31),Vector3(.44,.64,.75),Vector3(.95,.89,.69),.0,-.49,.34],
  [Vector3(.155,.064,.267),Vector3(.74,.27,.21),Vector3(1.,.326,.102),.05,.28,.132],
  [Vector3(.009,.017,.058),Vector3(.042,.137,.21),Vector3(.21,.65,.97),1.,-.34,.28],
  [Vector3(.041,.055,.16),Vector3(.43,.164,.245),Vector3(1.,.29,.2),.43,.31,.19],
  [Vector3(.05,.132,.29),Vector3(.63,.46,.41),Vector3(1.,.595,.29),.0,.196,.172]
 ][stage]
 base=palette[0]
 air=palette[1]
 sun_color=palette[2]
 night=palette[3]
 var dir=Vector3(palette[4],palette[5],-1.).normalized()
 sun.look_at(-dir)
 sky.set_shader_parameter("sun",dir)
 sky.set_shader_parameter("night",night)
 sky.set_shader_parameter("mountain",load("res://art/range%d.png"%(1 if stage in [1,3] else 0)))
 sky.set_shader_parameter("offset",-.132 if stage==0 else 0. if stage<0 else .07)
 sun.light_color=Color(sun_color.x,sun_color.y,sun_color.z).linear_to_srgb()
 env.ambient_light_color=[Color("96a4d7"),Color("97b8df"),Color("a98fca"),Color("739be2"),Color("978aca"),Color("a2b9ef")][stage]
 attempts=0
 assisted=assist
 saved=[0,0.,0,0,0.,0.,36]
 checkpoint=0
 retry()
 if stage<0:
  sound.track("summit")
  switch("menu")
 else:
  if !endless:chosen=stage
  if film:
   intro=Prologue.new(self)
   switch("intro")
  else:
   sound.track(trail_score())
   switch("ready")
 update_view(.016,true)
 budget_scene()
 prepare_render()
func trail_score():
 return "chase" if stage<3 or test.has("reel") else "eclipse"
func retry():
 if hunt:
  hunt.begin(false)
  return
 save_free()
 turns_done=0
 clean_meters=0.
 best_clean=0
 catches=0
 reset_steps()
 climbing_out=false
 just_wrapped=false
 if endless:relics.weave(0)
 s=float(Wild.ENTRIES[entry][0]) if endless else saved[0]
 elapsed=saved[1]
 score=saved[2]
 kills=saved[3]
 spirit=saved[4]
 speed_peak=saved[5]
 crown=saved[6]
 x=0.
 reset_motion()
 y=course.floor_at(0.,s)
 vy=0.
 speed=0.
 lateral=0.
 slide=0.
 dash=0.
 cooldown=0.
 howl=0.
 safety=0.
 aim=Vector2.ZERO
 look=aim
 gap=115. if stage==0 else 96.
 storm_speed=[31.6,32.9,34.6,35.7,36.8,0.][stage]
 combo=0
 chain=0.
 hit=0.
 shake=0.
 stomp=0.
 shot=0.
 confirmed=0.
 attack_cd=0.
 attacking=0.
 ground=true
 jumps=0
 abyss=0.
 danger=0.
 glide=false
 rear=false
 note_left=0.
 next_hazard=null
 target=null
 killer=null
 current_t=elapsed
 death_time=0.
 reach=0.
 flight=0.
 launched=false
 ridge_air=false
 pack.reset()
 if relics:
  relics.reset(s)
  relics.boss_stage=floori((36-crown)/12.)
  relics.display(s,current_t)
  switch("ready")
  update_view(0.,true)
func restart():
 if hunt:
  attempts=0
  assisted=assist
  hunt.begin(true)
  return
 assisted=assist
 saved=[0,0.,0,0,0.,0.,36]
 checkpoint=0
 attempts=0
 retry()
func toast(msg,seconds=1.):
 note=msg
 note_left=seconds
func activate():
 switch("run")
 sound.play("howl",.21,.95)
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():shutdown()
 if test.is_empty() and what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_OUT]:
  var background=what==NOTIFICATION_APPLICATION_FOCUS_OUT
  frames.reset_window()
  if web:AudioServer.set_bus_mute(0,background)
  if background and state=="intro":finish_intro(false)
  if background and state in ["run","ready"]:pause_game()
func pause_game():
 save_free()
 return_to=state
 switch("pause")
func _input(ev):
 if not ui:return
 if frozen:return
 if warmup:return
 var click=ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT
 var down=ev is InputEventKey and ev.pressed and !ev.echo
 if arrival>.35 and ev is InputEventMouseMotion:return
 if arrival>0. and (click or down):
  var hidden=arrival>.35
  finish_arrival()
  update_view(0.,true)
  ui.queue_redraw()
  if (click and hidden) or (down and ev.keycode==KEY_ESCAPE):return
 if state=="intro":
  if click or (down and ev.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_W,KEY_UP]):
   finish_intro()
   if down and ev.keycode in [KEY_W,KEY_UP]:activate()
   return
  if !down or ev.keycode not in [KEY_P,KEY_V,KEY_F11]:return
 if down:
  if ev.keycode==KEY_V:
   frames.stats=!frames.stats
   ui.queue_redraw()
   return
  if ev.keycode==KEY_G and hunt and state in ["run","ready","pause","won"]:
   hunt.ghost.toggle()
   ui.queue_redraw()
   return
  if ev.keycode==KEY_P:
   choose_graphics(frames.previous if quality in [Pacer.PERFORMANCE,Pacer.LOW] else Pacer.PERFORMANCE,true)
   save_game()
   frames.notice="GRAPHICS    /    "+frames.label().to_upper()
   frames.notice_age=2.3
   ui.queue_redraw()
   return
  if ev.keycode==KEY_F11:
   toggle_full()
   save_game()
   return
  if ev.keycode==KEY_ESCAPE:
   if state in ["run","ready"]:pause_game()
   else:ui.back()
   return
  if state in ["run","ready"]:
   match ev.keycode:
    KEY_LEFT,KEY_RIGHT:
     if state=="ready" and endless:choose_entry(1 if ev.keycode==KEY_RIGHT else -1)
    KEY_R:
     if ev.shift_pressed or endless:restart()
     else:
      attempts+=1
      retry()
     return
    KEY_SPACE:
     if state=="ready":activate()
     jump_buf=.171
    KEY_E:
     if hunt and stage>0:
      if state=="ready":activate()
      hunt.bells.request=.18
     else:dash_buf=.15
    KEY_X:
     if hunt:hunt.flip()
    KEY_Q:power()
    KEY_H:
     hud_mode=(hud_mode+1)%3
     save_game()
    KEY_W,KEY_UP,KEY_ENTER:
     if state=="ready":activate()
  elif ready_delay<=0.:ui.key(ev.keycode)
 if state in ["run","ready"]:
  if web and ev is InputEventMouseButton and ev.pressed and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
   Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
   return
  if ev is InputEventMouseMotion and (state=="run" or hunt) and !rear:
   var delta_px=ev.screen_relative
   if delta_px==Vector2.ZERO:delta_px=ev.relative
   if hunt:
    if absf(delta_px.x)>=2.:hunt.pivot_side=signf(delta_px.x)
    aim+=delta_px*.00221*sensitivity
    aim.y=clampf(aim.y,-1.469,1.459)
   else:
    aim+=delta_px*Vector2(.00217,.00196)*sensitivity
    aim=aim.clamp(Vector2(-1.57,-.91),Vector2(1.57,.86))
   idle=0.
  if ev is InputEventMouseButton:
   if ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
    choose_entry(1 if ev.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
   if ev.button_index==MOUSE_BUTTON_LEFT:
    firing=ev.pressed
    if firing:to_shoot=true
   if ev.button_index==MOUSE_BUTTON_RIGHT and ev.pressed:dash_buf=.16
   if ev.button_index==MOUSE_BUTTON_MIDDLE and ev.pressed and hunt and stage>0:
    hunt.bells.request=.18
 else:
  if ev is InputEventMouseMotion:ui.hover(ev.position)
  if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT and ready_delay<=0.:ui.click(ev.position)
func toggle_full():
 var win=get_window()
 win.mode=Window.MODE_WINDOWED if win.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
func power():
 if spirit<100. or state!="run":return
 spirit=0.
 howl=3.
 gap=minf(148.,gap+28.)
 sound.play("howl",.48)
 sound.play("rush",.69)
 toast("HOWL",1.35)
func reward(points,energy):
 combo=mini(12,combo+1)
 chain=4.45
 score+=roundi(points*mult())
 spirit=minf(100.,spirit+energy)
 gap=minf(148.,gap+1.8)
 speed=minf(maxf(51.,speed),speed+1.49)
 add_flow(clampf(energy*.81,1.35,13.))
func mult():return 1.+floorf(combo/3.)*.5
func hurt(label):
 if safety>0. or howl>0. or dash>0.:return
 if endless:
  clean_meters=0.
  step_pending=-1
  catches+=1
 sound.play("hit",.58 if endless else .82)
 hit=1.
 shake=.81
 safety=.73
 combo=0
 chain=0.
 spirit=maxf(0.,spirit-13.)
 speed*=.65 if endless else .51
 flow*=.19
 rally=false
 cut=0.
 gap-=23. if assist else 43.
 toast(label,.97)
func fail(label):
 if state!="run":return
 lost_reason=label
 attempts+=1
 sound.play("lost",.84)
 switch("lost")
 death_time=0.
func complete():
 if stage==4 and crown>0:
  fail("The storm crown survived")
  return
 bonus=roundi(maxf(0.,course.distance/27.-elapsed)*150.+gap*4)
 score+=bonus
 stars=1+int(attempts==0)+int(elapsed<course.distance/34. and attempts==0)
 if assisted:stars=1
 var old=prefs.get_value("score",str(stage),0)
 best=score>old
 prefs.set_value("score",str(stage),maxi(old,score))
 prefs.set_value("stars",str(stage),maxi(stars,prefs.get_value("stars",str(stage),0)))
 prefs.set_value("time",str(stage),minf(elapsed,prefs.get_value("time",str(stage),9999.)))
 unlocked=maxi(unlocked,mini(stage+1,4))
 save_game()
 sound.play("chime",.83)
 sound.play("howl",.32)
 switch("won")
func _process(delta):
 if warmup and !warmed():
  ui.queue_redraw()
  return
 if test.is_empty() or test.has("webtest"):monitor()
 # Keep the score and pictures together on low-refresh displays. The
 # more conservative integration limit still applies to gameplay.
 var dt=minf(.15 if state=="intro" else .052,delta)
 clock+=dt
 ready_delay-=dt
 if web and state in ["ready","run"]:
  if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:had_pointer=true
  elif had_pointer:pause_game()
 if state=="load":
  if ready_delay<=0:load_level(loading)
  return
 if state=="intro":
  if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
   finish_intro()
   activate()
   dt=minf(dt,.052)
  elif intro.advance(self,dt):finish_intro()
  else:
   current_t+=dt
   update_view(dt)
 if state=="ready" and ready_delay<=0 and (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)):activate()
 if hunt and state=="ready" and ready_delay<=0. and (firing or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D)):
  var cast=firing
  activate()
  firing=cast
  to_shoot=cast
 if state=="run":
  var steer=float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
  var throttle=Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
  var brake=Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
  jump_down=Input.is_key_pressed(KEY_SPACE)
  rear=Input.is_key_pressed(KEY_C)
  focus_held=Input.is_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_XBUTTON1)
  free_look=Input.is_key_pressed(KEY_ALT)
  low=Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_CTRL)
  if hunt:hunt.drive(dt,Vector2(steer,float(brake)-float(throttle)))
  else:run(dt,steer,throttle or test.has("scene"),brake)
 elif stage<0:
  current_t+=dt
  if arrival>0.:
   if arrival<=dt:finish_arrival()
   else:arrival-=dt
  update_view(dt)
 elif state=="lost":
  death_time+=dt
  post.set_shader_parameter("danger",minf(2.,death_time*2.5))
 elif state=="ready":
  current_t+=dt
  if hunt:hunt.preview(dt)
  else:update_view(dt)
 sound.mix_game(self,dt)
 ui.queue_redraw()
 if test.has("scene") or test.has("photo"):capture()
# All clocks below the input layer are physical seconds. The shutter, mouse
# response and UI stay on the display clock even during a suspended leap.
var dilation=1.
var real_dt=.0167
var flow=0.
var fluid=0.
var friction=0.
var edge_lock=0.
var cut=0.
var apex=0
var lean=0.
var slip=0.
var pressing=0.
var stride_mix=0.
var head_turn=0.
var head_pitch=0.
var nod=0.
var nod_rate=0.
var lunge=0.
var crush=0.
var muzzle
var runner
var free_look=false
var in_focus=false
var focus_held=false
var salutation=0.
var steer_value=0.
var turn_input=0.
var head_steering=true
var rally=false
var kick=0.
# A rock face with a warm mineral seam can be used as a high route.
# Attach only on a deliberate jump toward the wall. Letting go kicks out.
var wall_side=0
var wall_roll=0.
var wall_time=0.
var wall_hold=0.
var last_ground=0.
var impact_speed=0.
var coil=0.
var tucked=false
var grip_window=.0
var spring_time=0.
var shelf_touch=false
var jump_pitch=0.
var ledge_cool=.0
func stop_wall(release=true):
 var d=wall_side
 var plant_time=wall_time
 wall_side=0
 wall_hold=.69
 wall_time=0.
 if !release:return
 kick=d
 vy=10.31 if !low else -13.64
 lateral=-d*16.4
 jump_buf=0.
 flight=.0
 if !low:
  reward(145,5.)
  if plant_time>.37:
   speed=minf(57.,speed+2.88)
   lunge=.73
   coil=.7
   add_flow(5.)
   toast("KICK OFF",.54)
  sound.play("leap",.59,1.132)
func begin_wall(direction):
 wall_side=direction
 wall_time=.0
 jumps=1
 ground=false
 launched=false
 glide=false
 flight=0.
 abyss=0.
 vy=4.49
 speed=maxf(41.,speed)
 jump_buf=0.
 reward(137,6.)
 sound.play("rush",.54,1.24)
 toast("WALL RUN",.74)
func walls(dt,steer):
 var wall=course.wall_at(s)
 var push=(steer+.72*aim.x)*wall
 wall_hold=maxf(0.,wall_hold-dt)
 if wall_side!=0 and (wall_side!=wall or !jump_down or wall_time>2.49 or low or steer*wall_side<-.36):
  stop_wall()
 if wall!=0 and !ridge_air and wall_side==0 and wall_hold<=.0 and !low and speed>19.3:
  var engage=jump_buf>.0 and x*wall>4.19
  if !ground and jump_down and x*wall>4.77 and push>.48 and y-course.floor_at(x,s)>0.:engage=true
  if engage and push>=-.1:begin_wall(wall)
 if wall_side!=0:
  wall_time+=dt
  var old=x
  x=lerpf(x,wall_side*6.68,1.-exp(-dt*10.2))
  lateral=(x-old)/maxf(.0001,dt)
  y=lerpf(y,course.floor_at(x,s)+3.59+.19*sin(s*.29),1.-exp(-dt*8.8))
  var beat=floori(wall_time*6.2)
  if beat!=floori((wall_time-dt)*6.2):
   var p=course.base_at(s+1.,wall_side*7.81)
   p.y=y+.14
   pack.mist_burst(p,4,.69,course.frame(s)*Vector3(-wall_side*2.,.5,2.))
   score+=32
   sound.play("paw",.47,1.47)
  speed=move_toward(speed,52.8,dt*18.)
  add_flow(dt*9.)
 wall_roll=lerpf(wall_roll,wall_side,1.-exp(-dt*9.05))
var branch=0
func reset_motion():
 branch=0
 stop_wall(false)
 wall_roll=0.
 wall_hold=0.
 last_ground=0.
 impact_speed=0.
 coil=0.
 tucked=false
 grip_window=.0
 spring_time=.0
 shelf_touch=false
 jump_pitch=.0
 ledge_cool=.0
 lean=0.
 slip=0.
 pressing=0.
 stride_mix=0.
 head_turn=0.
 head_pitch=0.
 nod=0.
 nod_rate=0.
 crush=0.
 lunge=0.
 in_focus=false
 free_look=false
 focus_held=false
 salutation=0.
 steer_value=0.
 turn_input=0.
 cut=0.
 apex=0
 flow=0.
 fluid=0.
 friction=0.
 edge_lock=0.
 dilation=1.
 idle=6.
 real_dt=1./60.
 rally=false
 kick=0.
 previous_rear=false
 fov=63.
func cushion():
 # A short compression can start just before or just after contact.
 if tucked or impact_speed<7. or speed<21.:return
 tucked=true
 slide=maxf(.76,slide)
 speed=minf(56.,speed+3.66)
 reward(110,4)
 lunge=.53
 coil=.82
 sound.play("rush",.292,.79)
 toast("SOFT LANDING",.68)
func rhythm(dt):
 # Only manual focus changes the clock. The lead wolf can look back
 # without rotating or zooming the player's view.
 in_focus=focus_held and spirit>1. and !rear
 if in_focus:spirit=maxf(0.,spirit-dt*19.)
 salutation=.0
 if stage==0 and !endless and s<90. and !rear and attempts==0 and speed>16.:
  salutation=smoothstep(44.,57.,s)*(1.-smoothstep(69.,79.,s))
 dilation=lerpf(dilation,.32 if in_focus else 1.,1.-exp(-dt*13.6))
func add_flow(n):
 var old=flow
 flow=clampf(flow+n,0.,100.)
 if old<75. and flow>=75. and !rally:
  rally=true
  sound.play("boost",.61,1.12)
  toast("IN FLOW",.84)
func carve(dt,steer,throttle,brake):
 var bend=course.bend(s)
 var k=minf(1.,absf(bend)*60.)
 var direction=signf(bend)
 var view_steer=0.
 if head_steering and !free_look and !rear and !in_focus:
  view_steer=sin(aim.x)*maxf(.28,1.-float(firing)*.70)
 var intent=clampf(steer+view_steer*1.75,-1.,1.)
 steer_value=steer
 turn_input=intent
 var strong=0. if !ground else clampf(intent*direction*1.9,0.,1.)
 var tuck=1. if low and ground else 0.
 var grip=.64 if assist else 1.
 # Lateral slip is inertial. Leaning into the turn gives the paws purchase.
 var outward=-bend*speed*speed*grip*(.346 if grip_window>.0 else 1.)*(.129+.056*tuck)*(1.-.69*strong)
 slip=lerpf(slip,outward,1.-exp(-dt*(8.6 if ground else 4.7)))
 var pace=clampf(speed*.66,6.,18.6)
 var push=steer*pace+view_steer*minf(speed,35.)
 if dash>0.:push*=1.24
 var target_x=clampf(push+slip,-23.,23.)
 var spread=course.fork_amount(s)
 var limit=7.24+spread*7.01
 var edge=absf(x)
 var buffer=smoothstep(limit-1.39,limit+.18,edge)
 var towards=signf(x)
 if target_x*towards>0.:target_x*=1.-.85*buffer
 target_x-=towards*buffer*(0. if !ground else 2.52)
 if wall_side!=0:target_x=0.
 var control=13.6 if ground else 11.3 if grip_window>0. else 7.8
 if slide>.1:control*=.72
 lateral=lerpf(lateral,target_x,1.-exp(-dt*control))
 var traverse=clampf(absf(lateral)/maxf(16.,speed),0.,.69)
 var forward=sqrt(1.-traverse*traverse)
 # Inner trajectories physically cover less distance around a bend.
 s+=speed*forward*dt/clampf(1.-bend*x,.84,1.16)
 # Diverging trails carry the local line outward. Once the ridge rises
 # between them, a turn toward the other path rides its inside edge.
 var opening=course.fork_amount(s)
 if branch==0 and opening>.072:
  branch=int(signf(x))
  if absf(x)<.62:
   branch=int(signf(intent)) if absf(intent)>.05 else int(signf(course.fork_at(s)))
 if branch!=0:
  x+=branch*(opening-spread)*6.71
  if opening<.015:branch=0
 limit=7.24+7.01*opening
 x=clampf(x+lateral*dt,-limit,limit)
 if branch!=0:
  if opening<.208 and opening>=spread and x*branch<-.04:branch=-branch
  var inside=5.78*opening*smoothstep(.19,.39,opening)
  if x*branch<inside and inside>.0:
   x=branch*inside
   if lateral*branch<0.:lateral=0.
 if absf(x)>.999*limit and signf(lateral)==towards:lateral=0.
 if absf(x)>limit-.29 and ground and absf(intent)>.2:
  if edge_lock<=0.:
   friction=.25
   shake=maxf(shake,.19)
   edge_lock=.95
  if !brake:speed=maxf(9.,speed-dt*(3. if strong>.6 else 10.))
 edge_lock=maxf(0.,edge_lock-dt)
 friction=maxf(0.,friction-dt)
 # A planted arc, with the correct lean or a late across-trail cut,
 # maintains flow. Running straight washes out onto the snowbank.
 while apex<course.hairpins.size():
  var corner=course.hairpins[apex]
  if s<corner[0]:break
  if s<=corner[1]:
   if speed>26. and throttle and !brake and ground:
    if intent*corner[2]>.16:cut+=dt*(1.+tuck*.57)
    elif x*corner[2]>1.5:cut+=dt*.33
   break
  if cut>.275 and absf(x)<6.27:
   reward(150+int(cut*74.),9)
   add_flow(7.)
   if note_left<.01:toast("CARVE",.66)
  cut=0.
  apex+=1
 var bank=clampf(bend*41.,-1.,1.)
 var wanted=bank*.105+intent*.069+lateral*.0029
 if !ground:wanted*=.63
 lean=lerpf(lean,wanted,1.-exp(-dt*8.7))
func cross_seam():
 var previous=course.at(s,x)
 s-=course.distance
 var translate=course.at(s,x)-previous
 y+=translate.y
 turns_done+=1
 just_wrapped=true
 # Keep stride, head rotation, combo, inertia and score on the same clock.
 apex=0
 pack.rebase(translate,course.distance)
 relics.weave(turns_done)
 relics.reset(s)
 save_free()
 reset_steps()
func reset_steps():
 landings=0
 step_mask=0
 step_pending=-1
 step_pulse=0.
func cross_step(last):
 # Tag the far lip in flight. Each floe must actually be touched.
 # Gliding over two earns only the second. A rescue clears the attempt.
 for i in Wild.STEPS.size():
  var a=Wild.STEPS[i][0]
  if a>s:break
  if a>last:step_pending=-1
  var b=a+Wild.STEPS[i][2]
  if b>last and b<=s and jumps>0 and !climbing_out and !ground:
   # Sample clearance at the lip, before a dive integrates an entire
   # render frame into the snow. Deep contacts can be 1.5 m at 24 Hz.
   if y>=course.floor_at(x,b)-.61:step_pending=i
func plant_step():
 var bit=1<<step_pending
 step_pending=-1
 if step_mask&bit:return
 step_mask|=bit
 landings+=1
 step_pulse=.62
 var perfect=landings==Wild.STEPS.size()
 var scale=[0.,2.,4.,7.,9.,12.,14.,16.]
 sound.play("light",.53,pow(2.,(scale[landings-1]-5.)/12.))
 add_flow(6.)
 reward(1300 if perfect else 142,27 if perfect else 5)
 if perfect:
  sound.play("chime",.533,.96)
  toast("SKY STEPS    /    PERFECT",1.64)
 elif s>=Wild.STEPS[-1][0]:
  toast("SKY STEPS    /    %d OF %d"%[landings,Wild.STEPS.size()],1.42)
func run(dt,steer,throttle,brake):
 real_dt=dt
 rhythm(dt)
 dt*=dilation
 assisted=assisted or assist
 current_t+=dt
 elapsed+=dt
 chain=maxf(0.,chain-dt)
 if chain==0.:combo=0
 flow=maxf(0.,flow-dt*(19. if !throttle or speed<20. else 6.5 if chain==0. else .64))
 if flow<=52.:rally=false
 fluid=lerpf(fluid,flow*.01,1.-exp(-dt*4.1))
 dash=maxf(0.,dash-dt)
 cooldown=maxf(0.,cooldown-dt)
 howl=maxf(0.,howl-dt)
 safety=maxf(0.,safety-dt)
 hit=maxf(0.,hit-dt*2.25)
 shake=move_toward(shake,0.,dt*3.84)
 stomp=lerpf(stomp,0.,1.-exp(-dt*15.))
 shot=maxf(0.,shot-dt)
 confirmed=maxf(0.,confirmed-dt)
 note_left-=real_dt
 idle+=real_dt
 kick=move_toward(kick,0.,dt*2.58)
 if head_steering and idle>.48 and !free_look and !firing and !in_focus:
  var decay=1.-exp(-real_dt*(2.65 if idle<1. else 5.65))
  aim=aim.lerp(Vector2.ZERO,decay)
 if dash_buf>0 and cooldown==0. and tier>=1:
  dash=.306
  cooldown=1.82
  speed=61.
  if !ground:vy=maxf(1.,vy)
  sound.play("rush",.64)
  dash_buf=0.
  lunge=1.
 last_ground=maxf(0.,last_ground-dt)
 coil=move_toward(coil,0.,dt*3.96)
 grip_window=move_toward(grip_window,0.,dt)
 if ground and last_ground>.0 and low:cushion()
 walls(dt,steer)
 # A leap pressed just before touchdown should spring off the surface,
 # even when a second air jump would otherwise consume the input.
 var buffer_landing=jump_buf>0 and !ground and vy< -6. and !glide and course.pit(s)==null and y-course.floor_at(x,s)<1.13
 if jump_buf>0 and !buffer_landing and wall_side==0 and (ground or (jumps<2 and tier>=2 and !ridge_air) or (abyss>0 and abyss<.13 and jumps==0)):
  vy=11.21 if jumps==0 else 15.29
  if jumps>0:reward(45,2)
  if ground:
   flight=0.
   # A running wall plant on either bank gives a strong inward impulse.
   if branch==0 and course.fork_amount(s)<.001 and absf(x)>5.35 and speed>19. and !launched:
    kick=signf(x)
    vy=13.9
    lateral=-kick*20.3
    reward(90,4)
    toast("BANK KICK",.57)
   elif last_ground>0. and impact_speed>6. and speed>21.:
    var aligned=turn_input*course.bend(s)>.002
    speed=minf(57.,speed+(5.36 if aligned else 3.82))
    vy=13.74
    lunge=.86
    reward(123,5)
    grip_window=.37
    add_flow(5.)
    toast("REBOUND",.67)
   elif slide>.35 and pressing<.92:
    speed=minf(54.,speed+4.1)
    vy=13.79
    add_flow(6.)
    toast("BOUND",.54)
  # Holding jump lets the hind paws push out the full stride. A tap
  # clears a trunk and brings the pads down in time for a fast rebound.
  spring_time=.13 if jumps==0 else .093
  jump_pitch=.061 if jumps==0 else .046
  if ground and !course.gaps.is_empty():
   for rift in course.gaps:
    var edge=rift[0]-s
    if edge>=.0 and edge<10.4 and speed>20.:
     vy+=1.89
     speed=clampf(speed+3.66,39.4,57.)
     lunge=.49
     reward(130,5)
     add_flow(3.)
     toast("LIP LAUNCH",.55)
     break
  last_ground=.0
  nod_rate+=.29
  jumps+=1
  ground=false
  jump_buf=0.
  glide=false
  abyss=0.
  sound.play("leap",.65,.85 if jumps==1 else 1.36)
 dash_buf-=dt
 jump_buf-=dt
 var base_speed=35.4+stage*.71+fluid*7.28+float(rally)*2.85 if throttle else 12.
 if brake:base_speed=5.
 if low and ground:pressing+=dt
 else:pressing=0.
 if pressing>.73:base_speed-=minf(9.,(pressing-.73)*11.)
 if howl>0.:base_speed=55.5
 if dash>0.:base_speed=61.
 var accel=30. if brake else (42.1 if speed<24. else 27.8) if speed<base_speed else 10.9 if !throttle else 4.6
 if pressing>.89:accel=13.
 speed=move_toward(speed,base_speed,dt*accel)
 speed_peak=maxf(speed,speed_peak)
 gap=125. if endless else clampf(gap+(speed-storm_speed*(.79 if assist else 1.))*dt+minf(0.,(95.-gap)*.25)*dt,0.,148.)
 danger=1.-smoothstep(0.,78.,gap)
 if gap<=0.:
  fail("Overtaken by the avalanche")
  return
 var last=s
 carve(dt,steer,throttle,brake)
 if endless:
  clean_meters+=s-last
  best_clean=maxi(best_clean,floori(clean_meters))
  step_pulse=maxf(.0,step_pulse-dt)
  if s>=Wild.STEPS[0][0]:cross_step(last)
  if s>=course.distance:
   last-=course.distance
   cross_seam()
 var floor_y=course.floor_at(x,s)
 var hole=course.pit(s)
 var shelf=course.shelf_at(s,x) if hole else null
 if shelf and !climbing_out and y>=course.shelf_height(shelf,s,x)-1.12:
  hole=null
  floor_y=course.shelf_height(shelf,s,x)
 else:shelf=null
 if !hole:shelf_touch=shelf!=null
 ledge_cool=maxf(0.,ledge_cool-dt)
 if ground:
  if hole:
   ground=false
   vy=0.
   abyss=.001
   shelf_touch=false
  else:
   y=floor_y
 for drop in course.drops:
  if last<drop[0] and s>=drop[0]:
   # Staying low follows the snow down the face. Jumping off the lip
   # opens a fast high line with an explicit risk on the landing.
   if !ground and jumps==1 and flight<.324 and !low:
    vy=maxf(vy,6.9)
    spring_time=.0
    flight=.0
    ridge_air=true
    sound.play("suspend",.458,1.31)
    reward(480,16)
    speed=maxf(speed+3.7,39.)
    toast("PERFECT TAKEOFF",.78)
   elif ground:
    speed=minf(57.,maxf(speed,32.)+(6.91 if low else 2.36))
    if low:
     add_flow(8.)
     toast("FAST DESCENT",.66)
 if not ground and wall_side==0:
  if !jump_down or low or vy<=0.:spring_time=.0
  if spring_time>.0:
   vy+=minf(spring_time,dt)*34.6
   spring_time=maxf(0.,spring_time-dt)
  if low and glide:vy=minf(vy,-14.68)
  flight+=dt
  # Wind only supports a held glide over long open crevasses. Once
  # across, normal gravity applies even if the key is still held.
  glide=tier>=3 and jump_down and !low and vy<=.0 and jumps>0 and !ridge_air and hole!=null and hole[1]>28.
  if abyss>0.:abyss+=dt
  var gravity=103. if low else 78. if ridge_air else 51.
  if dash>.0 and !low:gravity*=.48
  var start_vy=vy
  vy=maxf(-71.,vy-gravity*dt)
  if glide:vy=maxf(vy,-2.34)
  if howl>0. and hole:vy=maxf(0.,vy)
  y+=(start_vy+vy)*.5*dt
  if hole and y<floor_y-2.25 and !climbing_out:
   if !endless and stage>0 and !assist:
    fail("Lost in the crevasse")
    return
   hurt("CAUGHT BY THE WIND" if endless or assist else "MISSED LEAP")
   ledge_cool=1.89
   sound.play("rush",.51,.79)
   climbing_out=true
   lunge=.83
   jumps=2
   flight=.0
   vy=12.8
   pack.mist_burst(course.at(s+1.83,x,.39),17,1.03)
  if climbing_out:
   if hole:
    speed=maxf(26.,speed)
    vy=maxf(vy,clampf((floor_y+1.53-y)*3.6,-.85,13.))
    y=move_toward(y,floor_y+1.38,dt*4.3)
   else:
    climbing_out=false
    vy=minf(.0,vy)
  # During a glide the paws reach below the body and can plant on the shelf.
  var paw_contact=.387 if shelf and glide and ledge_cool<=.0 else .0
  if not hole and y<=floor_y+paw_contact and vy<=0.:
   if shelf and !climbing_out and ledge_cool<=.0:
    ledge_cool=1.13
    reward(380,13)
    cooldown=.0
    toast("ICE STEP",.73)
    sound.play("chime",.32,1.37)
    if jump_down:jump_buf=.164
   elif abyss>.115 and y<floor_y-.52 and ledge_cool<=0.:
    ledge_cool=1.14
    if jump_down or jump_buf>0.:
     speed=maxf(17.,speed-.94)
     toast("CLAW UP",.68)
    else:
     hurt("MISSED LEAP")
   var deep=ridge_air
   last_ground=.177
   impact_speed=-vy
   tucked=false
   if step_pending>=0 and !shelf:plant_step()
   if low:cushion()
   elif deep:add_flow(7.)
   crush=1. if deep else .56
   nod_rate-=.98 if deep else .54
   ground=true
   flight=0.
   launched=false
   ridge_air=false
   jumps=0
   abyss=0.
   glide=false
   stomp=clampf(-vy*.014,.08,.29)
   sound.play("land",.87 if deep else .53,.84 if deep else 1.16)
   vy=0.
   y=floor_y
 slide=move_toward(slide,1. if low and ground else 0.,dt*9.)
 relics.attack=attacking
 relics.display(s,current_t)
 relics.tick(dt)
 update_view(dt)
 aim_and_fire()
 interact(dt,last,floor_y)
func reticle():
 var size=get_viewport().get_visible_rect().size
 return size*.5
func get_target(pos,rad,priority=0.):
 if camera.is_position_behind(pos):return 10.
 var projected=camera.unproject_position(pos)
 var miss=projected.distance_to(reticle())/get_viewport().get_visible_rect().size.y
 return miss/(rad+.45/maxf(4.,camera.position.distance_to(pos)))+priority
func aim_and_fire():
 target=null
 if rear:return
 var closest=1.
 var dest=camera.position+camera.project_ray_normal(reticle())*98.
 for it in relics.active:
  if it.gone or it.s-s<.16 or it.s-s>120. or it.type not in ["eye","wall"]:continue
  var point=it.node.position+(it.node.basis*Vector3(0,1.79,1.16) if it.type=="wall" else Vector3.ZERO)
  var d=get_target(point,.145 if assist else .097,(it.s-s)*.0015)
  if d<closest:
   closest=d
   target=it
   dest=point
 if stage==4 and crown>0 and relics.boss.visible:
  var d=get_target(relics.boss.position,.162 if assist else .106,.06)
  if d<closest and relics.boss_fall<.4:
   target="boss"
   dest=relics.boss.position
 if (firing or to_shoot) and shot<=0.:
  to_shoot=false
  shot=.077 if howl>0 else .143
  var offset=Vector3((.32 if int(elapsed*7)%2 else -.32),-.27,-.73)
  var src=camera.position+camera.basis*offset
  relics.ray(src,dest,"wind",.057)
  nod_rate+=.083
  sound.play("shot",.344)
  if target!=null:
   confirmed=.152
   relics.burst(dest,"gold",6)
   if target is String:
    crown=maxi(0,crown-1)
    score+=55
    if crown%12==0:
     relics.boss_stage=floori((36-crown)/12.)
     relics.boss_fall=1.13
     relics.burst(dest,"red",38)
     pack.mist_burst(dest,22,2.3)
     if killer==null:attacking=0.
     sound.play("cry",.51,.77)
     reward(390,12)
    if crown==0:
     relics.boss.visible=false
     reward(1850,50)
     relics.burst(dest,"gold",85)
     sound.play("chime",.71)
     toast("CROWN SHATTERED",2.)
   else:
    target.hp-=1
    if target.hp<=0:destroy(target)
 if stage==4 and crown==0:
  relics.boss.visible=false
  if killer==null:attacking=0.
func destroy(it):
 it.gone=true
 it.node.visible=false
 if it.type=="wall":relics.shatter(it)
 pack.mist_burst(it.node.position,11,1.55)
 relics.burst(it.node.position+Vector3.UP*.42,"red",26)
 kills+=1
 reward(240,16)
 sound.play("break",.51)
func interact(dt,last,floor_y):
 next_hazard=null
 for it in relics.active:
  if it.gone:continue
  var d=it.s-s
  var kind=it.type
  if d>0. and d<=92. and kind not in ["light","check","finish","lift","sunstone","tree"] and next_hazard==null:next_hazard=it
  if kind=="eye" and d<38. and d>6. and !it.fired and attacking<=0.:
   attacking=.78
   lock_lane=x
   killer=it
   it.fired=true
   sound.play("cry",.296,1.02)
  if d>1.3:continue
  if kind=="tree":
   var miss=absf(x-it.arg)
   if d<=.36 and it.s>=last-.36:
    if miss<4.61:sound.brush(it.arg-x,.57-.081*miss)
    if miss<.69:
     hurt("CLIPPED A TREE")
     x+=.65*signf(x-it.arg+.001)
     pack.mist_burst(it.node.position,8,1.83)
    elif miss<1.67 and speed>24.:
     reward(110,4.)
     add_flow(7.)
     lunge=.415
     if note_left<.06 and s>90.:toast("CLOSE CUT",.58)
    it.gone=true
   continue
  if kind=="lift":
   # A drift offers a higher jump while a ground line stays playable.
   if d<=0. and it.s>=last and absf(x-it.arg)<1.76 and speed>=24. and !ground and flight<.29 and jumps==1 and wall_side==0 and !low:
    vy=22.42
    spring_time=.0
    speed=maxf(46.,speed)
    launched=true
    reward(190,9)
    sound.play("rush",.61,1.23)
    toast("UPDRAFT",.55)
   continue
  if kind=="sunstone":
   if absf(d)<1.28 and absf(x-it.arg)<2.25 and absf(y-floor_y-6.48)<2.72:
    it.gone=true
    it.node.visible=false
    reward(520,23)
    cooldown=0.
    sound.play("chime",.43,1.26)
    relics.burst(it.node.position,"gold",29)
    toast("TAILWIND    /    DASH READY" if tier>0 else "TAILWIND",1.12)
   continue
  if kind=="light":
   if d>=-1.8 and absf(x-it.arg)<1.67 and y-floor_y<2.55:
    reward(82,6.)
    sound.play("light",.182,1.+combo*.03)
    relics.burst(it.node.position,"gold",8)
    it.node.visible=false
    it.gone=true
   continue
  if it.s<last or d>0.:continue
  var h=y-floor_y
  if kind=="split":kind="log" if x*it.arg>0. else "arch"
  match kind:
   "check":
    checkpoint=int(it.s)
    saved=[checkpoint,elapsed,score,kills,spirit,speed_peak,crown]
    gap=maxf(68.,gap)
    toast("CHECKPOINT",1.)
    sound.play("chime",.43)
   "log","arch","rock","gate","wall","rift":
    var ok=dash>0 or howl>0
    # A fast airborne runner can plant on the top of a timber even
    # when an uphill fork brings it slightly above the jump apex.
    if kind=="log":ok=ok or h>=.814 or (!ground and speed>25. and ((h>.59 and vy>-6.7) or (vy>5. and h>.26)))
    if kind=="arch":ok=ok or slide>.5 or h>3.22 or (low and h<.27) or wall_side!=0
    if kind=="rock":ok=ok or absf(x-it.arg)>2.42 or h>2.8
    if kind=="gate":ok=ok or absf(x-it.arg)<2.47 or h>2.83
    if kind=="wall":ok=ok or h>4.
    if ok:
     var narrow=(kind=="gate" and absf(x-it.arg)>1.57) or (kind=="rock" and absf(x-it.arg)<3.43 and absf(x-it.arg)>2.42)
     var vault=kind=="log" and !ground and h>.26 and h<1.12 and vy>-6.7
     if narrow or vault:
      sound.brush(it.arg-x,.46)
      toast("VAULT" if vault else "CLOSE CUT",.73)
      add_flow(9.)
      lunge=.479
      reward(159,5.)
      if vault:
       vy=maxf(3.34,vy*.57)
       spring_time=.0
     reward(135,8)
     if it.type=="split" and dash<=0 and howl<=0:
      var high=kind=="log"
      reward(156 if high else 83,4.)
      speed=minf(56.,speed+(5.46 if high else 2.47))
      add_flow(8. if high else 5.)
      lunge=.637
      sound.play("rush",.35,1.17 if high else .89)
      toast("HIGH LINE" if high else "LOW LINE",.63)
     if kind in ["rift","wall"]:
      relics.shatter(it)
      sound.play("break",.56,1.1)
    else:
     if test.has("trial"):print("  COLLISION %.2f   %s x=%.1f h=%.2f low %.1f speed %.1f" % [s,kind,x,h,slide,speed])
     hurt("MISSED DASH" if kind=="rift" else "IMPACT")
     relics.burst(camera.position-camera.basis.z*1.84,"rune",14)
    it.node.visible=false
    it.gone=true
   "finish":
    complete()
    return
 attack_cd-=dt
 if killer!=null and killer.gone:
  killer=null
  attacking=0.
 if stage==4 and s>2309. and crown>0 and relics.boss.visible and attack_cd<=0. and attacking<=0 and relics.boss_fall<.1:
  lock_lane=x
  killer=null
  attacking=.96
  attack_cd=2.76-relics.boss_stage*.33
  sound.play("cry",.29,.73)
 if attacking>0.:
  attacking-=dt
  if attacking<=0.:
   var src=relics.boss.position if killer==null else killer.node.position
   var dest=course.at(s+1.75,lock_lane,.31)
   relics.ray(src,dest,"red",.22)
   relics.burst(dest,"rune",16)
   pack.mist_burst(dest,15,1.45)
   sound.play("hit",.28,1.45)
   if absf(x-lock_lane)<1.95 and y-floor_y<1.58:hurt("RAVEN STRIKE")
   else:reward(110,6)
   killer=null
func charge_level():
 return maxf(minf(1.,dash*5.),minf(1.,howl*2.)*.65)
func update_view(dt,snap=false):
 var walking=clampf(speed/36.,0.,1.61)
 var density=course.sample(course.cover,s)
 var wood=clampf(density,0.,1.)
 var dawn=smoothstep(114.,238.,s) if stage==0 and !endless else 1.
 cave_fill=course.cave(s)
 if endless:
  var phase=Wild.solar_phase(s)
  day_key=.5-.5*cos((phase-.189)*TAU)
  day_key=smoothstep(.033,.96,day_key)
  night=day_key
  base=Vector3(.058,.134,.334).lerp(Vector3(.009,.017,.058),day_key)
  air=Vector3(.49,.337,.28).lerp(Vector3(.053,.155,.22),day_key)
  sun_color=Vector3(1.,.565,.21).lerp(Vector3(.23,.591,.98),day_key)
  var ray=Vector3(.31-.54*sin((phase-.16)*TAU),.144+.17*day_key,-1.).normalized()
  sun.look_at(-ray)
  sun.light_color=Color(sun_color.x,sun_color.y,sun_color.z).linear_to_srgb()
  env.ambient_light_color=Color("a8b3e6").lerp(Color("799df7"),day_key)
  sky.set_shader_parameter("sun",ray)
  sky.set_shader_parameter("night",day_key)
  course.floor_mat.set_shader_parameter("ice",.06+day_key*.68)
  wood=lerpf(wood,.12,cave_fill)
 var cut_view=snap or rear!=previous_rear
 var aperture=.0
 var focal_distance=4.
 var charge=charge_level()
 var spring=1.-exp(-real_dt*8.)
 var sunlight_dir=sun.basis.z
 if stage<0:
  camera.position=Vector3(.045*sin(clock*.39),1.41+.024*sin(clock*.47),.05*cos(clock*.49))
  camera.rotation=Vector3(-.087,.019*sin(clock*.33),0.)
  camera.fov=55.7+.78*sin(clock*.26)
  var peek=smoothstep(.41,.94,sin(clock*.61-.31))
  pack.menu_turn=.073*cos(.98*clock)-1.034*peek
  course.hero.set_instance_shader_parameter("glance",pack.menu_turn)
  course.hero.set_instance_shader_parameter("spirit",.015+.219*peek)
  aperture=.0057
  muzzle.visible=false
  if arrival>0.:
   Prologue.arrive(self)
   focal_distance=camera.position.distance_to(course.hero.position+Vector3(-.83,1.04,.33))
 else:
  var blend=1. if cut_view else 1.-exp(-dt*10.5)
  look=aim
  stride_mix=lerpf(stride_mix,float(ground)*minf(walking,1.)*(1.-slide),blend)
  var running=stride_mix*motion*(.64 if firing else 1.)*(1.-.084*fluid)
  var stride=pack.phase*TAU
  var bob=running*(.058*sin(stride-.61)+.014*sin(2.*stride+.15))
  var pitch_step=running*(.018*sin(stride)+.0057*sin(2.*stride+.89))
  var head_sway=running*(.009*sin(stride*.5+.59)+.0039*sin(stride+.93))
  var tilt=clampf(course.bank_angle(s)*.52,-.113,.113)
  var eye=.915-slide*.487-.076*absf(wall_roll)-.062*coil*motion
  var foot=course.base_at(s,x)
  var e=course.angle_at(s)
  var flank=course.frame(s).x
  var surge=.093*sin(stride-.89)*running+.24+lunge*.158
  foot.y=y+eye+bob-minf(.26,stomp)*motion
  camera.position=foot+flank*(lean*.87*motion+head_sway*1.87)+course.frame(s)*Vector3.FORWARD*surge
  var ahead=course.angle_at(s+16.+speed*.117)
  var approach=lerpf(e,ahead,.41)
  if branch!=0:
   approach+=atan(branch*(course.fork_amount(s+8.)-course.fork_amount(s-3.))*6.49/11.)
  var line=(lateral*.0074+turn_input*.108)*(.27 if firing or idle<.19 else 1.)
  # Leading with the eyes lets the player see past the inside shoulder.
  var desired=approach+line+lean*.089
  head_turn=lerpf(head_turn,desired,1. if cut_view else 1.-exp(-dt*(14.4 if !firing else 20.)))
  var pitch=atan((course.elevation(s+19.)-y)/19.)*.62
  if branch!=0:
   pitch=atan((course.floor_at(branch*9.62,s+13.)-y)/13.)*.69
  if !ground:pitch+=.002*vy
  pitch=clampf(pitch,-.211,.156)
  if launched:pitch=maxf(-.17,pitch)
  if ridge_air:
   pitch=-.088-.12*smoothstep(.16,.64,flight)-.132*smoothstep(.72,1.04,flight)
   if vy< -16.:pitch+=.109*smoothstep(22.,35.,-vy)
  elif ground:
   pitch+=.018+.034*course.sample(course.meadow,s)
   for drop in course.drops:
    if s>drop[0]-12. and s<drop[0]+49.:
     var slope=atan((course.elevation(s+11.)-course.elevation(s))/11.)
     pitch=lerpf(pitch,clampf(slope*.74,-.73,.06),.94)
  head_pitch=lerpf(head_pitch,pitch,blend)
  var yaw=-head_turn+head_sway-look.x+.104*wall_roll
  var roll=(lean*.79+wall_roll*.378+tilt*.66+.0123*running*sin(stride*.5)+.126*kick+.11*slide*(.3+turn_input*.7))*motion
  nod_rate+=(-184.*nod-17.*nod_rate)*dt
  nod+=nod_rate*dt
  jump_pitch=move_toward(jump_pitch,.0,dt*.29)
  var rise=.018*absf(wall_roll)+head_pitch+pitch_step+motion*(nod+jump_pitch)+.028*slide-look.y
  var goal=Vector3(rise,yaw,roll)
  goal+=Vector3(sin(clock*97),cos(clock*89),sin(clock*64))*shake*.036*motion
  if rear:
   var delta=course.base_at(s-gap,0.)-foot
   goal=Vector3(.161+pitch_step*.6,atan2(-delta.x,-delta.z),-roll*.62)
  camera.rotation=goal
  previous_rear=rear
  var quick=clampf(walking*.775+fluid*.31,0.,1.34)
  var wanted=61.+(quick*7.+charge*8.+4.2*lunge+slide*3.)*motion
  wanted-=float(in_focus)*8.
  if ridge_air:
   wanted-=9.2*(1.-dilation)
   wanted+=smoothstep(.34,.94,flight)*6.35*motion
  fov=lerpf(fov,wanted,1. if cut_view else spring)
  camera.fov=fov
  aperture=.0057*absf(lean)
  focal_distance=6.0
  # Muzzle and forefeet are independent of the horizon. A head bob
  # moves the snout through the lower edge instead of moving a 2D overlay.
  muzzle.visible=!rear
  var framing=tan(fov*PI/360.)
  var muzzle_y=framing*(-.219-.056*float(ridge_air)+.019*running*sin(stride-.68)+.013*sin(stride*2.)*running-.02*slide)-.017
  muzzle.position=Vector3(-.011*running*sin(stride*.51)-.04*lean+.028*look.x,muzzle_y+.019*crush,0.)
  muzzle.rotation=Vector3(.02+pitch_step*.36,lean*.15,roll*-.32)
  lunge=move_toward(lunge,0.,dt*4.3)
  crush=move_toward(crush,0.,dt*2.1)
 # Only the cast shadow of the full animal is visible in first person.
 # Its forelimbs have a separate close-focus rig to keep the wrists and
 # paws articulated when they come up under the eye line.
 runner.visible=stage>=0
 if stage>=0:
  var arc=clampf(flight/(1.23 if ridge_air else .53),0.,1.)
  runner.position=course.base_at(s-.602,x)
  runner.position.y=y-.33*slide
  runner.rotation=Vector3(clampf(.009*vy,-.38,.23),-course.angle_at(s)-turn_input*.113,.15*lean)
  runner.set_instance_shader_parameter("gait",pack.phase)
  runner.set_instance_shader_parameter("fly",1.-stride_mix if !ground else 0.)
  runner.set_instance_shader_parameter("arc",arc)
  runner.set_instance_shader_parameter("rest",1.-smoothstep(.0,12.,speed))
  runner.set_instance_shader_parameter("glance",clampf(look.x,-.92,.92))
 var want=1. if !ground and !ridge_air and wall_side==0 else .55 if dash>0. else .0
 if ridge_air:
  want=.87*(1.-smoothstep(.08,.53,flight))+.77*smoothstep(1.76,2.34,flight)
 reach=lerpf(reach,want,1.-exp(-dt*11.))
 for i in 2:
  var paw=paws[i]
  var side=2*i-1.
  var climbing=maxf(.0,side*wall_roll)
  var flying=clampf(reach-.19*side*sin(flight*5.38+.61)-.34*float(launched and flight>.69),0.,1.16)
  var downhill=clampf(-vy*.032,.0,1.) if !ground else .0
  if ridge_air:flying*=1.-.56*float(i==1)
  flying=maxf(.0,flying-.157*float(glide)+.113*downhill)
  var brace=climbing*(1.+.19*sin(pack.phase*TAU))
  var push=pow(maxf(.0,sin(pack.phase*TAU+.49*i)),3.)
  var drive=push*stride_mix*smoothstep(.116,.285,absf(lean))*.72*float(lean*side>0.)*(1.-slide)
  # Keep the view rig posed between strides. An unposed limb at the
  # camera origin can be visible for one draw on the first jump.
  if stage<0:
   paw.visible=false
   continue
  var stride=side*cos(pack.phase*TAU)
  var lower=clampf((look.y-.36)*1.84,0.,1.)*stride_mix*(.72+.35*stride)
  var extension=maxf(maxf(flying,brace),maxf(drive,lower))
  var scale3=tan(camera.fov*PI/360.)/.73
  var outward=.262+sin(flight*4.7+i)*.028+.08*float(glide)+.196*brace
  var depth=-.194-.072*extension-.065*lower*stride-.062*drive+.089*side*look.x
  var angle=sin(6.41*flight+1.75*i)
  var yoff=-.716+extension*.297+.045*angle*reach+.026*brace-.068*drive
  paw.position=Vector3(side*outward-.159*look.x,yoff*scale3+look.y*.071,depth)
  paw.rotation=Vector3(.047*reach+.097*angle*reach+.079*lower*stride,.112*side-.36*side*brace+.37*look.x,-side*(.35+.64*brace)-lean*.26)
  paw.scale=Vector3(.843,.813,.942)
  paw.set_instance_shader_parameter("curl",.246*angle*reach+.37*brace-.32*lower*stride)
  paw.visible=!rear
 if state=="intro":
  intro.frame(self,dt)
  if !intro.at_start():
   wood=.0
   dawn=1.
   muzzle.visible=false
   runner.visible=false
   for paw in paws:paw.visible=false
  cut_view=cut_view or intro.cut
  focal_distance=intro.focus
  aperture=intro.iris
 var shade=(1.-wood*.59)*(.081+.919*dawn)
 var mist=air.lerp(Vector3(.032,.065,.158),wood*.87).lerp(Vector3(.019,.051,.137),1.-dawn)
 mist=mist.lerp(Vector3(.039,.114,.207),cave_fill*.85)
 rim.visible=native_renderer and cave_fill>.01
 if rim.visible:
  var t=s-course.distance if endless and s>course.distance-100 else s
  rim.position=course.at(s+9.,.77*sin(t*.154),5.2)
  rim.light_energy=(1.53+.71*sin(t*.138))*cave_fill
 var horizon=mist*Vector3(.91,.92,.98)
 sky.set_shader_parameter("heaven",base*pow(shade,.68))
 sky.set_shader_parameter("horizon",horizon)
 sky.set_shader_parameter("glow",sun_color*shade)
 sky.set_shader_parameter("phase",current_t)
 var light_factor=(1.87 if stage==1 else 2.11-night*1.53)
 sun.light_energy=light_factor*pow(shade,1.47)
 if state=="intro" and !intro.at_start():
  sun.light_energy*=[.87,.43,.67,.73][intro.shot] if night<.8 else .94
 env.ambient_light_energy=(.364-.2*night)*(1.-.51*wood)*(1.176-.176*dawn)
 env.tonemap_exposure=.733+.077*night
 var sun_p=Vector2(-10,-10)
 if sunlight_dir.dot(-camera.basis.z)>.23:
  sun_p=camera.unproject_position(camera.global_position+sunlight_dir*100.)/get_viewport().get_visible_rect().size
 post.set_shader_parameter("sunpos",sun_p)
 if just_wrapped:
  cut_view=true
  just_wrapped=false
 var expose=0. if cut_view or stage<0 or state!="run" else motion*clampf(.0114/maxf(.001,real_dt),.12,2.6)
 if state=="intro" and !cut_view:expose=motion*intro.shutter
 lens(expose,focal_distance,aperture,charge)
 post.set_shader_parameter("time",clock)
 post.set_shader_parameter("light",0. if rear else shade*(1.-.97*cave_fill))
 post.set_shader_parameter("air",mist)
 post.set_shader_parameter("sunlight",sun_color*shade)
 post.set_shader_parameter("veil",.0039+.024*wood+.027*danger)
 post.set_shader_parameter("velocity",walking*motion*dilation)
 post.set_shader_parameter("hit",hit)
 post.set_shader_parameter("rush",charge)
 post.set_shader_parameter("danger",danger)
 post.set_shader_parameter("twilight",1.-dawn)
 post.set_shader_parameter("stage_night",night)
 post.set_shader_parameter("heat",fluid)
 models.cache.wolfhero.surface_get_material(0).set_shader_parameter("clock",current_t)
 models.cache.wolfrun.surface_get_material(0).set_shader_parameter("clock",current_t)
 models.cache.wolfmid.surface_get_material(0).set_shader_parameter("clock",current_t)
 models.cache.wolffar.surface_get_material(0).set_shader_parameter("clock",current_t)
 var spray_light=Vector3(.186,.204,.307)*pow(shade,.65)*(1.-night*.62)+sun_color*shade*.541
 spray_light=spray_light.lerp(Vector3(.007,.025,.109),1.-dawn)
 spray_light=spray_light.lerp(Vector3(.156,.293,.439),.88*cave_fill)
 pack.salutation=salutation
 pack.cross=lean
 pack.player_sliding=slide
 if state=="intro" and !intro.at_start():intro.storm(self,dt,spray_light)
 else:pack.tick(dt,s,current_t,speed,danger,spray_light,x,y,ridge_air,flight)
 if rear and !endless:pack.slide_front(s,gap,current_t)
func capture_path(album:String)->String:
 var root=OS.get_environment("WHITEOUT_CAPTURE_DIR")
 if root.is_empty():root=OS.get_cache_dir().path_join("whiteout")
 var path=root.path_join(album.validate_filename())+"/"
 DirAccess.make_dir_recursive_absolute(path)
 return path
func capture():
 test_counter+=1
 if test_counter==2 and test.has("scene") and test.size()>=4:
  if test.size()>4:
   if test[4]=="rear":rear=true
   else:switch(test[4])
  s=float(test[2])
  current_t=4.
  speed=32.
  y=course.floor_at(x,s)+float(test[3])
  relics.display(s,current_t)
  if float(test[3])>1.:
   ridge_air=true
   ground=false
   flight=.89
   reach=1.
  update_view(.02,true)
 if test_counter==30:
  get_viewport().get_texture().get_image().save_png(capture_path("stills")+"preview.png")
  shutdown()

func shutdown():
 if frozen:return
 save_free()
 frozen=true
 sound.hush()
 set_process(false)
 await get_tree().create_timer(.28).timeout
 get_tree().quit()
func trial():
 var probe=load("res://tools/pilot.gd").new()
 set_process(false)
 await probe.run_trial(self)
 shutdown()
func probe_hunt():
 set_process(false)
 var probe=load("res://tools/hunt.gd").new()
 await probe.run(self)
 shutdown()
func benchmark():
 set_process(false)
 var probe=load("res://tools/pilot.gd").new()
 var start=Time.get_ticks_msec()
 load_level(int(test[1]))
 while warmup:
  await get_tree().process_frame
  warmed()
  ui.queue_redraw()
 print("Load ms ",Time.get_ticks_msec()-start)
 print("Surface ",get_window().size," viewport ",get_viewport().get_visible_rect().size," scale ",get_viewport().scaling_3d_scale)
 var vp=get_viewport().get_viewport_rid()
 RenderingServer.viewport_set_measure_render_time(vp,true)
 Engine.max_fps=0
 if test.has("offscreen"):RenderingServer.set_render_loop_enabled(false)
 var us=0.
 var gpu_ms=0.
 var draw_ms=0.
 activate()
 var hz=float(test[2])
 var last=Time.get_ticks_usec()
 for i in range(int(hz*float(test[3]))):
  var frame_start=Time.get_ticks_usec()
  probe.drive(self,1./hz)
  sound.mix_game(self,1./hz)
  us+=Time.get_ticks_usec()-frame_start
  if test.has("offscreen"):RenderingServer.force_draw(false,1./hz)
  gpu_ms+=RenderingServer.viewport_get_measured_render_time_gpu(vp)
  draw_ms+=RenderingServer.viewport_get_measured_render_time_cpu(vp)
  clock+=1./hz
  ui.queue_redraw()
  if state!="run":break
  if i%int(hz)==0:
   var now=Time.get_ticks_usec()
   print("s=%4d fps=%4d   simulation=%.2f cpu=%.2f gpu=%.2f  draws=%3d tri=%.1fM" % [s,1000000.*hz/(now-last),us*.001/hz,draw_ms/hz,gpu_ms/hz,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)*.000001])
   us=0.
   gpu_ms=0.
   draw_ms=0.
   last=now
  await get_tree().process_frame
 RenderingServer.set_render_loop_enabled(true)
 print("Finish ",state," ",elapsed," crown ",crown)
 shutdown()
func record_reel():
 set_process(false)
 var probe=load("res://tools/pilot.gd").new()
 await probe.reel(self)
 shutdown()
func atlas():
 set_process(false)
 var probe=load("res://tools/atlas.gd").new()
 await probe.run(self)
 shutdown()
func check_game():
 var probe=load("res://tools/checks.gd").new()
 await probe.run(self)
