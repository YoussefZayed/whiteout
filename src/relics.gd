extends RefCounted
var m
var level
var mats={}
var forms={}
var boss
const SWATCH={"gold":0,"red":1,"white":3,"rune":4,"frost":5}
const CAPACITY=288
var debris
var writing=0
var tail_time=.0
var winds=[]
var age=[]
var next_wind=0
var active=[]
var cursor=0
var rng=RandomNumberGenerator.new()
var wisps=[]
var boss_fall=0.
var boss_stage=0
var attack=0.
var point_light
var time=0.
func _init(bank,course):
 m=bank
 level=course
 rng.seed=92937+course.stage
 for k in ["gold","red","white","rune","frost","black","feather"]:
  var mat=StandardMaterial3D.new()
  var color={"gold":"ffe1a3","red":"ff5b2d","white":"fff9d9","rune":"d1e9ff","frost":"90caec","black":"122634","feather":"20212b"}[k]
  mat.albedo_color=Color(color)
  mat.roughness=.84 if k=="feather" else .31
  if k not in ["black","feather"]:
   mat.emission_enabled=true
   mat.emission=Color(color)
   mat.emission_energy_multiplier=1.48 if k in ["red","gold"] else .52
  mats[k]=mat
 mats.snow=m.shader("stone",{"grain":m.grain,"snowcap":true})
 mats.veil=m.shader("veil",{"frost":m.grain})
 mats.ice=m.shader("ice",{"flecks":m.grain})
 mats.cursed=m.shader("ice",{"flecks":m.grain,"fracture":1.})
 mats.trace=m.shader("trace")
 mats.print=m.shader("sign")
 mats.glow=m.shader("sign",{"mode":1.})
 mats.ember=m.shader("sign",{"mode":2.})
 for i in 5:wisps.append(m.shader("scent",{"kind":i}))
 var prism=CylinderMesh.new()
 prism.top_radius=.0
 prism.bottom_radius=.63
 prism.height=1.
 prism.radial_segments=5
 forms.spike=prism
 var trunk=CylinderMesh.new()
 trunk.top_radius=.38
 trunk.bottom_radius=.595
 trunk.height=2.
 trunk.radial_segments=16
 trunk.material=m.bark
 forms.trunk=trunk
 forms.plane=PlaneMesh.new()
 forms.sheet=QuadMesh.new()
 var ball=SphereMesh.new()
 ball.radial_segments=12
 ball.rings=6
 forms.ball=ball
 forms.box=BoxMesh.new()
 point_light=OmniLight3D.new()
 point_light.light_color=Color("fc721e")
 point_light.omni_range=5.5
 point_light.light_energy=2.4
 point_light.visible=false
 level.add_child(point_light)
 make_wind()
 for item in course.items:
  build(item)
  if course.endless and item.type in ["log","arch"] and item.s>152. and item.s<course.distance-152.:
   var other=item.duplicate()
   other.type="arch" if item.type=="log" else "log"
   build(other)
   item.options=[[item.type,item.node],[other.type,other.node]]
 if course.stage==4:
  boss=raven(true)
  boss.visible=false
func root():
 var node=Node3D.new()
 level.add_child(node)
 return node
func prop(parent,geo,p,size,mat=null,angle=Vector3.ZERO):
 var obj=m.put(parent,forms[geo] if geo in forms else geo,p)
 obj.rotation=angle
 obj.scale=size
 if mat!=null:
  obj.material_override=mats[mat]
  if mat not in ["black","ice","snow","cursed","feather"]:obj.cast_shadow=0
 return obj
