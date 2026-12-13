extends RefCounted

const COUNT=1780
const NEAR=28
const SPARKS=460
const PRINTS=248
const SPACING=[-2.3,1.1,5.6,7.8,11.6,17.,20.5,26.,31.,46.,53.]
const FLANK=[-2.44,3.33,2.64,-2.76,-4.3,3.93,1.94,-2.64,4.62,-2.1,3.6]
var m
var world
var wolves=[]
var packline=[]
# Remember which side an animal chose until the player's shoulders clear it.
# This prevents a flank swap when they turn across the camera at sprint speed.
var passing:PackedFloat32Array
var herd=[]
var stags=[]
var herd_node
var herds=[]
var herds_at=-900.
var herd_skin
var herd_map=-1
var mist
var spray
var powder=[]
var storm
var seedbank=RandomNumberGenerator.new()
var snow
var phase=0.
var cycle=0.
var tracks
var prints=[]
var track_phase=0.
var slide_dust=.0
var weather=[]
var emits=0
var sprites=0
var light=Vector3.ONE
var smooth_speed=0.
var on_ridge=false
var arrival=0.
var salutation=0.
var shift=0.
var follow=0.
var simulated=DisplayServer.get_name()=="headless"
var falling=0.
var ridge_end=0.
var front_amount=0.
var dead=false
var snow_glints
var gleam=[]
var player_sliding=0.
var cross=0.
var pads
var menu_turn=.0
var vapor
func _init(bank,level,open_country=false):
 m=bank
 world=level
 seedbank.seed=853
 passing.resize(SPACING.size()+NEAR)
 if simulated:return
 snow=cloud(0,4530)
 spray=cloud(1,SPARKS)
 snow_glints=cloud(3,860)
 storm=cloud(2,432)
 if open_country:
  mist=cloud(1,104)
  for j in 104:
   var dist=seedbank.randf_range(151.,292.)
   var dir=Vector3.FORWARD.rotated(Vector3.UP,TAU*float(j)/104.)
   puff(mist,j,dir*dist-Vector3.UP*seedbank.randf_range(3.,35.),seedbank.randf_range(67.,129.),.32,j*2.25)
  mist.visible_instance_count=104
  var marks=PlaneMesh.new()
  marks.size=Vector2(.302,.382)
  marks.material=m.shader("tracks")
  var places=[]
  var alphas=[]
  for j in PRINTS:
   places.append(Transform3D.IDENTITY)
   alphas.append(Color.WHITE)
  tracks=m.batch(world,marks,places,false,alphas)
  tracks.custom_aabb=broad()
  tracks.multimesh.visible_instance_count=0
  return
 var clouds=162+(126 if world.endless else 0)
 mist=cloud(1,clouds)
 for j in 162:
  var s=seedbank.randf_range(18.,world.distance+130.)
  var p=level.at(s,seedbank.randf_range(-66.,66.),1.44)
  puff(mist,j,p,seedbank.randf_range(8.,29.),.102,j*1.31)
 if world.endless:
  for j in range(162,clouds):
   var d=seedbank.randf_range(3852.,4399.)
   var p=level.at(d,0.,seedbank.randf_range(-31.,-17.))
   p+=level.frame(d).x*seedbank.randf_range(-39.,39.)
   puff(mist,j,p,seedbank.randf_range(21.,44.),.41,j*2.66)
 mist.visible_instance_count=clouds
 if level.stage<0:
  vapor=cloud(1,19)
  return
 var shadows=PlaneMesh.new()
 shadows.size=Vector2(1.72,3.19)
 shadows.material=m.shader("contact")
 var footprints=[]
 var weights=[]
 for j in SPACING.size()+NEAR:
  footprints.append(Transform3D.IDENTITY)
  weights.append(Color.TRANSPARENT)
 pads=m.batch(world,shadows,footprints,false,weights).multimesh
 pads.custom_aabb=broad()
 var step_mesh=PlaneMesh.new()
 step_mesh.size=Vector2(.355,.436)
 step_mesh.material=m.shader("tracks")
 var tr=[]
 var custom=[]
 for j in PRINTS:
  tr.append(Transform3D.IDENTITY)
  custom.append(Color.WHITE)
 tracks=m.batch(world,step_mesh,tr,false,custom)
 tracks.custom_aabb=broad()
 tracks.multimesh.visible_instance_count=0
 for j in SPACING.size():
  var obj=m.put(world,"wolfrun" if j<8 else "wolffar")
  obj.scale=Vector3.ONE*(1.22 if j==0 else seedbank.randf_range(.98,1.27))
  obj.set_instance_shader_parameter("coat",1.19 if j==0 else seedbank.randf_range(.57,1.13))
  wolves.append(obj)
  packline.append(Vector3.ZERO)
 var groups={}
 for j in COUNT+NEAR:
  # Families form long groups that funnel past both sides of the pack.
  var a=seedbank.randf_range(-162.,162.)
  var d=seedbank.randf_range(-17.,223.)
  if j<NEAR:
   d=-22.+j*5.64+seedbank.randf_range(-2.,2.)
   a=seedbank.randf_range(1.9,10.1)*(-1. if j%2 else 1.)
  elif j<182:
   a=seedbank.randf_range(-30.,30.)
   if absf(a)<8.16:a+=signf(a)*7.41
  elif absf(a)<7.16:a+=signf(a)*8.22
  a+=sin(d*.048+a*.063)*minf(absf(a)*.086,6.5)
  var k=seedbank.randf_range(.843,1.25)
  var coat=seedbank.randf_range(.49,1.19)
  herd.append(Vector3(a,k,d))
  if j<NEAR:
   var stag=m.put(world,"stagrun")
   stag.scale=Vector3.ONE*k
   stag.set_instance_shader_parameter("coat",coat)
   stag.visible=false
   stags.append(stag)
  else:
   var band=Vector2i(floori((a+180.)/40.),floori((d+24.)/36.))
   if !groups.has(band):groups[band]=[[],[]]
   var parts=groups[band]
   parts[0].append(Transform3D(Basis().scaled(Vector3.ONE*k),Vector3.ZERO))
   parts[1].append(Color(seedbank.randf(),coat,a,d))
 make_pastures()
 herd_node=Node3D.new()
 world.add_child(herd_node)
 herd_node.visible=false
 herd_skin=m.cache.stagfar.surface_get_material(0)
 # Rendering the whole valley as one object forces every animal into
 # every shadow cascade. Cull small families against each frustum instead.
 for band in groups:
  var batch=m.batch(herd_node,"stagfar",groups[band][0],true,groups[band][1])
  herds.append([batch,band.x*40.-160.,band.y*36.-6.])
