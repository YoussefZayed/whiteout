extends RefCounted
## Wind casts are traced through the walkable geometry. Targets only enter
## the reticle when a line of sight exists, even on the other side of a roof.
const Layout=preload("res://src/hunt/layouts.gd")
const Crystal=preload("res://src/hunt/crystal.gd")
const UP=Vector3.UP
var world
var g
var effects
var mat
var pillar
var disk
var targets=[]
var shrines=[]
var birds=[]
var curtains=[]
var king
var home
var goal
var flare
var rng=RandomNumberGenerator.new()
var closest
var aim_point=Vector3.ZERO
var snap=.0
var flash=.0
var last_shot=0.
var phase_time=0.
var shots=0
var hits=0
var stopped=0
var counters=0
var charges=[]
var last_flash=Vector3.ZERO
var pulse=0.
var heat=0.
var since=.0
var intro=true
var hit_from=Vector3.ZERO
var arrow_left=.0
var hit_direction=Vector3.ZERO
var visuals=true
var announce=.0
var first_clear=false
func _init(level):
 world=level
 g=level.g
 effects=g.relics
 visuals=DisplayServer.get_name()!="headless"
 rng.seed=23061+world.stage
 mat=g.models.shader("seal",{"frost":g.models.grain})
 pillar=g.models.shader("beacon",{"veil":g.models.grain})
 disk=g.models.shader("strike",{"dust":g.models.grain})
 home=Layout.EXITS[world.stage]
 for origin in Layout.SCOUTS[world.stage]:make_shrine(origin)
 for data in Layout.BARRIERS[world.stage]:make_curtain(data)
 for pp in Layout.GUARDS[world.stage]:make_guard(Vector3(pp[0],pp[1],pp[2]))
 if world.stage==2:
  make_guard(home+UP*14.,true)
  king=birds.back()
 goal=effects.root()
 goal.position=home+UP*.09
 beacon(goal,1.)
 circle(goal,8.7,1.,1.)
 effects.motes(goal,123,2).position=Vector3.UP*.96
 goal.visible=false
 flare=OmniLight3D.new()
 flare.light_color=Color("b7eeff")
 flare.omni_range=5.43
 flare.omni_attenuation=1.4
 flare.visible=false
 world.add_child(flare)
func circle(parent,size,style=.0,saved=.0):
 var obj=effects.prop(parent,"plane",Vector3(0,.092,0),Vector3(size*.5,1.,size*.5))
 obj.material_override=disk
 obj.cast_shadow=0
 obj.set_instance_shader_parameter("style",style)
 obj.set_instance_shader_parameter("saved",saved)
 return obj
func beacon(parent,style=.0):
 var beam=effects.prop(parent,"sheet",Vector3.ZERO,Vector3.ONE)
 beam.material_override=pillar
 beam.cast_shadow=0
 beam.extra_cull_margin=33.
 beam.set_instance_shader_parameter("style",style)
 return beam
func target(kind,anchor,r,hp):
 var entry={"kind":kind,"point":anchor,"node":null,"size":r,"hp":hp,"max_hp":hp,"skin":null,"breakup":.0,"block":null,"hot":.0,"active":true,"gem":null}
 targets.append(entry)
 return entry
