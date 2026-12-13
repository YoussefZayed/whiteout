extends RefCounted
## Aim at a visible bronze bell and choose a short, planted shortcut.
const Layout=preload("res://src/hunt/layouts.gd")
const Tether=preload("res://src/hunt/tether.gd")
const PIVOT=Vector3.UP*4.997
const DOWN=Vector3.DOWN
var world
var g
var sites=[]
var selected=null
var active=null
var request=.0
var tether
var visual
var mesh
var used=0

func _init(h):
 world=h
 g=h.g
 visual=DisplayServer.get_name()!="headless"
 if Layout.CHIMES[h.stage].is_empty():return
 if visual:
  mesh=brass()
  tether=g.models.put(h,g.relics.winds[0].mesh)
  tether.cast_shadow=0
  tether.extra_cull_margin=3.8
  tether.set_instance_shader_parameter("silk",1.)
  tether.set_instance_shader_parameter("breadth",.133)
  tether.visible=false
 for at in Layout.CHIMES[h.stage]:
  var p=Vector3(at[0],at[1],at[2])
  var item={"landing":p,"point":p+PIVOT+DOWN*1.19,"node":null,"age":4.,"id":sites.size(),"lit":false,"counted":false}
  sites.append(item)
  if visual:
   item.node=g.models.put(h,mesh,p+PIVOT)
   item.node.visibility_range_end=146.

func brass():
 var vs=PackedVector3Array()
 var normals=PackedVector3Array()
 var uvs=PackedVector2Array()
 var indices=PackedInt32Array()
 # Turn a heavy flared lip, inner wall, clapper, crown and suspension loop.
 var profile=[[.082,-.26],[.083,.26],[.173,.28],[.23,.39],[.457,.48],
  [.533,.62],[.577,.7],[.579,.76],[.552,.77],[.596,1.41],[.647,1.45],
  [.646,1.51],[.716,1.685],[.771,1.739],[.757,1.81],[.677,1.81],
  [.586,1.59],[.506,1.46],[.447,.81],[.292,.69],[.063,.64],
  [.051,1.78],[.139,1.86],[.156,1.97],[.088,2.031],[.0,2.071]]
 const EDGES=28
 for j in range(1,profile.size()):
  var f0=Vector2(profile[j-1][0],profile[j-1][1])
  var f1=Vector2(profile[j][0],profile[j][1])
  var n=(f1-f0).normalized()
  var id=vs.size()
  for i in EDGES+1:
   var u=float(i)/EDGES
   var radial=Vector3(cos(TAU*u),.0,sin(TAU*u))
   for pt in [f0,f1]:
    vs.append(radial*pt.x+DOWN*pt.y)
    normals.append(radial*n.y+Vector3.UP*n.x)
    uvs.append(Vector2(u,pt.y))
   if i==0:continue
   var k=id+2*i
   indices.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
 return g.models.mesh(vs,normals,uvs,indices,g.models.shader("chime",{"hammer":g.models.grain}))

func reset(fresh):
 request=.0
 active=null
 selected=null
 if tether:tether.visible=false
 if fresh:used=0
 for item in sites:
  if fresh:item.counted=false
  item.age=4.
  item.lit=false
  if visual:
   item.node.rotation=Vector3.ZERO
   item.node.set_instance_shader_parameter("selected",.0)
   item.node.set_instance_shader_parameter("ringing",.0)

func pick():
 var body=world.body
 if g.rear or body.rope or body.pull_rest>.0:return null
 var player=body.position()
 var yaw=g.aim.x
 var up=cos(g.aim.y)
 var forward=Vector3(sin(yaw)*up,-sin(g.aim.y),-cos(yaw)*up)
 var eye=g.camera.position
 var best=null
 var score=.949 if !g.assist else .91
 for item in sites:
  var d=player.distance_to(item.landing)
  if d>29. or d<5.4:continue
  var diff=item.point-eye
  var alignment=forward.dot(diff.normalized())+(.008 if item==selected else .0)
  if alignment<score or world.map.ray(eye,item.point)<.996:continue
  var path=Tether.new(player,item.landing)
  if !path.clear(world.map):continue
  best=item
  score=alignment
 return best

func before(dt):
 if request<=.0:return
 request=maxf(.0,request-dt)
 var next=pick()
 if !next:return
 request=.0
 active=next
 active.age=.0
 world.body.tow(Tether.new(world.body.position(),next.landing))
 g.sound.play("bronze",.429,[1.,1.122,1.335,1.498][next.id%4])
 g.sound.play("rush",.51,1.07)

func arrive():
 if !active:return
 g.relics.burst(active.point,"rune",19)
 g.sound.play("light",.359,1.32)
 if !active.counted:
  used+=1
  active.counted=true
  g.reward(267,13.)
 g.toast("BELL PULL",.77)
 active=null

func update(dt):
 if sites.is_empty():return
 selected=pick()
 if !visual:return
 for item in sites:
  if item.lit!=(item==selected):
   item.lit=item==selected
   item.node.set_instance_shader_parameter("selected",float(item.lit))
  if item.age>=3.:continue
  item.age+=dt
  var k=maxf(.0,1.-item.age/3.)*exp(-item.age*1.1)
  item.node.set_instance_shader_parameter("ringing",k)
  item.node.rotation.z=.572*k*sin(item.age*6.2)
 var body=world.body
 tether.visible=body.rope!=null and active!=null
 if !tether.visible:return
 var from=g.camera.position+g.camera.basis*Vector3(.28,-.318,-.71)
 var tip=active.node.position-active.node.basis.y*1.69
 var axis=tip-from
 var cross=axis.normalized().cross(Vector3.UP)
 if cross.length_squared()<.001:cross=Vector3.RIGHT
 cross=cross.normalized()
 tether.transform=Transform3D(Basis(cross,axis.normalized().cross(cross),axis),from)
 tether.set_instance_shader_parameter("age",body.rope.elapsed/body.rope.span)
 tether.set_instance_shader_parameter("seed",g.current_t*13.6)