func budget(grade:int):
 if simulated:return
 snow.visible_instance_count=[630,1580,3200,4530][grade]
 for j in range(1,wolves.size()):
  wolves[j].mesh=m.cache.wolfrun if j<[1,2,3,5][grade] else m.cache.wolfmid if j<[4,6,8,10][grade] else m.cache.wolffar
 for group in herds:
  var row=group[0].multimesh
  row.visible_instance_count=ceili(row.instance_count*[.16,.37,.73,1.][grade])
 if world.get("hero"):world.hero.mesh=m.cache.wolfrun if grade<=1 else m.cache.wolfhero
func weather_in_town(dt,t,body,shade,wind):
 track_phase=phase
 phase+=dt*minf(4.22,minf(body.v.length()*.231,2.78+body.v.length()*.031))
 if simulated:return
 var p=body.position()
 var direction=body.flat().normalized()
 for mat in weather:
  mat.set_shader_parameter("light",shade)
  mat.set_shader_parameter("motion",wind)
  mat.set_shader_parameter("clock",t)
 weather[0].set_shader_parameter("amount",.72 if world.stage==0 else 1.3)
 if body.ground and floori(phase*2.)!=floori(track_phase*2.):
  var side=1. if floori(phase*2.)%2==0 else -1.
  var position=p+Vector3.UP*.067+direction.cross(Vector3.UP)*side*.19
  prints.append([t,Transform3D(Basis(Vector3.UP,atan2(-direction.x,-direction.z)),position)])
  mist_burst(p-direction*.59,3,.44,-direction*1.41)
 if body.sliding:
  # Keep a high refresh display from producing more powder than a
  # 60 Hz one. A skid should spray the outside of the turn.
  slide_dust+=dt*42.
  if slide_dust>=1.:
   var drift=clampf(body.carve_angle,-1.,1.)
   var side=direction.cross(Vector3.UP)*-drift
   mist_burst(p-direction+side*.53,int(slide_dust),.67,-direction*2.+side*3.)
   slide_dust-=floorf(slide_dust)
 else:slide_dust=.0
 update_tracks(t,shade)
 dust(dt)