func motes(parent,n,kind):
 var v=[]
 var c=[]
 for j in n:
  v.append(Transform3D.IDENTITY)
  c.append(Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
 var node=m.batch(parent,forms.sheet,v,false,c)
 node.material_override=wisps[kind]
 node.custom_aabb=AABB(Vector3(-9,-3,-7),Vector3(18,14,15))
 return node
func raven(king=false):
 var node=m.put(level,"raven")
 node.extra_cull_margin=3.5
 node.set_instance_shader_parameter("offset",rng.randf_range(0.,TAU))
 node.set_instance_shader_parameter("king",1. if king else 0.)
 motes(node,132 if king else 58,4)
 if king:
  node.scale=Vector3.ONE*3.05
  for k in range(-3,4):
   var a=k/3.
   var n=prop(node,"rock2",Vector3(a*.24,.401+.064*(1.-a*a),.084),Vector3(.036,.198+.088*abs(a),.061),"cursed",Vector3(-.38,0.,-.59*a))
   n.cast_shadow=0
 return node
func fallen(node,arch):
 var hand=-1 if rng.randf()<.5 else 1
 var base_height=1.901 if arch else .343
 var tilt=.012*hand if arch else -.017*hand
 var tex=Vector3(0.,.085,PI*.5*hand+tilt)
 var size=1.64 if arch else .99
 prop(node,"trunk",Vector3(0.,base_height,0.),Vector3(size,10.3,size),null,tex)
 # A long snow lip and broken branch stubs read differently from either side.
 for j in range(-8,9):
  var ratio=j*hand*.009
  var r=size*rng.randf_range(.252,.429)
  var mid=base_height+size*(.381+ratio)+j*tilt
  prop(node,"rock"+str(abs(j)%4),Vector3(j,mid,.01-j*.085),Vector3(rng.randf_range(.542,.82),r*.61,r),"snow")
  if j%3==0:
   var signum=-1 if j%2 else 1
   var bp=Vector3(j*.98,mid+.146,.01-j*.085)
   prop(node,"trunk",bp,Vector3(.242,rng.randf_range(.44,1.03),.184),null,Vector3(rng.randf_range(-.61,.61),.13,-.77*signum))
 for side in [-1,1]:
  var at=Vector3(side*8.23,.3,0)
  prop(node,"rock"+str(1+side),at,Vector3(1.0,2.87 if arch else 1.25,2.59))
  prop(node,"pine1",at,Vector3.ONE*rng.randf_range(.64,1.19))
  if arch:
   for k in 5:
    var h=rng.randf_range(.23,.84)
    prop(node,"spike",Vector3(side*(5.98+.43*k),1.57-h*.37,.21),Vector3(.095,h,.125),"ice",Vector3(.03,0.,PI))
func boundary(node,rock,a):
 for side in [-1,1]:
  var lo=-10.5 if side==-1 else a+2.57
  var hi=a-2.57 if side==-1 else 10.5
  if rock:
   if side==1:break
   lo=a-2.31
   hi=a+2.31
  var w=hi-lo
  var scale=Vector3(w*.493,2.62,2.16)
  var center=Vector3((lo+hi)*.5,.024,0.)
  prop(node,"crag"+str(rng.randi_range(0,1)),center,scale,null,Vector3(.09,0.,side*.078))
  for j in 10:
   var x=lerpf(lo,hi,rng.randf_range(.1,.9))
   var radius=rng.randf_range(.17,.74)
   var y=sin(PI*(x-lo)/w)*.16
   prop(node,"rock"+str(j%4),Vector3(x,y,rng.randf_range(.68,2.25)),Vector3(radius,radius*rng.randf_range(.66,1.93),radius*1.23))
  if level.sample(level.cover,maxf(0.,-node.position.z))>.32 and !rock:
   var scale2=rng.randf_range(.43,.834)
   prop(node,"pine3",center+Vector3(0,1.36,.0),Vector3.ONE*scale2)
func footlights(node,s,lane,n,start,sep,mode="print"):
 for j in n:
  var d=s-start-j*sep
  var l=lane+(.145 if j%2 else -.145)
  var p=level.at(d,l,.046)
  var slope=atan((level.floor_at(l,d+.2)-level.floor_at(l,d-.2))*2.5)
  var item=prop(node,"plane",node.to_local(p),Vector3(.26,1.,.33) if mode=="print" else Vector3(.91,1.,1.84),mode)
  item.global_basis=level.frame(d)*Basis(Vector3.FORWARD,level.bank_angle(d))*Basis(Vector3.RIGHT,slope)*Basis.from_scale(item.scale)
func build(it):
 var kind=it.type
 var node=raven() if kind=="eye" else root()
 it.node=node
 var a=it.arg
 var s=it.s
 var ground=level.at(s,0.)
 node.position=ground
 node.basis=level.frame(s)*Basis(Vector3.FORWARD,level.bank_angle(s))
 match kind:
  "tree":
   node.position=level.at(s,a,-.17)
   var tall=rng.randf_range(.82,1.23)
   var rot=Vector3(.063,rng.randf_range(.0,TAU),rng.randf_range(-.084,.074))
   prop(node,"cedar"+str(int(s)%3),Vector3.ZERO,Vector3.ONE*tall,null,rot)
   prop(node,"pine"+str(int(s)%4),Vector3.UP*1.81,Vector3(1.85,1.17,1.87)*tall,null,rot)
   prop(node,"brush1",Vector3(.28,.52,.16),Vector3.ONE*.75)
   prop(node,"rock2",Vector3(.0,.02,.07),Vector3(.85,.43,.87),"snow")
  "split":
   for side in [1,-1]:
    var limb=Node3D.new()
    node.add_child(limb)
    limb.global_position=level.at(s,side*9.62)
    limb.global_basis=level.frame(s)*Basis(Vector3.FORWARD,level.bank_angle(s))*Basis.from_scale(Vector3(.646,1.,1.))
    fallen(limb,side!=int(a))
   for j in 3:
    var d=s-43.+j*9.
    var edge=(4.16+level.fork_amount(d)*5.19)*a
    var w=motes(node,28,0)
    w.position=node.to_local(level.at(d,edge,.12))
    footlights(node,d,edge,3,.0,1.11)
  "rock","gate":boundary(node,kind=="rock",a)
  "log","arch":fallen(node,kind=="arch")
  "wall":
   for j in range(-9,10):
    var h=rng.randf_range(2.88,4.71)+.4*sin(j*3.4)
    var q=Vector3(rng.randf_range(-.18,.1),rng.randf_range(-.41,.41),rng.randf_range(-.134,.134))
    prop(node,"rock"+str(abs(j)%4),Vector3(j,h*.33,-1.08),Vector3(.86,h*.62,1.42),"cursed",q)
    for k in 2:
     prop(node,"rock"+str((abs(j)+k)%4),Vector3(j+rng.randf_range(-.35,.35),.04,.06),Vector3(.56,.767,.78),"cursed",q)
   var bird=m.put(node,"raven",Vector3(0.,1.79,1.16))
   bird.scale=Vector3.ONE*1.23
   bird.set_instance_shader_parameter("charge",.84)
   motes(bird,75,4)
  "rift":
   var film=prop(node,"sheet",Vector3(0.,3.4,0.),Vector3(16.8,7.,1.),"veil")
   motes(node,235,3)
   for side in [-1.,1.]:
    for j in 5:
     var h=rng.randf_range(4.21,9.5)
     prop(node,"rock"+str(j%4),Vector3(side*(8.2+j*.71),h*.25,-.55*j),Vector3(.93,h*.76,1.62),"ice",Vector3(-.22,.2,.16*side))
  "gap","drop":
   # Sky Steps has full-height outcrops modelled into both cliff edges.
   for side in ([] if level.endless and s>3800. else [-1,1]):
    for j in 5:
     var w=rng.randf_range(.47,1.931)
     prop(node,"rock"+str(j%4),Vector3(side*(8.37+.885*j),-.1,-.72*j),Vector3(w,w*rng.randf_range(.73,2.45),1.52),"ice" if kind=="gap" else "snow")
   if kind=="gap":
    var reach=8 if level.endless and s>3800. else 10
    for j in range(-reach,reach+1):
     var t=s+a+.63+rng.randf_range(-.45,.4)
     var base=node.to_local(level.at(t,j,-1.67))
     var r=Vector3(.79+rng.randf_range(-.18,.29),1.69+rng.randf_range(-.24,.15),rng.randf_range(.5,1.23))
     prop(node,"rock"+str(abs(j)%4),base,r,"ice",Vector3(.12,.0,.09*sin(j)))
     var p=node.to_local(level.at(s-1.28,j,-1.73))
     prop(node,"rock"+str(abs(j+1)%4),p,Vector3(.71,1.75,1.08),"ice")
    for j in [-1,1]:
     for k in 4:
      var x=j*(3.63+.24*k)
      var d=s-9.8+k*1.53
      footlights(node,d,x,1,.0,1.24)
    for ledge in level.shelves:
     if ledge[4]!=s:continue
     var vapour=motes(node,69,1)
     vapour.global_position=level.at(ledge[0],ledge[1],-.1)
     for i in 8:
      var d=ledge[0]-5.9+i*1.48
      var lane=ledge[1]+(.15 if i%2==0 else -.15)
      var foot=level.base_at(d,lane)
      foot.y=level.shelf_height(ledge,d,lane)+.077
      var limb=prop(node,"plane",node.to_local(foot),Vector3(.51,1.,.57),"print")
      limb.global_basis=level.frame(d)*Basis(Vector3.FORWARD,level.bank_angle(d))*Basis.from_scale(limb.scale)
    motes(node,87,3)
  "lift":
   node.position=level.at(s,a)
   motes(node,140,1)
   footlights(node,s,a,6,1.,1.04)
   footlights(node,s,a,2,1.05,2.89,"glow")
  "sunstone":
   node.position=level.at(s,a,6.48)
   motes(node,211,2)
  "light":
   node.position=level.at(s,a,.061)
   footlights(node,s,a,4,.0,1.37)
   motes(node,28,0)
  "eye":node.position=level.at(s,a,2.47)
  "check","finish":
   var fin=kind=="finish"
   for side in [-1,1]:
    for k in (7 if fin else 2):
     var p=Vector3(side*(8.55+rng.randf()),0.,-4.23*k)
     var ht=rng.randf_range(1.26,1.95)
     prop(node,"pine"+str(k%4),p,Vector3.ONE*ht)
     prop(node,"log",p+Vector3.UP*ht*4.29,Vector3.ONE*ht)
     if k==0:
      var pool=motes(node,124 if fin else 58,2)
      pool.position=Vector3(side*6.91,2.36,.0)
 node.visible=false
func weave(lap):
 # The same valley remains learnable. Fallen trees change the line each lap.
 for item in level.items:
  if !item.has("options"):continue
  item.node.visible=false
  var choice=0 if lap==0 else int(fposmod(sin(item.s*19.8231+lap*2.71)*886.34,1.)<.55)
  item.type=item.options[choice][0]
  item.node=item.options[choice][1]
func reset(s):
 for obj in active:obj.node.visible=false
 active.clear()
 boss_fall=0.
 attack=0.
 for it in level.items:
  it.gone=it.s<=s and it.type!="light"
  it.fired=false
  it.hp=3 if it.type=="wall" else (2 if it.type=="eye" and level.stage>1 else 1)
 cursor=0
 clear_effects()
func display(s,t):
 time=t
 if debris:mats.scatter.set_shader_parameter("clock",t)
 m.cache.raven.surface_get_material(0).set_shader_parameter("clock",t)
 for mat in wisps:mat.set_shader_parameter("clock",t)
 for k in ["print","glow","ember","veil"]:mats[k].set_shader_parameter("clock",t)
 while cursor<level.items.size() and level.items[cursor].s<s+196.:
  var it=level.items[cursor]
  cursor+=1
  if it.s<s-18.:continue
  it.node.visible=!it.gone
  active.append(it)
 while !active.is_empty():
  var front=active[0]
  var end=front.s+front.arg if front.type=="gap" else front.s
  if end>=s-23.:break
  active.pop_front().node.visible=false
 point_light.visible=false
 for it in active:
  if it.gone:continue
  var d=it.s-s
  if it.type=="eye":
   var lane=it.arg+sin(t*1.93+it.s)*1.68
   it.node.position=level.at(it.s,lane,2.71+.41*sin(t*2.128+it.s)+.121*cos(t*10.56)+smoothstep(31.,74.,d)*3.19)
   it.node.rotation=Vector3(-.143+.12*sin(t*2.4),-level.angle_at(it.s)-lane*.077,.182*sin(t*3.12+it.s))
   it.node.scale=Vector3.ONE*(1.491 if it.hp>1 else 1.323)
   var glow=1.-smoothstep(13.,48.,d)
   it.node.set_instance_shader_parameter("charge",glow)
   if !m.compatibility and d<43. and d>1.:
    point_light.visible=true
    point_light.position=it.node.position-Vector3.UP*1.32
    point_light.light_energy=1.38+2.11*glow
  elif !m.compatibility and it.type=="wall" and d<52.:
   point_light.visible=true
   point_light.position=it.node.position+it.node.basis*Vector3(.0,1.85,2.21)
   point_light.light_energy=4.67
 if boss:
  boss.visible=s>=2255. and s<=3100. and boss_stage<3
  var a=t*(1.32+.153*boss_stage)
  var retreat=smoothstep(.0,.61,boss_fall)
  var strike=sin(PI*clampf(attack,0.,1.))
  var z=s+29.4+4.75*sin(a*.62)+15.*retreat-6.8*strike
  var flank=(3.8+.77*boss_stage)*sin(a)+2.53*retreat
  var height=5.16+1.32*cos(2.04*a)+4.1*retreat-1.58*strike
  boss.position=level.at(z,flank,height)
  boss.rotation=Vector3(-.11-.142*strike,-level.angle_at(z)-flank*.053,.31*cos(1.23*a)+1.07*retreat)
  boss.set_instance_shader_parameter("charge",.33+.794*strike+.17*boss_stage)
# A reusable mesh for each live gust. Curve and width depend on its
# transform and uniforms, so casting while running has no mesh uploads.
func make_wind():
 if DisplayServer.get_name()=="headless":return
 var pts=PackedVector3Array()
 var n=PackedVector3Array()
 var uvs=PackedVector2Array()
 var colors=PackedColorArray()
 var indices=PackedInt32Array()
 for strand in 3:
  var start=pts.size()
  for i in 37:
   var f=i/36.
   for side in 2:
    pts.append(Vector3(.0,.0,f))
    n.append(Vector3.UP)
    uvs.append(Vector2(f,float(side)))
    colors.append(Color(.5*strand,.0,.0))
   if i>0:
    var at=start+i*2
    indices.append_array(PackedInt32Array([at-2,at-1,at,at,at-1,at+1]))
 var trace=m.mesh(pts,n,uvs,indices,mats.trace,colors)
 for i in 6:
  var node=m.put(level,trace)
  node.cast_shadow=0
  node.visible=false
  node.extra_cull_margin=6.
  winds.append(node)
  age.append(1.)
 mats.scatter=m.shader("scatter")
 var chip=forms.spike.duplicate()
 chip.material=mats.scatter
 debris=MultiMesh.new()
 debris.transform_format=MultiMesh.TRANSFORM_3D
 debris.use_custom_data=true
 debris.mesh=chip
 debris.instance_count=CAPACITY
 var bank=MultiMeshInstance3D.new()
 bank.multimesh=debris
 bank.cast_shadow=0
 bank.custom_aabb=AABB(Vector3(-8192,-4096,-8192),Vector3(16384,8192,16384))
 level.add_child(bank)

func clear_effects():
 if !debris:return
 writing=0
 tail_time=.0
 for i in winds.size():
  winds[i].visible=false
  age[i]=1.
 for i in CAPACITY:
  debris.set_instance_transform(i,Transform3D.IDENTITY)
  debris.set_instance_custom_data(i,Color(-8.,.0,.0,.0))
 # Let the first ready frame compile both transparent and opaque variants.
 # These have expired, so the pass cannot leave any pixels on the image.
 winds[0].custom_aabb=AABB(Vector3(-4096,-4096,-4096),Vector3(8192,8192,8192))
 winds[0].set_instance_shader_parameter("age",1.)
 winds[0].visible=true
 debris.visible_instance_count=1

func flake(p:Vector3,v:Vector3,style:int):
 var side=v.cross(Vector3.FORWARD)
 if side.length_squared()<.0001:side=Vector3.RIGHT
 else:side=side.normalized()
 var axes=Basis(side,v,side.cross(v).normalized())
 debris.set_instance_transform(writing,Transform3D(axes,p))
 debris.set_instance_custom_data(writing,Color(fposmod(time,4.),floorf(time*.25),style,rng.randf()))
 writing=(writing+1)%CAPACITY
 tail_time=time+.89
 debris.visible_instance_count=CAPACITY

func burst(p,col,count=20):
 if !debris:return
 var style=SWATCH.get(col,0)
 for j in count:
  var dir=Vector3(rng.randf_range(-1,1),rng.randf_range(-.38,1),rng.randf_range(-1,1)).normalized()
  flake(p,dir*rng.randf_range(2.,16.),2 if style==1 and j%3!=0 else style)

func shatter(it):
 if !debris:return
 var base=it.node
 for j in 72:
  var lane=rng.randf_range(-7.5,7.5)
  var p=base.position+base.basis*Vector3(lane,rng.randf_range(.3,4.42),rng.randf_range(-.55,.5))
  var v=base.basis*Vector3(lane*.97+rng.randf_range(-6.,6.),rng.randf_range(-4.,11.),rng.randf_range(-23.,4.))
  flake(p,v,6 if it.type=="rift" else 7)

func ray(a:Vector3,b:Vector3,col,r=.042):
 if winds.is_empty() or a.distance_squared_to(b)<.00001:return
 var dir=(b-a).normalized()
 var h=dir.cross(Vector3.UP)
 if h.length_squared()<.0001:h=dir.cross(Vector3.RIGHT)
 h=h.normalized()
 var obj=winds[next_wind]
 obj.custom_aabb=AABB()
 obj.transform=Transform3D(Basis(h,dir.cross(h),b-a),a)
 obj.set_instance_shader_parameter("hot",1. if col=="red" else .0)
 obj.set_instance_shader_parameter("seed",rng.randf_range(.0,TAU))
 obj.set_instance_shader_parameter("breadth",r)
 obj.set_instance_shader_parameter("age",.0)
 obj.visible=true
 age[next_wind]=.0
 next_wind=(next_wind+1)%winds.size()
func tick(dt):
 boss_fall=maxf(0.,boss_fall-dt)
 if !debris:return
 if debris.visible_instance_count and time>=tail_time:debris.visible_instance_count=0
 for j in winds.size():
  if !winds[j].visible:continue
  age[j]+=dt/.184
  if age[j]>=1.:winds[j].visible=false
  else:winds[j].set_instance_shader_parameter("age",age[j])
