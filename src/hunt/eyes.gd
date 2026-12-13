extends RefCounted
## The player supplies every degree of yaw. The body follows velocity
## independently, with the roll and cast animation below the sight line.
var g
var world
var yaw=0.
var pitch=.0
var rotation_lag=Vector2.ZERO
var tilt=.0
var brace_distance=.0
var climbing=.0
var jolt=.0
var jolt_rate=.0
var neck=.0
var strike=.0
var plant=.0
var step=.0
var running=.0
var front=.0
var glance=.0
var hand=1.
var sky
var sun
var fog
var heaven
var beam
var moon=.0
var sun_dir
var haze=.005
func _init(level):
 world=level
 g=level.g
 sky=g.sky
 sun=g.sun
 var k=level.stage
 var data=[
  [Vector3(.034,.142,.428),Vector3(.486,.36,.315),Vector3(1.,.576,.241),Vector3(.318,.254,-1.),.0,"acc2f3",.0053],
  [Vector3(.011,.027,.115),Vector3(.08,.149,.302),Vector3(.35,.718,1.),Vector3(-.519,.308,-1.),.972,"87abff",.0075],
  [Vector3(.083,.061,.26),Vector3(.463,.236,.248),Vector3(1.,.384,.14),Vector3(-.28,.179,-1.),.286,"aaa3ec",.0063]
 ][k]
 heaven=data[0]
 fog=data[1]
 beam=data[2]
 sun_dir=data[3].normalized()
 moon=data[4]
 haze=data[6]
 sun.look_at(-sun_dir)
 sun.light_color=Color(beam.x,beam.y,beam.z).linear_to_srgb()
 sun.light_energy=[2.32,1.03,2.27][k]
 g.env.ambient_light_color=Color(data[5])
 g.env.ambient_light_energy=[.46,.291,.45][k]
 g.env.tonemap_exposure=[.774,.888,.808][k]
 sky.set_shader_parameter("sun",sun_dir)
 sky.set_shader_parameter("night",moon)
 sky.set_shader_parameter("mountain",load("res://art/range%d.png"%[1 if k==1 else 0]))
 sky.set_shader_parameter("offset",-.174 if k==0 else .11)
 sky.set_shader_parameter("heaven",heaven)
 sky.set_shader_parameter("horizon",fog)
 sky.set_shader_parameter("glow",beam)
 g.post.set_shader_parameter("air",fog)
 g.post.set_shader_parameter("sunlight",beam)
 g.post.set_shader_parameter("veil",haze)
 g.post.set_shader_parameter("twilight",.0)
 g.post.set_shader_parameter("stage_night",moon)
 g.rim.visible=false
func event(type,weight):
 match type:
  "grasp":jolt_rate+=.171
  "jump","bound","rebound","kick":
   jolt_rate+=.37
   plant=.28
  "block":
   jolt_rate-=1.54*weight
  "vault","climb":
   front=1.
   plant=.9
  "land":
   jolt_rate-=1.22*weight
   front=maxf(.0,weight-.38)
  "wall":jolt_rate+=.43
  "pull":jolt_rate+=.247
  "slide","roll":plant=.82
  "carve":
   jolt_rate+=.286
   plant=.42
func cast():
 strike=1.
 hand=-hand
 jolt_rate+=.112