func broad():
 return AABB(Vector3(-3200,-850,-5600),Vector3(6400,1600,7000))
func cloud(mode,count):
 var mat=m.shader("weather",{"soft_tex":preload("res://art/mist.png"),"billow":preload("res://art/billows.png"),"mode":mode})
 mat.render_priority=[-8,-10,-12,-6][mode]
 var q=QuadMesh.new()
 q.material=mat
 var tr=[]
 var customize=[]
 for i in count:
  tr.append(Transform3D(Basis(),Vector3(seedbank.randf_range(-21,21),seedbank.randf_range(-17,17),seedbank.randf_range(-20,20))))
  customize.append(Color(seedbank.randf(),seedbank.randf_range(.01,.049),seedbank.randf_range(.39,1.)))
 var obj=m.batch(world,q,tr,false,customize)
 obj.custom_aabb=broad()
 weather.append(mat)
 if mode!=0:obj.multimesh.visible_instance_count=0
 return obj.multimesh
func puff(mm,i,p,size,alpha,angle):
 mm.set_instance_transform(i,Transform3D(Basis(),p))
 mm.set_instance_custom_data(i,Color(angle,size,alpha))
func reset():
 slide_dust=.0
 powder.clear()
 prints.clear()
 passing.fill(.0)
 gleam.clear()
 phase=0.
 cycle=0.
 emits=0
 smooth_speed=0.
 arrival=0.
 follow=0.
 falling=0.
 ridge_end=0.
 front_amount=0.
 on_ridge=false
 dead=false
 for j in packline.size():packline[j]=Vector3.ZERO
func rebase(delta,span):
 if simulated:return
 for p in powder:p[0]+=delta
 for p in gleam:p[0]+=delta
 for p in prints:
  p[0]-=span
  p[1].origin+=delta
 ridge_end=0.
func mist_burst(p,n,v=1.,dir=Vector3.ZERO):
 if simulated:return
 for j in n:
  var angle=seedbank.randf_range(0,TAU)
  var kick=Vector3(cos(angle)*1.6,seedbank.randf_range(.63,2.8),sin(angle)*1.6)
  powder.append([p,.0,angle,v*seedbank.randf_range(.56,1.28),kick+dir])
  for k in 3:
   var vel=kick*seedbank.randf_range(.9,2.63)+dir+Vector3(seedbank.randf_range(-1.,1.),.15,seedbank.randf_range(-1.,1.))
   gleam.append([p,vel,.0,angle+.7*k])