func make_shrine(origin):
 var node=effects.root()
 node.position=origin+UP*.127
 var v=target("seal",origin+UP*1.14,1.84,3+int(world.stage==2))
 v.node=node
 v.spot=origin
 v.index=shrines.size()
 v.bond=effects.root()
 v.bond.position=node.position
 v.marker=beacon(v.bond)
 v.dial=circle(v.bond,6.51,1.)
 v.wolf=g.models.put(world,"wolffar",node.position+UP*.021)
 v.wolf.scale=Vector3.ONE*1.28
 v.wolf.rotation.y=PI
 v.wolf.set_instance_shader_parameter("rest",1.)
 v.wolf.set_instance_shader_parameter("spirit",.81)
 v.wolf.set_instance_shader_parameter("coat",.81+v.index*.079)
 v.slot=-1
 v.visited=false
 effects.motes(node,81,4).position.y=.57
 shrines.append(v)
 var shell=Crystal.new(14761+v.index)
 for n in 16:
  var a=n*TAU/16.
  var dir=Vector3(sin(a),0.,cos(a))
  var h=rng.randf_range(.55,1.1) if n%4 in [0,1] else rng.randf_range(1.73,2.82)
  var at=dir*(1.29+.152*cos(a*3.))+UP*(h*.39)
  var scale=Vector3(rng.randf_range(.13,.34),h*.61,rng.randf_range(.18,.39))
  if visuals:shell.grow(at,scale,Vector3(.181,a,-.28))
 if visuals:shell.bake(world,v,mat)
func make_curtain(data):
 var a=deg_to_rad(data[2])
 var len0=data[3]
 var p=Vector2(data[0],data[1])
 var elevation=world.map.surface(p,3.)
 var location=Vector3(p.x,elevation,p.y)
 var v=target("ice",location+UP*1.31,1.63,2 if world.stage==0 else 3)
 v.node=effects.root()
 v.node.position=location
 v.node.rotation.y=-a
 v.block=world.map.insert(p,Vector2(len0,2.041),elevation-.241,elevation+3.28,a,"shard")
 v.length=len0
 curtains.append(v)
 var shell=Crystal.new(11691+curtains.size())
 var count=ceili(len0/.57)
 for j in count:
  var x=len0*((j+.5)/count-.5)
  var k=1.-pow(2.*x/len0,2.)
  var h=1.87+1.11*k+.61*sin(j*2.72)
  var rot=Vector3(rng.randf_range(-.21,.213),.023,.104*sin(j))
  if visuals:
   shell.grow(Vector3(x,h*.44,.0),Vector3(.499,h*.62,.62),rot)
   shell.grow(Vector3(x,.013,.12),Vector3(.71,.73,.847),rot)
 if visuals:shell.bake(world,v,mat)
 var emblem=effects.prop(v.node,"ravenfar",Vector3(0,1.47,.73),Vector3.ONE*.72)
 emblem.set_instance_shader_parameter("charge",.91)
 effects.motes(emblem,47,4)
func make_guard(pos,boss=false):
 var hp=(2 if world.stage<=1 else 3) if !boss else 26
 var v=target("king" if boss else "raven",pos,3.24 if boss else 1.04,hp)
 v.node=effects.raven(boss)
 if !boss:v.node.mesh=g.models.cache.ravenfar
 v.node.position=pos
 v.origin=pos
 v.vel=Vector3.ZERO
 v.phase=rng.randf_range(0.,TAU)
 v.index=birds.size()
 v.lock=effects.root()
 v.ring=circle(v.lock,6.32 if boss else 5.21)
 v.lock.visible=false
 v.pounce=.0
 v.evaded=false
 v.wait=.0
 v.king=boss
 v.retreat=.0
 v.rot=0.
 v.reach=0.
 v.alert=false
 birds.append(v)
