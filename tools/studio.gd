extends SceneTree
var stage=Node3D.new()
var camera=Camera3D.new()
var bank
var frame=0
var subject
var setup
var args=OS.get_cmdline_user_args()
var path=OS.get_cache_dir()+"/skybreak/critters/"
func _initialize():
 setup=0
 DirAccess.make_dir_recursive_absolute(path)
 root.add_child(stage)
 bank=preload("res://src/models.gd").new()
 var we=WorldEnvironment.new()
 var e=Environment.new()
 we.environment=e
 e.background_mode=Environment.BG_COLOR
 e.background_color=Color("233450")
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 e.ambient_light_color=Color("b8c9f5")
 e.ambient_light_energy=.56
 e.tonemap_mode=Environment.TONE_MAPPER_ACES
 e.tonemap_exposure=.79
 e.ssao_enabled=true
 e.ssao_intensity=2.3
 stage.add_child(we)
 var light=DirectionalLight3D.new()
 light.light_energy=2.4
 light.light_color=Color("ffce9b")
 light.shadow_enabled=true
 light.directional_shadow_max_distance=9.
 light.shadow_bias=.04
 stage.add_child(light)
 light.rotation_degrees=Vector3(-26,-44,0)
 stage.add_child(camera)
 var plane=PlaneMesh.new()
 plane.size=Vector2(90,90)
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color("77889c")
 plane.material=mat
 bank.put(stage,plane)
 camera.fov=46.
 render_setup()
func render_setup():
 if subject:subject.queue_free()
 subject=bank.put(stage,args[setup] if args.size()>setup else "wolfrun")
 if args[setup]=="wolfhero":
  camera.position=Vector3(1.23,1.32,-1.59)
  camera.look_at_from_position(camera.position,Vector3(0,1.05,-.677))
  camera.fov=32.
 else:
  camera.position=Vector3(2.03,1.02,0.)
  camera.look_at_from_position(camera.position,Vector3(0,.608,0))
  camera.fov=43.
func _process(_dt):
 if args.is_empty():return true
 frame+=1
 var i=frame-3
 if i>=0 and i<16:
  subject.set_instance_shader_parameter("gait",i/16.)
  if args[setup]=="wolfhero":
   subject.set_instance_shader_parameter("rest",1.)
   subject.set_instance_shader_parameter("glance",.083*i)
  if args[setup].begins_with("stag"):
   camera.fov=60.
   camera.look_at_from_position(camera.position,Vector3(0,1.,0))
 if i>=0 and i<16:
  RenderingServer.frame_post_draw.connect(save_frame.bind(args[setup],i),CONNECT_ONE_SHOT)
 if i>=16:
  setup+=1
  if setup>=args.size():return true
  frame=0
  render_setup()
 return false
func save_frame(key,i):
 root.get_texture().get_image().save_png(path+key+str(i)+".png")