func tick(dt,s,t,speed,threat,shade,player,altitude,ridge,flight):
 track_phase=phase
 phase+=dt*minf(4.19,minf(speed*.177,2.87+speed*.0227))
 if simulated:return
 light=shade
 cycle+=dt
 smooth_speed=lerpf(smooth_speed,speed,1.-exp(-dt*9.))
 for mat in weather:
  mat.set_shader_parameter("clock",t)
  mat.set_shader_parameter("light",shade)
  mat.set_shader_parameter("motion",smooth_speed/39.)
 weather[0].set_shader_parameter("amount",.63+threat*2.3)
 if world.stage<0:
  exhale(world.hero,t)
  return
 pads.visible_instance_count=SPACING.size()
 var emit=cycle>=.035 and speed>4.
 if emit:
  cycle=0.
  emits+=1
 if ridge and !on_ridge:
  for j in 6:
   mist_burst(world.at(s-1.1,(j-2.5)*1.73,.076),6,2.2)
 if !ridge and on_ridge:
  ridge_end=s
  for j in [-1,1]:mist_burst(world.at(s+1.8,player+j*.83,.15),16,1.27)
 on_ridge=ridge
 var from_s=-300.
 var to_s=400.
 var approach=0.
 var next_drop=null
 for drop in world.drops:
  var d=s-drop[0]
  if d< -148. or d>463.:continue
  next_drop=drop
  from_s=d
  to_s=-d
  approach=smoothstep(-93.,-5.,d)*(1.-smoothstep(84.,147.,d))
  break
 var close=0.
 if world.stage==0 and !world.endless and s<96.:
  close=smoothstep(16.,51.,s)*(1.-smoothstep(68.,97.,s))
 var rest=1.-smoothstep(.0,12.,speed)
 var dir=world.frame(s)
 var phase_delta=phase-track_phase
 follow=lerpf(follow,player,1.-exp(-dt*6.3))
 var routes=[]
 for it in world.items:
  if it.s<s-99.:continue
  if it.s>s+85.:break
  if it.type in ["log","rock","wall","gap","arch","gate","rift","drop","tree","split"]:routes.append(it)
 for j in wolves.size():
  var wolf=wolves[j]
  var side=signf(FLANK[j])
  var p=j*2.229+1.33
  var ahead=SPACING[j]+(4.6+j*.47)*sin(.5*t+p*2.12)+2.74*cos(.94*t+p)
  var lane=FLANK[j]+1.62*sin(t*.74+p)+.74*cos(t*1.06+j*3.21)
  var gaze=-.154*sin(t*.93+p)
  if j==0:
   ahead=lerpf(2.68+5.47*sin(t*.69-1.919),-.55,close)
   lane=lerpf(-2.59+1.27*cos(t*.83),player-1.248,close)
   gaze=lerpf(.26+.3*sin(t*.7),1.323,smoothstep(.16,.84,salutation))
  elif j==1:
   ahead=1.55+3.61*sin(t*.81+4.141)
   lane=3.36+1.42*sin(t*.74-1.18)
  if s<36. and world.stage==0 and !world.endless:
   var enter=1.-smoothstep(12.,44.,s)
   if j==0:ahead=lerpf(ahead,-2.83,enter)
   elif j==1:ahead=lerpf(ahead,-2.6,enter)
   else:ahead+=enter*12.
  if j==2 and close>.02:
   lane=lerpf(lane,4.91,close)
   ahead+=close*6.
  if j>=2 and j%3==2:
   lane=4.01*cos(.49*t+p)
  if rest>.02:
   lane=lerpf(lane,side*(1.51+.58*j),rest)
   ahead=lerpf(ahead,1.53+2.33*j,rest)
  if approach>.001:
   var flank=[-3.15,5.19,-6.44,3.53,-3.05,4.83,-5.7,6.83,3.24,-2.44,2.71][j]
   lane=lerpf(lane,flank+follow*.63,approach)
   ahead=lerpf(ahead,[5.76,7.51,15.37,20.82,28.,37.,43.,52.,58.,63.,73.][j]+.59*sin(p),approach)
  var dist=s+ahead
  for it in routes:
   var u=dist-it.s
   if u>26. or u< -33.:continue
   var v=smoothstep(-32.,-5.,u)*(1.-smoothstep(4.,26.,u))
   if it.type=="tree" and absf(lane-it.arg)<1.64 and j!=0:
    lane=lerpf(lane,it.arg+signf(FLANK[j]-it.arg)*1.71,v)
   if it.type=="rock" and absf(FLANK[j]-it.arg)<3.72:
    var evasion=signf(FLANK[j]-it.arg)
    if absf(it.arg)>2.5:evasion=-signf(it.arg)
    lane=lerpf(lane,it.arg+evasion*(3.15+.33*(j%3)),v)
   if it.type=="gate":lane=lerpf(lane,it.arg+side*(.61+.38*(j%3)),v)
  if j>0 and world.stage==0 and s<83.:ahead+=close*4.73
  if close>.7 and j==0:lane=player-1.248
  lane=clampf(lane,-6.84,6.84)
  var split=world.fork_amount(dist)
  if split>.0:lane=lerpf(lane,side*(7.16+absf(FLANK[j])+.51*sin(t+j)),split)
  var last=packline[j]
  if last!=Vector3.ZERO and dt>.0:
   var pace=1.-exp(-dt*(17. if j==0 and close>.2 else 10.6))
   lane=lerpf(last.x,lane,pace)
   ahead=lerpf(last.y,ahead,pace)
  if j==0 and close>.46:passing[0]=-1.
  lane=separate(j,ahead,lane,player,1.46-.26*close if j==0 else 1.49)
  var slope=(lane-last.x)/maxf(.01,dt*speed)
  var tangent=clampf(slope,-.42,.42) if last!=Vector3.ZERO and dt>0. and speed>2. else 0.
  if ridge:tangent-=.12*side*smoothstep(.01,.41,flight)
  packline[j]=Vector3(lane,ahead,tangent)
  dist=s+ahead
  var ground=world.at(dist,lane)
  var y=0.
  var air=0.
  var arc=.45
  var pitch=atan((world.elevation(dist+1.)-world.elevation(dist-1.))*.5)
  for it in routes:
   var u=dist-it.s
   if it.type=="drop" and u>0. and u<151.:
    var seconds=u/maxf(35.,smooth_speed)
    var change=world.elevation(it.s)+seconds*8.85-10.5*seconds*seconds-ground.y
    if ridge:
     var ydiff=clampf(1.-flight*.68,0.,1.)*.267*j+.28*sin(flight*3.4+j)-flight*(.57+j*.24)
     if j<4:ydiff-=.248*j+flight*(j*1.13+1.86)
     else:ydiff-=minf(42.,(1.28*j+flight*3.11)*j*.27)
     change=altitude+ydiff-ground.y
     seconds=flight+.083*j
    if ridge_end>0. and s>=ridge_end and s-ridge_end<60.:change=0.
    y=maxf(0.,change)
    arc=clampf(seconds/2.57,0.,1.)
    air=smoothstep(.0,1.2,y)
    pitch=lerpf(pitch,.137-.913*arc,air)
   elif it.type=="split" and absf(u)<16.:
    if it.arg*lane>.0:
     arc=clampf((u+14.)/29.,0.,1.)
     y=6.41*arc*(1.-arc)
     air=smoothstep(.0,.91,y)
     pitch=lerpf(pitch,.37-.78*arc,air)
    else:y-=.145*(1.-smoothstep(2.,9.,absf(u)))
   elif it.type in ["log","wall","gap","rock","gate"] and u<99.:
    if it.type=="rock" and absf(lane-it.arg)>2.4:continue
    if it.type=="gate" and absf(lane-it.arg)<2.4:continue
    var cross_d=it.arg if it.type=="gap" else .0
    var w=(u+12.+1.6*sin(p))/(28.+cross_d)
    if w>0. and w<1.:
     var altitude2=1.41 if it.type=="log" else 4.46 if it.type=="wall" else 3.62
     arc=w
     y=4.*w*(1.-w)*altitude2
     air=smoothstep(.0,.99,y)
     pitch=lerpf(pitch,.38-.82*w,air)
   elif it.type=="arch" and absf(u)<8.:
    y-=.169*(1.-smoothstep(2.,8.,absf(u)))
  wolf.position=ground+Vector3.UP*y
  contact(j,dist,lane,ground,pitch,y,tangent,shade.z)
  wolf.rotation=Vector3(pitch,-world.angle_at(dist)-atan(tangent),.046*sin(t*3.+p)+world.bank_angle(dist)*.67+.245*tangent)
  var rhythm=.953+.064*absf(sin(6.*j))
  var gait=phase*rhythm+p
  wolf.set_instance_shader_parameter("gait",gait)
  wolf.set_instance_shader_parameter("fly",air)
  wolf.set_instance_shader_parameter("arc",arc)
  wolf.set_instance_shader_parameter("rest",rest)
  wolf.set_instance_shader_parameter("glance",gaze)
  if j==0:
   wolf.set_instance_shader_parameter("spirit",salutation)
   wolf.mesh=m.cache.wolfhero if m.level>=2 and close>.05 and ahead<4.6 else m.cache.wolfrun if m.level>0 else m.cache.wolfmid
  var beat=int(floor((gait-.053)*4.))
  var planted=beat!=int(floor((gait-phase_delta*rhythm-.053)*4.))
  if planted and y<.18 and !world.pit(dist):
   var contact=world.at(dist-.22,lane+(.14 if beat%2 else -.14),.043)
   var rot=world.frame(dist)*Basis(Vector3.FORWARD,world.bank_angle(dist))*Basis(Vector3.RIGHT,pitch)
   prints.append([dist,Transform3D(rot,contact)])
   if ahead<34. and ahead>-2.:
    mist_burst(contact,2 if j<4 else 1,0.94,world.frame(dist).z*2.25)
  if emit and j<7 and y<.23 and ahead>0.:
   mist_burst(ground+Vector3.UP*.14+dir.z*.48,1,.63,dir.z*.53)
 if next_drop and from_s> -123. and from_s<424.:
  migrate(next_drop,from_s,s,t,player,emit)
 else:
  herd_node.visible=false
  for stag in stags:stag.visible=false
 if emit and speed>4. and !ridge:
  var close_turn=clampf(absf(cross)*6.,0.,1.)
  if close_turn>.13 or player_sliding>.14:
   var signum=signf(cross) if close_turn>.1 else (1. if emits%2==0 else -1.)
   mist_burst(world.at(s+1.21,player-signum*.84,.073),1,.54+player_sliding*.22)
 update_tracks(s,shade)
 dust(dt)
 avalanche(s,threat,t,from_s)