func reset(fresh):
 charges.clear()
 arrow_left=.0
 since=.0
 announce=.0
 if fresh:
  intro=true
  shots=0
  hits=0
  stopped=0
  counters=0
  phase_time=0.
  first_clear=false
  for v in shrines:
   v.visited=false
   v.slot=-1
   v.wolf.visible=true
   v.wolf.position=v.node.position+UP*.021
   v.wolf.scale=Vector3.ONE*1.28
   v.wolf.set_instance_shader_parameter("rest",1.)
   v.wolf.set_instance_shader_parameter("spirit",.81)
   v.marker.set_instance_shader_parameter("style",.0)
   v.dial.set_instance_shader_parameter("saved",.0)
 for it in targets:
  it.hot=.0
  if fresh:it.hp=it.max_hp
  it.active=it!=king and it.hp>0
  it.node.visible=it.active
  if it.block:it.block.enabled=it.active
  if it.skin:
   it.skin.visible=it.active
   it.skin.set_instance_shader_parameter("heat",.0)
   it.skin.set_instance_shader_parameter("fracture",1.-float(it.hp)/it.max_hp)
   it.skin.set_instance_shader_parameter("breakup",.0)
   it.breakup=.0
 for v in shrines:v.bond.visible=!v.visited
 for v in birds:
  if fresh:v.evaded=false
  v.wait=1.5+fposmod(v.phase,1.34)
  v.lock.visible=false
  v.node.position=v.origin
  v.alert=false
  v.retreat=.0
  v.pounce=.0
  v.vel=Vector3.ZERO
 goal.visible=false
 flare.visible=false
 flash=.0
 g.target=null
 if world.found==shrines.size():open_gate()
 effects.clear_effects()
func open_gate():
 goal.visible=true
 if king and king.hp>0:
  phase_time=.0
  king.node.visible=true
  king.active=true
  goal.visible=false
  king.wait=1.13
  g.toast("BREAK THE STORM CROWN",2.42)
  g.sound.play("cry",.67,.78)
 else:
  g.sound.play("howl",.5)
  g.toast("RETURN TO THE GOLDEN GATE",2.2)
 announce=1.61
func flare_at(point,cold=true):
 if !g.native_renderer:return
 flare.visible=true
 flare.position=point
 flare.omni_range=5.42 if cold else 8.72
 flare.light_color=Color("b4efff") if cold else Color("ff6639")
 flash=.129 if cold else .25
func update(dt,live):
 var t=g.current_t
 var pos=world.body.position()
 mat.set_shader_parameter("clock",t)
 pillar.set_shader_parameter("clock",t)
 disk.set_shader_parameter("clock",t)
 arrow_left=maxf(.0,arrow_left-dt)
 pulse=maxf(.0,pulse-dt*2.23)
 announce=maxf(.0,announce-dt)
 flash=maxf(0.,flash-dt)
 flare.visible=flash>.0
 flare.light_energy=5.42*pow(flash*6.,2.)
 for it in targets:
  if it.hot>.0:
   it.hot=maxf(0.,it.hot-dt*7.6)
   if it.skin:it.skin.set_instance_shader_parameter("heat",it.hot)
  if it.skin and !it.active and it.skin.visible:
   it.breakup+=dt
   it.skin.set_instance_shader_parameter("breakup",it.breakup)
   if it.breakup>.60:it.skin.visible=false
 if live:since+=dt
 if king and king.active:phase_time+=dt
 for it in shrines:
  if it.visited:continue
  var d=it.spot-pos
  if d.length_squared()>.084:it.wolf.rotation.y=atan2(d.x,d.z)
  it.wolf.set_instance_shader_parameter("glance",.27*sin(t*1.27+it.index))
  it.wolf.set_instance_shader_parameter("spirit",.48+.32*sin(t*1.92))
  it.dial.set_instance_shader_parameter("amount",.16+.146*sin(t*2.31))
  if live and d.length()<3.77 and absf(d.y)<2.11:
   if it.active and (g.dash>.0 or g.howl>.0):strike(it,it.hp,it.point)
   if !it.active:rescue(it)
 for v in curtains:
  if !v.active:continue
  var local=v.block.local(world.body.p)
  if v.block.enabled and (absf(local.x)>v.length*.5+.54 or absf(local.y)>2.12 or pos.y>v.point.y+2.22):continue
  if live and (!v.block.enabled or g.dash>.0 or g.howl>.0):strike(v,v.hp,v.point)
 for v in birds:
  if v.active:bird(v,dt,live)
 if live and goal.visible and home.distance_to(pos)<4.69 and absf(pos.y-home.y)<2.73 and announce<1.32:world.finish()
