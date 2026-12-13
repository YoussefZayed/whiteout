extends RefCounted
## Five shots, one live trail. The cast, weather and camera are borrowed
## from this run. No quest, encounter, checkpoint or player clock advances.
const ARRIVAL=2.64
const MIST=preload("res://art/mist.png")
const CALL=3.32
const BREAK=5.92
const RUN=7.36
const CHASE=8.92
const RETURN=11.16
const END=13.76
const CUES=[
 [.44,"pass0",.25,.79],[1.21,"cry",.39,.92],[2.54,"pass1",.29,.85],
 [3.37,"breath",.43,.76],[3.73,"break",.31,.62],[4.28,"howl",.49,.86],
 [5.88,"break",.75,.58],[5.94,"hit",.72,.47],[6.43,"cry",.43,.84],
 [6.69,"land",.63,.63],[7.19,"pass1",.36,.62],[7.41,"land",.69,.89],
 [7.96,"break",.42,.8],[8.86,"pass0",.42,.81],[9.24,"breath",.33,.98],
 [10.72,"rush",.6,.71],[11.08,"hit",.36,.48],[12.34,"breath",.37,.84]
]
const LANES=[0.,-2.08,3.92,5.,-4.83,1.04,-.86,6.21,-6.36,3.72,-3.33]
const DEPTHS=[.0,-1.49,-.83,-4.44,-3.75,-4.84,-6.09,-8.28,-7.22,-10.35,-9.83]

var time=.0
var shot=-1
var cut=true
var focus=9.
var iris=.0
var shutter=.0
var peak:float
var root:Node3D
var birds=[]
var ice=[]
var beat=-1
var cue=0
var seed_state:int
var restored=false
var dust_step=-1

static func arrive(g):
 # The very first visit begins at eye height and eases out into the
 # ordinary breathing menu shot. The menu accepts keys throughout.
 var c=g.camera
 var hero=g.course.hero
 var u=1.-g.arrival/ARRIVAL
 var k=1.-smoothstep(.0,.88,u)
 var strength=.19+.81*g.motion
 var pose=c.transform
 var angle=lerpf(g.pack.menu_turn,-.14-.94*smoothstep(.17,.76,u),k)
 g.pack.menu_turn=angle
 hero.set_instance_shader_parameter("glance",angle)
 var eye=hero.position+hero.basis*Vector3(.21*sin(angle),1.054,-.65-.225*cos(angle))
 var p=eye+Vector3(-.85-.36*u,-.23+.62*u,1.06+.49*u)
 var basis=Basis.looking_at(eye-p)
 c.transform=pose.interpolate_with(Transform3D(basis,p),strength*k)
 c.fov=lerpf(c.fov,34.8,strength*k)

func _init(g):
 peak=float(g.course.drops[0][0])
 if g.pack.simulated:return
 seed_state=g.pack.seedbank.state
 root=Node3D.new()
 g.course.add_child(root)
 g.pack.vapor=g.pack.spray
 for i in 10:
  var bird=g.models.put(root,"raven" if i<2 else "ravenfar")
  bird.set_instance_shader_parameter("offset",2.09*i)
  bird.cast_shadow=0
  birds.append(bird)
 for i in 20:
  var shard=g.models.put(root,"serac"+str(i%4))
  shard.cast_shadow=0
  ice.append(shard)

func at_start()->bool:return time>=RETURN

func restore(g):
 if restored:return
 restored=true
 if !root:return
 root.visible=false
 root.queue_free()
 var p=g.pack
 p.seedbank.state=seed_state
 p.vapor=null
 p.storm.visible_instance_count=0
 p.spray.visible_instance_count=0
 p.snow_glints.visible_instance_count=0
 p.reset()
 for wolf in p.wolves:
  wolf.set_instance_shader_parameter("lift",.0)
  wolf.visible=true
 g.relics.display(g.s,g.current_t)

func close(g):
 restore(g)
 if !at_start():g.current_t=.0
 g.sound.end_prologue(g.trail_score())

func advance(g,dt)->bool:
 var now=time
 time+=dt
 if now==0.:g.sound.start_prologue()
 if time>=END:return true
 while cue<CUES.size() and time>=CUES[cue][0]:
  var fx=CUES[cue]
  g.sound.play(fx[1],fx[2],fx[3])
  cue+=1
 # Paw strikes follow the animated feet even through acceleration.
 if time>=RUN and time<RETURN:
  var phase=floori(travel(time)*.159*2.)
  if phase!=beat:
   beat=phase
   g.sound.play("paw",.38 if phase%2 else .64,.87+.15*float(phase%2))
 if now<RETURN and at_start():restore(g)
 return false