func exhale(hero,t):
 # A brief condensation plume follows the nose during the idle head turn.
 var breath=fposmod(t+.38,2.72)
 var snout=Vector3(.419*sin(menu_turn),1.058,-.651-.425*cos(menu_turn))
 var air=hero.basis*Vector3(sin(menu_turn),-.082,-cos(menu_turn))
 var origin=hero.position+hero.basis*snout
 var used=0
 for j in 19:
  var life=breath-j*.022
  if life<.0 or life>.92:continue
  var p=origin+air*life*.826+Vector3(.017*cos(j),life*life*.289+.016*sin(j),.057*sin(3.*j))
  var alpha=smoothstep(.0,.14,life)*(1.-smoothstep(.17,.86,life))*.064
  puff(vapor,used,p,.075+life*.61,alpha,j*1.766+life)
  used+=1
 vapor.visible_instance_count=used
func contact(j,d,lane,p,slope,altitude,turn,shade):
 if altitude>.93 or world.pit(d):
  pads.set_instance_custom_data(j,Color.TRANSPARENT)
  return
 var basis=world.frame(d)*Basis(Vector3.FORWARD,world.bank_angle(d))*Basis(Vector3.RIGHT,slope)*Basis(Vector3.UP,-turn)
 pads.set_instance_transform(j,Transform3D(basis,p+Vector3.UP*.067))
 pads.set_instance_custom_data(j,Color(shade,0.,0.,1.-smoothstep(.0,.93,altitude)))
