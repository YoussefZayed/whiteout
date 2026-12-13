extends RefCounted
## The guide runs the entrance. Rescued packmates retrace the player's
## actual steps, accounting for jumps, roofs and short cuts.
var level
var g
var leader
var last_position
var traveled=.0
var lead=.0
var wake=[]
var pads
var free=false
var last_sample=.0
var entered=false
var actors=[]
var sprinting=[.0,.0]
var ahead=[]
func _init(world):
 level=world
 g=world.g
 leader=g.models.put(level,"wolfrun")
 leader.set_instance_shader_parameter("coat",1.19)
 leader.set_instance_shader_parameter("spirit",.347)
 actors.append(leader)
 for it in level.fight.shrines:actors.append(it.wolf)
 var shadows=PlaneMesh.new()
 shadows.size=Vector2(1.86,3.04)
 shadows.material=g.models.shader("contact")
 var tr=[]
 var data=[]
 for j in actors.size():
  tr.append(Transform3D.IDENTITY)
  data.append(Color(1.,0.,0.,1.))
 pads=g.models.batch(level,shadows,tr,false,data)
 pads.custom_aabb=AABB(Vector3(-180,-40,-180),Vector3(360,132,360))
func reset(fresh):
 entered=!fresh
 free=!fresh
 wake.clear()
 last_sample=.0
 lead=.0
 traveled=.0
 last_position=level.body.position()
 sprinting=[.0,.0]
 ahead=[last_position,last_position]
 for j in actors.size():
  var wolf=actors[j]
  wolf.set_meta("phase",j*.157)
  wolf.set_instance_shader_parameter("fly",0.)
  wolf.set_instance_shader_parameter("gait",0.)
  if j>0 and !level.fight.shrines[j-1].visited:continue
  wolf.position=level.spawn+Vector3(1.76*(1. if j%2==1 else -1.),.01,1.28*j)
  wolf.rotation=Vector3(.0,-level.heading,.0)
  wolf.scale=Vector3.ONE*(1.143 if j==0 else 1.08)
  wolf.set_instance_shader_parameter("rest",1.)
 if fresh:
  leader.position=level.spawn+Vector3(-1.93,.0,-4.73)
  leader.rotation.y=-.12
  leader.set_instance_shader_parameter("glance",1.18)