func frame(g,dt):
 var prev=shot
 shot=0 if time<CALL else 1 if time<BREAK else 2 if time<CHASE else 3 if time<RETURN else 4
 cut=shot!=prev
 var course=g.course
 var cam=g.camera
 var k=motion(g)
 var distance=travel(time)
 var d=peak+83.+distance
 var lead=course.at(d,0.)
 var b=course.frame(d)
 iris=.0
 shutter=.0
 match shot:
  0:
   # A raven descends through the morning light towards the pack.
   var u=time/CALL
   var side=lerpf(-13.7,4.2,u)*k
   var pos=lead+b*Vector3(side,10.73-8.92*u,36.6-28.36*u)
   var aim=lead+b*Vector3(.2-1.28*u,3.7-2.69*u,-11.+12.*u)
   compose(cam,pos,aim,50.-9.*u,k*.034*sin(u*TAU-.42))
   focus=cam.position.distance_to(lead)
   shutter=.43
  1:
   # Breath freezes on the muzzle. A crack across the valley draws
   # the gaze over the shoulder before the first slab breaks loose.
   var u=(time-CALL)/(BREAK-CALL)
   var turn=gaze(time)
   var lift=call_lift(time)
   var face=lead+b*Vector3(.223*sin(turn),1.332+.21*lift,-.8-.226*cos(turn))
   var pos=lead+b*Vector3(1.82-.31*u*k,1.34-.26*u*k,-1.63-.48*u*k)
   compose(cam,pos,face,30.+6.*u,.0)
   focus=cam.position.distance_to(face)
   iris=.018
   shutter=.28
  2:
   # Front tracking shot. Keep the wolves level in frame as the
   # avalanche accelerates down the actual drop behind them.
   var u=(time-BREAK)/(CHASE-BREAK)
   var lunge=smoothstep(RUN-.3,RUN+.72,time)
   var pos=lead+b*Vector3((-3.51+4.98*u)*k,1.22-.62*u, -13.4+9.36*u)
   var aim=lead+b*Vector3(.63-.78*u,2.94-2.08*u,.0)
   compose(cam,pos,aim,48.+10.*u,shake(time)*g.motion*.011)
   focus=cam.position.distance_to(lead)
   iris=.002*(1.-lunge)
   shutter=.46
  3:
   # Ankle height, matching the lead wolf's sprint.
   var u=(time-CHASE)/(RETURN-CHASE)
   var pos=lead+b*Vector3(2.71+.55*u,.43+.57*u,(-1.03+2.44*u)*k)
   var aim=lead+b*Vector3(.0,.74,-.11-.85*u)
   compose(cam,pos,aim,54.+4.*u,g.motion*(.034-.082*u+shake(time)*.009))
   focus=cam.position.distance_to(aim)
   iris=.008
   shutter=.51
  4:
   # Settle into the live camera transform and let go before the bars
   # retract. The next frame belongs to the player in the same pose.
   var u=(time-RETURN)/(END-RETURN)
   var a=pow(1.-smoothstep(-.24,.91,u),1.82)*k
   var home=cam.transform
   var pos=course.at(-5.,-1.21,4.65)
   compose(cam,pos,course.at(4.,.0,1.),48.,-.035*k)
   cam.transform=home.interpolate_with(cam.transform,a)
   cam.fov=lerpf(g.fov,48.,a)
   g.muzzle.position.y-=a*.54
   for paw in g.paws:paw.position.y-=a
   focus=6.
   shutter=.3
 # Scale shutter duration with the actual frame interval. Never blur
 # across an edit or amplify a long frame on a slower machine.
 shutter*=clampf(.01667/maxf(.001,dt),.16,1.85)

func motion(g):return .22+.78*g.motion
func shake(t):return .57*sin(41.5*t)+.29*cos(68.*t)+.14*sin(92.9*t)

func compose(cam,eye,target,fov,roll):
 cam.position=eye
 cam.look_at(target)
 cam.rotate_object_local(Vector3.BACK,roll)
 cam.fov=fov

func gaze(t):
 return .08+.07*sin(t*1.98)+.41*smoothstep(3.55,4.44,t)-.48*smoothstep(5.42,6.54,t)