func rescue(v):
 v.visited=true
 v.bond.visible=false
 v.slot=world.found
 world.found+=1
 world.ghost.rescue()
 world.progress.append(v.index)
 world.spawn=v.spot+UP*.12
 world.heading=atan2(home.x-v.spot.x,v.spot.z-home.z)
 g.checkpoint=world.found
 world.health=mini(4,world.health+1)
 g.safety=maxf(g.safety,1.61)
 g.sound.play("chime",.54,.86+.091*world.found)
 effects.burst(v.node.position+UP*1.1,"gold",38)
 g.pack.mist_burst(v.node.position,18,1.58)
 g.reward(820,21.)
 g.toast("PACK REUNITED    /    %d OF %d"%[world.found,shrines.size()],1.5)
 g.sound.play("howl",.29,1.184)
 if world.found==shrines.size():open_gate()
func bird(v,dt,live):
 var t=g.current_t
 var player=world.body.position()
 var place=v.node.position
 var d=player-place
 var length=d.length()
 var phase=v.phase
 var duel=v.king
 var rhythm=1.28 if !duel else 1.53
 var desired=v.origin+Vector3(2.26*sin(t*rhythm+phase),.58*sin(t*2.1+phase),1.82*cos(t*rhythm+phase))
 var size=1.224 if !duel else 3.59
 if !duel and length>91.:
  v.node.visible=false
  if v.pounce>.0:charges.erase(v)
  v.pounce=.0
  v.lock.visible=false
  v.wait=1.3
  return
 v.node.visible=true
 if !duel:
  # Both meshes share the wing shader so phase, charge and orientation
  # remain continuous when a dive carries a bird across the threshold.
  var range_end=[8.,14.,21.,32.][g.models.level]
  if length<range_end and v.node.mesh!=g.models.cache.raven:v.node.mesh=g.models.cache.raven
  elif length>range_end+6. and v.node.mesh!=g.models.cache.ravenfar:v.node.mesh=g.models.cache.ravenfar
 if duel:
  var angle=t*(.52+.173*(1.-v.hp/26.))
  var cycle=sin(t*1.71)
  var high=3.9+sin(t*1.24)*2.8+v.retreat*8.3
  desired=home+Vector3(17.*sin(angle),high+6.81,cos(angle)*16.34)
  if length>39.:desired.y+=3.28
 elif length<35. and live:
  var e=Vector3(d.x,0.,d.z).normalized()
  # Swoop and bank across the runner's view instead of matching its heading.
  desired-=e*maxf(.0,7.8-length)*.79
  desired.y=maxf(desired.y,player.y+2.07)
  var offset=Vector3(e.z,0.,-e.x)*sin(phase+t*1.7)
  desired+=offset*1.62
 var clear=false
 var eye=player+UP*.94
 if live and length<(69. if duel else 39.):
  clear=world.map.ray(place,eye)>=.996
 if live and v.pounce<=0.:
  v.wait=maxf(0.,v.wait-dt)
  if length<32. and !v.alert and clear:
   v.alert=true
   v.wait=minf(v.wait,.63+fposmod(phase,.34))
  if v.wait<=.0 and clear and g.safety<=.28 and charges.size()<(2 if world.stage>0 else 1):
   v.pounce=1.14 if duel else 1.16-world.stage*.099
   v.window=v.pounce
   v.lock.visible=true
   v.lock.position=player
   charges.append(v)
   g.sound.play("cry",.34 if !duel else .57,.79 if duel else 1.13)
 if v.pounce>.0 and live:
  v.pounce-=dt
  var frac=clampf(1.-v.pounce/v.window,.0,1.)
  if frac<.57:
   var feet=player
   var alt=world.map.surface(world.body.p,feet.y+.18)
   feet.y=maxf(alt,feet.y-1.62)
   v.lock.position=feet+UP*.06
  v.ring.set_instance_shader_parameter("amount",frac)
  if !duel:desired.y-=1.17*sin(frac*PI)
  if v.pounce<=0.:
   var landing=v.lock.position
   charges.erase(v)
   v.lock.visible=false
   v.wait=1.21+v.hp*.022 if duel else 2.84+fposmod(phase,.83)
   var aim=landing+UP*.28
   var stop=world.map.ray(place,aim)
   var hit=place.lerp(aim,minf(stop,1.))
   effects.ray(place,hit,"red",.32)
   effects.burst(hit,"rune",14)
   g.pack.mist_burst(hit,6,.92)
   flare_at(hit,false)
   if stop>.94 and deflect(v,landing):return
   if stop>.94 and (player-landing).length()<(3.09 if duel else 2.54) and player.y<landing.y+1.13:
    damage(place)
   elif player.distance_to(landing)<9.2:
    if !v.evaded:g.reward(128,6.)
    v.evaded=true
    if g.note_left<=.04:g.toast("EVADE",.63)
 v.retreat=move_toward(v.retreat,.0,dt*1.31)
 var y0=world.map.surface(Vector2(desired.x,desired.z))+.87
 desired.y=maxf(desired.y,y0)
 v.vel=v.vel.lerp((desired-place)*6.01,1.-exp(-dt*9.6))
 v.node.position+=v.vel.limit_length(26. if duel else 13.4)*dt
 var turn=atan2(d.x,d.z)
 v.rot=lerp_angle(v.rot,turn,1.-exp(-dt*6.71))
 v.node.rotation=Vector3(-.147+.05*sin(2.01*t),v.rot,.21*cos(t*1.82+phase)+v.retreat*.64)
 v.node.scale=Vector3.ONE*size*(1.-v.hot*.126)
 v.node.set_instance_shader_parameter("charge",minf(1.21,.28+float(v.pounce>.0)*.59+v.hot*.43))
 v.point=v.node.position