func separate(index,ahead,lane,player,radius):
 var offset=ahead-.28
 if absf(offset)>4.7:
  passing[index]=.0
  return lane
 if passing[index]==.0:
  passing[index]=signf(lane-player) if absf(lane-player)>.02 else -1.
 var side=passing[index]
 var overlap=radius-side*(lane-player)
 if overlap<=0.:return lane
 var strength=1.-smoothstep(2.19,4.7,absf(offset))
 return lane+side*overlap*strength
func update_tracks(s,shade):
 for j in range(prints.size()-1,-1,-1):
  if prints[j][0]<s-3.:prints.remove_at(j)
 var tr=tracks.multimesh
 tr.visible_instance_count=mini(PRINTS,prints.size())
 for j in tr.visible_instance_count:
  tr.set_instance_transform(j,prints[j][1])
  tr.set_instance_custom_data(j,Color(shade.z,0.,0.))
func dust(dt):
 for j in range(powder.size()-1,-1,-1):
  var part=powder[j]
  part[1]+=dt
  if part[1]>.67:powder.remove_at(j)
 spray.visible_instance_count=mini([25,56,99,SPARKS][m.level],powder.size())
 for j in spray.visible_instance_count:
  var p=powder[j]
  var a=p[1]
  var point=p[0]+p[4]*a-Vector3.UP*(a*a*.86)
  puff(spray,j,point,(.42+4.12*pow(a,.75))*p[3],.36*(1.-smoothstep(.062,.665,a)),p[2]+a*1.13)
 for j in range(gleam.size()-1,-1,-1):
  var part=gleam[j]
  part[2]+=dt
  if part[2]>.539:gleam.remove_at(j)
 snow_glints.visible_instance_count=mini([62,162,440,860][m.level],gleam.size())
 for j in snow_glints.visible_instance_count:
  var p=gleam[j]
  var a=p[2]
  var point=p[0]+p[1]*a-Vector3.UP*a*a*6.5
  puff(snow_glints,j,point,.015+.034*absf(sin(p[3]*9.)),1.-a*1.84,p[3])