func update(dt,real,snap=false):
 var body=world.body
 var t=g.current_t
 var k=g.motion
 var speed=g.speed if body.scramble else body.v.length()
 var pace=clampf(speed/24.,.0,1.62)
 var locked=g.firing or g.in_focus
 var swing=.27 if locked else 1.
 var flow=g.fluid
 var lean=clampf(Vector2(-body.gaze.y,body.gaze.x).dot(body.v)/19.,-1.,1.)
 var b=1. if snap else 1.-exp(-real*17.4)
 var old=Vector2(yaw,pitch)
 yaw=g.aim.x
 pitch=g.aim.y
 var offset=Vector2.ZERO if snap else (g.aim-old)
 rotation_lag=rotation_lag.lerp(Vector2.ZERO,b*.76)+offset
 rotation_lag=rotation_lag.clamp(Vector2(-.33,-.2),Vector2(.33,.2))
 var slide=body.compressed

 var stride=g.pack.phase*TAU
 running=lerpf(running,minf(pace,1.09)*float(body.ground)*(1.-slide),b)
 var head_motion=running*swing*k
 var horizontal=.042*cos(stride*.5-.46)*head_motion
 var vertical=(.041*sin(stride-.58)+.012*sin(stride*2.))*head_motion
 var want=(.051*lean+.14*rotation_lag.x)*swing+.298*body.wall_side+.072*slide*(.6+.4*lean)
 want+=.095*world.hand_turn
 if body.carving and body.sliding:want+=.097*clampf(body.carve_angle,-1.,1.)
 tilt=lerpf(tilt,want,b*.72)
 g.lean=tilt
 g.wall_roll=lerpf(g.wall_roll,body.wall_side,b*.68)
 g.stride_mix=running
 var charge=clampf(body.dash/.129,.0,1.)
 if body.rope:charge=.92
 var shock=body.crush
 var stance=1.114-.649*slide
 var pulse=sin(t*2.4)*.008*(1.-smoothstep(.05,.46,pace))
 var height=stance+vertical+pulse-.187*shock*k-.11*plant*k-.063*front+.031*charge
 height-=minf(.74,body.pull)
 var facing=Vector3(sin(yaw),0.,-cos(yaw))
 var side=Vector3(cos(yaw),0.,sin(yaw))
 var camera=g.camera
 var point=body.position()+Vector3.UP*clampf(height,.324,1.34)
 # Eaves and hand rails have real depth. Drop the eyes before a low
 # beam and leave a sliver of space between the lens and the masonry.
 var headroom=world.map.ceiling_at(body.p,body.y,.36)
 point.y=minf(point.y,headroom-.104)
 var close=world.map.ray(point,point+facing*3.61)*3.61
 var reach=.0
 if body.scramble:reach=1.
 elif !body.ground and !body.wall and g.jump_down and body.vy>-.15 and !body.rope:
  reach=1.-smoothstep(.74,3.47,close)
 climbing=lerpf(climbing,reach,1.-exp(-real*24.1))
 var back=clampf(.927-close,.0,.384)+.596*climbing
 brace_distance=lerpf(brace_distance,back,1. if snap else 1.-exp(-real*26.))
 var eye=point+side*(horizontal+tilt*.343*k)+facing*(.067+slide*.076+.061*front-brace_distance)
 if body.wall:eye+=Vector3(body.wall_n.x,0.,body.wall_n.y)*.184
 var stop=world.map.ray(point,eye)
 if stop<1.:eye=point.lerp(eye,maxf(.0,stop-.22))
 camera.position=eye
 jolt_rate+=(-228.*jolt-21.87*jolt_rate)*dt
 jolt+=jolt_rate*dt
 var pitch_step=.0111*head_motion*sin(stride+.13)+.287*climbing*k*swing
 var shake=Vector3(sin(g.clock*99),cos(g.clock*83),sin(g.clock*67))*g.shake*.024
 var roll=k*(tilt+.006*head_motion*sin(stride*.5))
 camera.rotation=Vector3(-pitch+pitch_step+k*jolt*swing,-yaw,roll)+k*shake
 if g.rear:camera.rotation=Vector3(-.041,PI-yaw,-roll)
 var fov=69.3+k*(7.6*smoothstep(.21,1.34,pace)+3.18*slide+6.36*charge+1.72*flow+2.16*front)
 if g.in_focus:fov-=10.3
 camera.fov=lerpf(camera.fov,fov,1. if snap else 1.-exp(-real*11.8))
 var scale=tan(camera.fov*PI/360.)/.73
 # Articulated forepaws reach for low barriers and brace against a wall.
 # The leading wrist curls at the release of each cast.
 var lift=clampf(.61+body.air*1.21,.0,1.) if !body.ground and !body.wall else .0
 var h=clampf((pitch-.38)*1.47,0.,1.)
 neck=lerpf(neck,lift,b)
 var r=clampf(body.air/.5,.0,1.)
 var snout=g.muzzle
 snout.visible=!g.rear
 snout.position=Vector3(-.011*head_motion*sin(stride*.5)-.013*rotation_lag.x-.012*tilt,(-.19+.015*head_motion*sin(stride-.59)+.014*shock-.016*strike-.034*slide)*scale,-.008)
 snout.rotation=Vector3(.005+.081*rotation_lag.y,-.16*rotation_lag.x,-roll*.32)
 for j in 2:
  var paw=g.paws[j]
  var sign0=2.*j-1.
  var brace=maxf(.0,g.wall_roll*sign0)
  var gesture=strike if sign0==hand else .0
  if body.rope and j==1:gesture=maxf(.93,gesture)
  var beat=cos(stride+1.389*j)
  var plant_cycle=clampf(.58+.51*beat,0.,1.)
  var step_lift=plant_cycle*running*maxf(h,.705+.172*absf(lean))
  var pull_phase=body.climb_time/maxf(.01,body.climb_duration)
  var digging=climbing*(.98+.272*sin(PI*(pull_phase+.61*j)))
  var plant_wall=brace*(.65+.35*cos(PI*12.9*body.wall_elapsed))
  var push=clampf(maxf(maxf(step_lift,neck+sin(r*TAU+j)*.18*neck),maxf(gesture*.91,maxf(front,brace))),0.,1.22)
  push=maxf(push,digging)
  var end=.082*(1.-r)*neck+.064*gesture+.054*digging
  var ax=sign0*(.264+.077*brace+.136*gesture-.056*front)
  var ay=-.69+.274*push+.053*brace+.096*plant_wall+.021*gesture-.119*slide+.218*digging
  var az=-.167-.138*push-.115*step_lift-.088*front-.029*brace-.074*plant_wall-end
  paw.visible=!g.rear
  # Pull the first-person mesh closer on contact, preserving its projected
  # size. A passing trim piece cannot cut the wrist off from the paw.
  var near_scale=lerpf(1.,.639,maxf(absf(g.wall_roll),climbing))
  paw.position=Vector3(ax-.14*rotation_lag.x,ay*scale+.066*h,az+minf(.171,brace_distance*.466))*near_scale
  var angle_x=.114*neck+.114*front+.147*gesture-.056*step_lift+.077*digging+.131*plant_wall
  var angle_y=.127*sign0-.111*sign0*brace+.274*rotation_lag.x
  paw.rotation=Vector3(angle_x,angle_y,-sign0*(.349+1.06*brace+.289*gesture)-tilt*.28)
  paw.scale=Vector3(.829,.797,.916)*near_scale
  paw.set_instance_shader_parameter("curl",sin(r*5.71+j)*.199*neck+.26*brace-.215*step_lift+.38*gesture-.268*front-.135*digging)
 var runner=g.runner
 runner.visible=true
 var direction=body.facing
 runner.position=body.position()-Vector3(direction.x,.0,direction.y)*.47-Vector3.UP*(.286*slide)
 runner.rotation=Vector3(clampf(body.vy*.014,-.42,.28),atan2(-direction.x,-direction.y),tilt*.28)
 runner.set_instance_shader_parameter("gait",g.pack.phase)
 runner.set_instance_shader_parameter("fly",neck)
 runner.set_instance_shader_parameter("rest",1.-smoothstep(1.,6.,speed))
 runner.set_instance_shader_parameter("arc",r)
 var shade=(Vector3(.207,.287,.492)+beam*.556)*(1.-moon*.343)
 g.pack.weather_in_town(dt,t,body,shade,pace*k)
 for id in ["wolfrun","wolfhero","wolffar"]:
  g.models.cache[id].surface_get_material(0).set_shader_parameter("clock",t)
 if world.banner:world.banner.set_shader_parameter("clock",t)
 if world.facades:world.facades.set_shader_parameter("clock",t)
 for mat in world.atmosphere:mat.set_shader_parameter("clock",t)
 sky.set_shader_parameter("phase",t)
 var sunpos=Vector2(-10,-10)
 if sun_dir.dot(-camera.basis.z)>.21:
  sunpos=camera.unproject_position(eye+sun_dir*100.)/g.get_viewport().get_visible_rect().size
 g.post.set_shader_parameter("sunpos",sunpos)
 g.post.set_shader_parameter("time",g.clock)
 g.post.set_shader_parameter("light",1.)
 g.post.set_shader_parameter("velocity",pace*k*g.dilation)
 g.post.set_shader_parameter("hit",g.hit)
 g.post.set_shader_parameter("rush",charge+g.howl*.144)
 g.post.set_shader_parameter("danger",g.danger*.46)
 g.post.set_shader_parameter("heat",flow)
 var exp_time=k*clampf(.00691/maxf(.001,real),.07,1.11)*(.51 if locked else 1.)
 exp_time*=1.-.63*absf(world.hand_turn)
 var active=!snap and g.rear==g.previous_rear and g.state=="run"
 g.lens(exp_time if active else 0.,6.,.003*absf(tilt),charge)
 g.previous_rear=g.rear
 strike=move_toward(strike,0.,dt*6.4)
 plant=move_toward(plant,0.,dt*6.59)
 front=move_toward(front,0.,dt*4.85)