func call_lift(t):
 return smoothstep(4.17,4.98,t)*(1.-smoothstep(5.46,6.15,t))

func travel(t):
 var a=maxf(.0,t-RUN)
 # Ramp to full stride over the first 0.8 s, then cover 21 m/s.
 return 13.125*a*a if a<.8 else 21.*(a-.4)

func storm(g,dt,shade):
 var p=g.pack
 if p.simulated:return
 var world=g.course
 var distance=travel(time)
 var advance=peak+83.+distance
 var build=smoothstep(4.06,7.2,time)
 var running=smoothstep(RUN,RUN+.6,time)
 for mat in p.weather:
  mat.set_shader_parameter("clock",time)
  mat.set_shader_parameter("light",shade)
  mat.set_shader_parameter("motion",.14*running)
 p.weather[0].set_shader_parameter("amount",.49+build*.95)
 p.weather[1].set_shader_parameter("light",shade.lerp(Vector3(.53,.61,.79),.76*(1.-g.night)))
 p.pads.visible_instance_count=p.wolves.size()
 var step=floori(distance*1.05)
 for i in p.wolves.size():
  var wolf=p.wolves[i]
  var delay=.047*i
  var stride=travel(time-delay)
  var d=peak+83.+DEPTHS[i]+stride
  var lane=LANES[i]+(.3*running*sin(stride*.069+2.17*i) if i else .0)
  var foot=world.at(d,lane)
  var slope=atan((world.floor_at(lane,d+.72)-world.floor_at(lane,d-.72))/1.44)
  var pose=1.-smoothstep(RUN+delay-.14,RUN+delay+.33,time)
  wolf.position=foot
  wolf.rotation=Vector3(slope,-world.angle_at(d)+(.11*sin(i*5.2)*pose if i else 0.),.0)
  if i==0:wolf.mesh=g.models.cache.wolfhero if g.models.level>=2 else g.models.cache.wolfrun
  wolf.set_instance_shader_parameter("rest",pose)
  wolf.set_instance_shader_parameter("gait",stride*.159+i*.183)
  wolf.set_instance_shader_parameter("fly",.0)
  wolf.set_instance_shader_parameter("glance",gaze(time-delay)*pose*(1. if i%2==0 else -.85))
  wolf.set_instance_shader_parameter("lift",call_lift(time-delay))
  wolf.set_instance_shader_parameter("spirit",.27*pose*build if !i else .0)
  p.contact(i,d,lane,foot,slope,.0,.0,shade.z)
  if step>dust_step and stride>.0 and i<6:
   p.mist_burst(foot+world.frame(d).z*.48,2 if i<3 else 1,.63,world.frame(d).z*1.38)
 dust_step=step
 if time>=CALL and time<BREAK:
  p.menu_turn=gaze(time)
  p.exhale(p.wolves[0],time-CALL-.36)
 else:p.dust(dt)
 cloud(g,advance)
 flock(g,advance)

func cloud(g,d):
 var p=g.pack
 var world=g.course
 var u=smoothstep(4.24,BREAK+.62,time)
 if u<=.0:
  p.storm.visible_instance_count=0
  for o in ice:o.visible=false
  return
 var slip=maxf(.0,time-BREAK+.86)
 var front=minf(d-20.,peak-9.+6.1*slip*slip)
 var b=world.frame(front)
 var at=world.at(front,0.)
 var lifted=Vector3.UP
 var n=[42,61,78,94][g.models.level]
 p.storm.visible_instance_count=n
 for i in n:
  var a=i*2.73
  var x=fposmod(i*43.119,154.)-77.
  var high=.49+.29*cos(i*1.819+time*.85)+.22*sin(a+.19*time)
  var y=high*39.+cos(x*.11+time*.65)*5.4
  var pos=at+b.x*x+lifted*y+b.z*(high*19.+sin(i+time*1.66)*6.)
  p.puff(p.storm,i,pos,(26.+9.*high+4.5*cos(a+time*1.49))*u,1.27*u,a)
 for i in ice.size():
  var o=ice[i]
  o.visible=true
  var w=fposmod(slip*(.59+.16*sin(i))+i*.519,1.)
  var lane=fposmod(i*17.731,63.)-31.
  var pos=world.at(front+5.+w*7.,lane,w*(1.-w)*(31.+cos(i)*24.)-1.1)
  var size=(.113+.39*pow(absf(cos(i*4.31)),6.))*u
  o.transform=Transform3D(Basis.from_euler(Vector3(w*4.73,i*.93,w*2.33)).scaled(Vector3(.81,1.33,.92)*size),pos)