# Bake a 3-metre sampling grid over each valley once. The migrating herd
# reads its route and slope in the vertex stage. Only the foreground animals
# that can move across the player's line need individual scene updates.
var pastures=[]
func make_pastures():
 if simulated:return
 for drop in world.drops:
  var im=Image.create(129,132,false,Image.FORMAT_RGBAF)
  for row in 132:
   var d=drop[0]+row*3.
   var theta=world.angle_at(d)
   for column in 129:
    var lane=(column-64.)*3.
    var p=world.at(d,lane,-.027)
    if world.pit(d) and absf(lane)<29.:p.y-=6.
    im.set_pixel(column,row,Color(p.x,p.y,p.z,theta))
  pastures.append(ImageTexture.create_from_image(im))
func migrate(drop,travel,s,t,player,emit):
 herd_node.visible=true
 pads.visible_instance_count=SPACING.size()+NEAR
 var mat=herd_skin
 var focus=drop[0]+92.+travel*.432
 if absf(focus-herds_at)>7.:
  herds_at=focus
  for patch in herds:
   var center=world.at(focus+patch[2],patch[1])
   var extent=Vector3(51.,32.,37.)
   patch[0].custom_aabb=AABB(center-extent,extent*2.)
 mat.set_shader_parameter("clock",phase*.275)
 mat.set_shader_parameter("roam",Vector3(travel,t,drop[0]))
 var field=world.drops.find(drop)
 if herd_map!=field:
  herd_map=field
  mat.set_shader_parameter("ground",pastures[field])
 var dir=world.frame(s).z
 for j in NEAR:
  var data=herd[j]
  var d=drop[0]+92.+travel*.453+data.z
  var relative=d-s
  var stag=stags[j]
  stag.visible=relative> -13.
  if !stag.visible:
   pads.set_instance_custom_data(j+SPACING.size(),Color.TRANSPARENT)
   continue
  var x=data.x+sin(t*.83+j*3.37)*1.49
  var pan=.215*cos(j*4.4)
  var avoid=signf(data.x)
  var proximity=1.-smoothstep(-5.,25.,relative)
  var lane=lerpf(x,player*.47+avoid*(2.34+absf(x)*.76),proximity)
  if j%5==2:
   lane=avoid*lerpf(-5.,7.6,1.-smoothstep(1.,44.,relative))
  lane=separate(SPACING.size()+j,relative,lane,player,1.82)
  pan-=sin(PI*proximity)*avoid*.48
  var pos=world.at(d,lane)
  stag.position=pos
  contact(j+SPACING.size(),d,lane,pos,.0,.0,pan,light.z)
  stag.rotation=Vector3(.018*sin(phase*TAU+5.*j),-world.angle_at(d)+pan,world.bank_angle(d)+.034*cos(t+j))
  stag.set_instance_shader_parameter("gait",phase*(.73+.09*cos(j*3.))+j*.316)
  if emit and relative>-.3 and relative<50.:
   mist_burst(pos+dir*.43+Vector3.UP*.064,2,1.34,dir*2.89)
 if emit:
  for j in range(NEAR+emits%11,410,11):
   var data=herd[j]
   var d=drop[0]+92.+travel*.432+data.z
   if d-s<4. or d-s>129. or absf(data.x)>62.:continue
   mist_burst(world.at(d,data.x,.18),1,2.47)