func track(dt):
 if DisplayServer.get_name()=="headless":return
 var body=level.body
 var p=body.position()
 var t=g.current_t
 var covered=p.distance_to(last_position)
 traveled+=minf(2.,covered)
 last_position=p
 if wake.is_empty() or traveled-last_sample>.48:
  wake.append([traveled,p,body.facing,body.ground,body.air,body.compressed])
  last_sample=traveled
 while wake.size()>89:wake.pop_front()
 if !free and g.state=="run":
  lead=move_toward(lead,1.,dt*3.61)
  var finish_line=[44.,40.,53.][level.stage]
  if p.z<finish_line or p.distance_to(leader.position)>20. or p.z>level.start.z+5. or absf(p.x-level.start.x)>9.7:free=true
 if !free and !entered and traveled>.44:
  lead=.32
  entered=true
 for i in actors.size():
  var wolf=actors[i]
  var distance_sq=wolf.position.distance_squared_to(p)
  # Same skeleton at all distances. Hysteresis avoids switching meshes
  # repeatedly while an animal keeps pace just outside the near radius.
  var bank0=g.models.cache
  var near=[3.,6.,10.,16.][g.models.level]+(1.5 if wolf.mesh==bank0.wolfrun else .0)
  var far=[16.,21.,30.,42.][g.models.level]+(3. if wolf.mesh!=bank0.wolffar else .0)
  var skin=bank0.wolfrun if distance_sq<near*near else bank0.wolfmid if distance_sq<far*far else bank0.wolffar
  if wolf.mesh!=skin:wolf.mesh=skin
  var lag=3.41
  var slot=0
  if i>0:
   var shrine=level.fight.shrines[i-1]
   if !shrine.visited:
    shadow(i,wolf,true)
    continue
   slot=shrine.slot+1
   lag+=slot*1.84
  var desired=wolf.position
  var rest=false
  var land=true
  var flight=.0
  var amount=.0
  var heading=Vector2.UP
  if i==0 and !free:
   var on_path=maxf(0.,level.start.z-p.z)
   var at=level.start
   var z=at.z-on_path-4.73-lead*minf(4.7,on_path*.42)
   var previous=leader.position.z
   var jump_at=[70.,86.,-500.][level.stage]
   if level.stage==1 and z<65.:jump_at=53.5
   # Once the scout leaves the lip it finishes the arc, even if the
   # player stops to aim. It never runs backwards over the crossing.
   if !entered:z=at.z-4.73
   else:
    z=clampf(z,previous-41.*dt,previous)
    if absf(previous-jump_at)<6.1:z=minf(z,previous-22.7*dt)
   var x=at.x-1.93+sin((at.z-z)*.162)*.68
   if absf(z-jump_at)<6.1:
    flight=clampf((jump_at-z+6.1)/12.2,.0,1.)*.55
    at.y=1.79*sin(PI*flight/.55)
    land=false
   var arch=[25.,-100.,80.][level.stage]
   if absf(z-arch)<6.:
    amount=1.-smoothstep(1.8,5.9,absf(z-arch))
   if level.stage==0 and z<56.:
    x-=(1.-smoothstep(46.,55.,z))*4.36
   if level.stage==1 and z<82.:
    x-=smoothstep(.0,1.,clampf((82.-z)/8.,0.,1.))*3.36*smoothstep(63.,70.,z)
    x=lerpf(x,at.x-.85,1.-smoothstep(46.,61.,z))
   if level.stage==2 and z<73.:x-=smoothstep(0.,1.,clampf((73.-z)/8.,0.,1.))*3.61
   desired=Vector3(x,at.y,z)
   rest=!entered or (land and absf(previous-z)<.001)
  else:
   var sample=wake[0]
   for n in range(wake.size()-1,-1,-1):
    if wake[n][0]<=traveled-lag:
     sample=wake[n]
     if n+1<wake.size():
      var older=sample
      var newer=wake[n+1]
      var w=clampf((traveled-lag-older[0])/maxf(.01,newer[0]-older[0]),0.,1.)
      sample=older.duplicate()
      sample[1]=older[1].lerp(newer[1],w)
     break
   desired=sample[1]
   heading=sample[2]
   land=sample[3]
   flight=sample[4]
   amount=sample[5]
   var lateral=Vector2(-heading.y,heading.x)*(1.34+.41*cos(t*1.57+i))*(1. if slot%2 else -1.)
   var next=desired+Vector3(lateral.x,.0,lateral.y)
   var h=level.map.surface(Vector2(next.x,next.z))
   if absf(h-next.y)<.56 and level.map.ray(desired+Vector3.UP*.63,next+Vector3.UP*.63)>=1.:
    desired=next
    desired.y=h
   if slot<2 and !body.scramble and !body.rope and body.ground:
    # The scout and first rescue take turns running alongside. Test
    # their line at paw height so an overtake cannot cut across a void.
    var phase=sin(t*.96-.79+slot*PI)
    var wanted=clampf((phase+.26)*1.2,.0,1.)
    var pace=body.v.length()
    var forward=body.v.normalized()
    var side=Vector2(-forward.y,forward.x)*(-1. if slot==0 else 1.)
    var dest=body.p+forward*(4.1+phase*2.79)+side*(2.3+.52*phase)
    var top=level.map.surface(dest,p.y+.91)
    var point=Vector3(dest.x,top,dest.y)
    var mid=body.p.lerp(dest,.54)
    var walkable=absf(top-p.y)<.78 and absf(level.map.surface(mid,p.y+1.1)-p.y)<.92
    if !walkable or pace<13. or level.map.ray(p+Vector3.UP*.62,point+Vector3.UP*.62)<1.:wanted=.0
    if wanted>.0:ahead[slot]=point
    sprinting[slot]=move_toward(sprinting[slot],wanted,dt*2.4)
    var next_goal=desired.lerp(ahead[slot],sprinting[slot])
    if sprinting[slot]>.001:
     var floor_y=level.map.surface(Vector2(next_goal.x,next_goal.z),next_goal.y+.91)
     var clear=absf(floor_y-next_goal.y)<.51
     if clear and level.map.ray(desired+Vector3.UP*.48,next_goal+Vector3.UP*.48)>=1.:
      desired=next_goal
      desired.y=floor_y
   if desired.distance_to(p)<1.86:desired-=Vector3(heading.x,.0,heading.y)*2.49
   rest=desired.distance_to(wolf.position)<.32 and body.v.length()<.87
  var before=wolf.position
  if i==0 and !free:wolf.position=desired
  else:wolf.position=before.move_toward(desired,dt*minf(47.,10.+body.v.length()+desired.distance_to(before)*1.84))
  var vel=(wolf.position-before)/maxf(.0001,dt)
  var pace=minf(37.,vel.length())
  if pace>2. and Vector2(vel.x,vel.z).length()>.37:heading=Vector2(vel.x,vel.z).normalized()
  var yaw=atan2(-heading.x,-heading.y)
  var bank=clampf(angle_difference(wolf.rotation.y,yaw)*.34,-.19,.19)*smoothstep(2.,16.,pace)
  wolf.rotation.z=lerpf(wolf.rotation.z,bank,1.-exp(-dt*8.7))
  wolf.rotation.y=lerp_angle(wolf.rotation.y,yaw,1.-exp(-dt*13.))
  wolf.rotation.x=lerpf(wolf.rotation.x,clampf(vel.y*.018,-.24,.27),1.-exp(-dt*11.))
  var previous_phase=wolf.get_meta("phase")
  var next_phase=previous_phase+dt*minf(4.1,pace*.21)
  wolf.set_meta("phase",next_phase)
  var k=1.16 if i==0 else 1.09
  wolf.scale=Vector3(k,k*(1.-amount*.62),k)
  wolf.visible=wolf.position.distance_to(p)>1.36
  wolf.set_instance_shader_parameter("gait",next_phase)
  wolf.set_instance_shader_parameter("glance",1.274+.102*cos(t*2.14) if !entered and i==0 else .118*sin(t*1.78))
  wolf.set_instance_shader_parameter("rest",1. if rest else 1.-smoothstep(.23,7.78,pace))
  wolf.set_instance_shader_parameter("fly",float(!land))
  wolf.set_instance_shader_parameter("arc",clampf(flight/.55,.0,1.))
  wolf.set_instance_shader_parameter("spirit",.264+.11*cos(t*2.))
  if land and pace>9. and int(next_phase*2.)!=int(previous_phase*2.):
   var foot=wolf.position+wolf.basis.z*.34+wolf.basis.x*(.146 if int(next_phase*2.)%2 else -.146)
   var surface=level.map.surface(Vector2(foot.x,foot.z),foot.y+.43)
   if absf(foot.y-surface)<.43:
    foot.y=surface+.054
    g.pack.prints.append([t,Transform3D(Basis(Vector3.UP,wolf.rotation.y),foot)])
    g.pack.mist_burst(foot,4 if g.models.level>=2 else 2,.65)
  shadow(i,wolf,land and wolf.visible)
func shadow(index,wolf,visible):
 pads.multimesh.set_instance_transform(index,Transform3D(Basis(Vector3.UP,wolf.rotation.y),wolf.position+Vector3.UP*.078))
 pads.multimesh.set_instance_custom_data(index,Color(.53,.0,.0,1. if visible else .0))