func flock(g,d):
 var world=g.course
 g.models.cache.raven.surface_get_material(0).set_shader_parameter("clock",time)
 for i in birds.size():
  var bird=birds[i]
  bird.visible=shot==0 or shot==2
  if !bird.visible:continue
  if shot==0:
   var u=time/CALL
   var side=lerpf(-10.,8.6,u)*motion(g)+sin(i*6.72)*13.4
   var offset=25.-24.*u-i*2.44
   var high=9.31-6.22*u+absf(sin(i*2.81))*6.83
   bird.position=world.at(d,0.)+world.frame(d)*Vector3(side,high,offset)
   bird.rotation=Vector3(.21,PI-world.angle_at(d)-.54,-.32+.79*sin(time+i))
   bird.scale=Vector3.ONE*(.83 if i==0 else .46)
   bird.set_instance_shader_parameter("charge",.68)
  else:
   var u=(time-BREAK)/(CHASE-BREAK)
   var dir=1. if i%2 else -1.
   var side=dir*(1.52+absf(sin(i*1.92))*(3.89+24.*u))
   var behind=33.-48.*u+i*1.66
   var high=7.5+3.6*sin(i*3.72)+6.*u
   bird.position=world.at(d,0.)+world.frame(d)*Vector3(side,high,behind)
   bird.rotation=Vector3(-.21,PI-world.angle_at(d)-dir*.4,dir*.46*cos(i+time*3.25))
   bird.scale=Vector3.ONE*.72
   bird.set_instance_shader_parameter("charge",.14)

func overlay(ui):
 var u=1.-smoothstep(END-1.39,END-.08,time)
 var h=minf(ui.sz.y*.121,142.)*u
 var black=Color("030811")
 var dissolve=1.-smoothstep(.0,.51,time)
 if dissolve>.0:ui.box(ui.left,ui.top,ui.sz.x,ui.sz.y,Color(black,dissolve))
 var a=smoothstep(.43,1.21,time)*(1.-smoothstep(2.61,CALL-.03,time))
 if a>.0:
  ui.draw_texture_rect(ui.veil,Rect2(ui.left,ui.top+h,1130.-ui.left,ui.sz.y-2.*h),false,Color(Color.WHITE,a*.75))
  ui.text("AVALANCHE CHASE",140,720,55,Color(ui.MILK,a),0,ui.SERIF,6,true)
  ui.line(144,754,144+103.*a,754,Color(ui.GOLD,a),2.)
  ui.text(ui.C.TITLES[ui.game.stage].to_upper(),270,762,23,Color(ui.GOLD,a),0,ui.FONT,5,true)
 var wipe=smoothstep(RETURN-.74,RETURN,time)*(1.-smoothstep(RETURN+.03,RETURN+.78,time))
 if wipe>.0:
  # A wake of powder overtakes the lens and hides the cut to eye level.
  var tint=Color("c5d5e8").lerp(Color("6885a8"),ui.game.night)
  var wind=(time-RETURN)*ui.game.motion
  var width=ui.sz.x
  for i in (2 if ui.game.models.level<2 else 4):
   var centre=Vector2(960.+width*(wind*(.73+.26*i)-.32+.21*i),540.+ui.sz.y*(.24*cos(i*2.4)-.58*wind))
   var size=Vector2.ONE*maxf(width,ui.sz.y)*(1.15+.24*sin(i*2.54))
   ui.draw_texture_rect(MIST,Rect2(centre-size*.5,size),false,Color(tint.darkened(.074*i),wipe*.84))
  ui.box(ui.left,ui.top+h,width,ui.sz.y-2.*h,Color(tint,pow(wipe,5.)))
 ui.box(ui.left,ui.top,ui.sz.x,h,black)
 ui.box(ui.left,ui.bottom-h,ui.sz.x,h,black)
 var skip=smoothstep(.68,1.42,time)*(1.-smoothstep(END-2.4,END-1.4,time))
 if skip>.0:
  ui.cap("SPACE   /   SKIP       W   /   RUN",ui.right-69.,ui.bottom-h*.5+7.,Color(ui.MUTE,skip*.9),2,18,2)