# The last instant of an incoming strike can be turned back. Its flight
# still has to be unobstructed from the runner's new position.
func deflect(v,landing):
 if world.stage!=2 or g.dash<=.0:return false
 var chest=world.body.position()+UP*.78
 if chest.distance_to(landing)>9.4 or world.map.ray(chest,v.point)<.98:return false
 counters+=1
 effects.ray(chest,v.point,"wind",.264)
 effects.burst(chest,"rune",13)
 g.safety=maxf(g.safety,.48)
 g.confirmed=.139
 g.sound.play("bronze",.264,1.78)
 g.reward(316,11.)
 strike(v,6 if v.king else 3,v.point)
 if !goal.visible:g.toast("DEFLECT",.93)
 return true

func damage(from):
 if g.safety>0. or g.howl>.0 or g.dash>.0:return
 hit_from=from
 arrow_left=.87
 g.safety=1.06 if !g.assist else 2.45
 g.hit=.96
 g.shake=.51
 g.flow*=.39
 g.chain=.0
 g.combo=0
 world.health-=1
 g.sound.play("hit",.66,.97)
 if world.health<=0:g.fail("The ravens overwhelmed you")
 else:g.toast("RAVEN STRIKE",.81)
func aim():
 var origin=g.camera.position
 var forward=-g.camera.basis.z
 var end=origin+forward*87.
 var obstruction=world.map.ray(origin,end)
 var best=1.
 g.target=null
 aim_point=origin.lerp(end,minf(1.,obstruction))
 if forward.y<-.001:
  var floor_dist=-origin.y/forward.y
  if floor_dist>0. and floor_dist<origin.distance_to(aim_point) and world.map.ground_at(Vector2(origin.x+forward.x*floor_dist,origin.z+forward.z*floor_dist))>=.0:
   aim_point=origin+forward*floor_dist
 if g.rear:return
 for it in targets:
  if !it.active:continue
  var focus=it.point
  var at=focus-origin
  var dist=at.length()
  if dist>80.:continue
  # From inside a seal a cast in any direction hits the crystal shell.
  if it.kind=="seal" and dist<1.53:
   g.target=it
   aim_point=origin+forward*.91
   snap=.0
   return
  if dist<.031:continue
  var front=forward.dot(at)
  if front<.001:continue
  var err=at.distance_to(forward*front)
  var tolerance=.043 if g.assist else .024
  var radius=it.size+minf(56.,dist)*tolerance
  if it.kind=="ice":
   var crossing=it.block.intersect(origin,end)
   if crossing<INF:
    focus=origin.lerp(end,crossing)
    err=.0
    dist=focus.distance_to(origin)
  var off=err/radius+dist*.00147
  if off>=best:continue
  if world.map.ray(origin,focus,it.block)<.985:continue
  best=off
  g.target=it
  aim_point=focus
  snap=err/radius