func avalanche(s,threat,t,travel):
 storm.visible_instance_count=0
 var grading=smoothstep(114.,292.,travel)*(1.-smoothstep(344.,439.,travel))
 var level=minf(1.,maxf(threat,grading))
 front_amount=level
 if level<.004:return
 # Build connected rolling fronts, bottom to crest, each with its own
 # turbulence. Use the near tangent so far bends never point into a billow.
 var index=0
 var axis=world.frame(s+13.)
 var base=world.base_at(s,0.)
 for side in [-1.,1.]:
  var delay=.51+.48*side
  var approach=smoothstep(.035+delay*.11,.88+delay*.12,level)
  if approach<.007:continue
  for k in range(3,-1,-1):
   for j in 32:
    var a=j*1.6721+k*5.83+11.*side
    var d=fmod(j*5.048+12.74*k+t*(3.6+k*.68),161.54)-24.
    var arc=.5+.5*sin(d*.062+t*.73+side)
    var surf=.51+.34*sin(a*.932+t*.814)+.16*sin(a*2.61+t*1.42)
    var width=12.8+8.85*k+4.6*surf+3.84*arc
    var lane=side*(14.4+.42*width+4.3*k+surf*3.9+(1.-approach)*43.+sin(d*.078+side)*3.6)
    var height=(-3.8+4.16*k+surf*(5.+1.34*k)+arc*(1.83+1.85*k))
    if k==0:
     lane-=side*6.5
     height-=1.3
    var p=base+axis.x*lane-axis.z*d
    p.y=world.elevation(s+d)+height
    var alpha=level*smoothstep(-21.,5.,d)*(1.-smoothstep(96.,128.,d))*1.18
    if alpha<.007:continue
    puff(storm,index,p,width,alpha,absf(a)+.091*sin(t*.58+a))
    index+=1
 storm.visible_instance_count=index
func slide_front(s,gap,t):
 if simulated:return
 var start=mini(199,storm.visible_instance_count)
 storm.visible_instance_count=start+230
 var e=world.frame(s)
 var focus=world.at(s,0.,0.)+e.z*gap
 for j in 230:
  var a=j*1.681
  var u=fmod(a*7.27,186.)-93.
  var crest=(.5+.34*sin(j*.683+t*.64)+.16*cos(j*1.233-t*.23))*47.
  var b=crest*.58+sin(a+t*1.86)*3.8+cos(j*.82)*5.2
  var p=focus+e.x*u+Vector3.UP*(crest-.83+6.5*sin(u*.09))+e.z*b
  puff(storm,j+start,p,36.+sin(a+t*1.06)*9.3+(crest*.32),1.28,a+t*.37)