func cast():
 aim()
 if g.rear or (!g.firing and !g.to_shoot) or g.shot>.0:return
 g.to_shoot=false
 var origin=g.camera.position
 shots+=1
 var trick=world.body.sliding or world.body.wall!=null or world.body.vault_time>.0
 var loaded=g.howl>.0 or trick
 g.shot=.089 if loaded else .134
 world.eyes.cast()
 var src=origin+g.camera.basis*Vector3(world.eyes.hand*.389,-.324,-.712)
 effects.ray(src,aim_point,"wind",.047 if !loaded else .173)
 g.sound.play("shot",.34,1.04 if !loaded else .789)
 flare_at(src)
 if g.target!=null:
  hits+=1
  g.confirmed=.12
  effects.burst(aim_point,"gold",6)
  var amount=2 if loaded or (snap<.28 and g.target.kind=="raven") else 1
  if trick and g.note_left<.12:g.toast("WIND CUT",.61)
  strike(g.target,amount,aim_point)
 elif origin.distance_to(aim_point)<82.:
  g.pack.mist_burst(aim_point,3,.391)
  effects.burst(aim_point,"white",4)
func strike(v,amount,pos):
 if !v.active:return
 v.hot=1.
 v.hp=maxi(0,v.hp-amount)
 if v.skin:
  v.skin.set_instance_shader_parameter("heat",.78)
  v.skin.set_instance_shader_parameter("fracture",1.-float(v.hp)/v.max_hp)
  if v.hp<=0:
   v.skin.set_instance_shader_parameter("impulse",v.node.transform.affine_inverse()*pos)
   v.skin.set_instance_shader_parameter("breakup",.002)
 if v.kind=="king" and (v.max_hp-v.hp)%8<amount:
  v.retreat=1.
  g.sound.play("cry",.49,.74)
  effects.burst(pos,"red",14)
 if v.hp>0:return
 v.active=false
 v.node.visible=false
 g.target=null
 g.reward(216,13)
 g.pack.mist_burst(pos,12,1.17)
 effects.burst(pos,"frost" if v.kind in ["ice","seal"] else "red",17)
 g.sound.play("break",.62,.93 if v.kind=="raven" else 1.09)
 match v.kind:
  "seal":
   v.marker.set_instance_shader_parameter("style",1.)
   v.dial.set_instance_shader_parameter("saved",1.)
   g.toast("RUN TO YOUR PACKMATE",1.09)
   g.sound.play("light",.61,1.17)
  "raven","king":
   g.kills+=1
   if g.kills%3==0:world.health=mini(4,world.health+1)
   if v.pounce>.0:
    charges.erase(v)
    stopped+=1
    g.reward(170,8.)
    g.toast("INTERRUPT",.74)
   v.lock.visible=false
   if v==king:
    g.reward(1860,28)
    effects.burst(pos,"gold",72)
    open_gate()
  "ice":
   v.block.enabled=false
   for i in 6:
    var p=v.node.position+v.node.basis.x*((i/5.-.5)*v.length)+UP*.69
    effects.burst(p,"frost",4)
    g.pack.mist_burst(p,5,1.194)
