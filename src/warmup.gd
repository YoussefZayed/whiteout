extends Node3D
## Godot uploads the meshes at construction, but GL drivers can defer program
## linking and vertex layout setup until the first draw. Exercise the real
## variants here, behind the loading screen, including initially hidden effects.
## No player movement, hits, audio cues or timers are simulated in this pass.
var seen={}
var remaining=3
var draws=0
var alternate=false

func prepare(game):
 game.camera.add_child(self)
 for obj in game.course.find_children("*","GeometryInstance3D",true,false):
  if !(obj is MeshInstance3D or obj is MultiMeshInstance3D):continue
  var multi=obj is MultiMeshInstance3D
  var mesh=obj.multimesh.mesh if multi else obj.mesh
  if !mesh:continue
  var mat=obj.material_override
  if mat==null and mesh.get_surface_count()>0:mat=mesh.surface_get_material(0)
  if !mat:continue
  var signature=mat.shader if mat is ShaderMaterial else mat
  var variant=int(multi)+int(obj.cast_shadow!=0)*2
  if mesh is ArrayMesh:variant+=4
  var flags=seen.get(signature,0)
  if flags&(1<<variant):continue
  seen[signature]=flags|(1<<variant)
  var clone
  if multi:
   var mm=MultiMesh.new()
   mm.transform_format=MultiMesh.TRANSFORM_3D
   mm.use_custom_data=obj.multimesh.use_custom_data
   mm.use_colors=obj.multimesh.use_colors
   mm.mesh=mesh
   mm.instance_count=1
   mm.set_instance_transform(0,Transform3D.IDENTITY)
   if mm.use_custom_data:mm.set_instance_custom_data(0,Color(.54,.37,.83,.86))
   clone=MultiMeshInstance3D.new()
   clone.multimesh=mm
  else:
   clone=MeshInstance3D.new()
   clone.mesh=mesh
  clone.cast_shadow=obj.cast_shadow
  clone.material_override=obj.material_override
  clone.custom_aabb=AABB(-Vector3.ONE,Vector3.ONE*2.)
  clone.position=Vector3(0.,.0,-3.)
  clone.scale=Vector3.ONE*.035
  add_child(clone)
  draws+=1
 # A nearby raven in the starting view usually uses the distant mesh.
 # Include both vertex buffers even when a level opens on a quiet hill.
 for key in ["raven","wolfrun","wolfmid","wolffar","stagrun","paw"]:
  var copy=game.models.put(self,key,Vector3(.0,.0,-2.))
  copy.scale=Vector3.ONE*.032
  draws+=1
 # WebGL links different programs for shadowed and unshadowed daylight.
 # Exercise the cheaper path once first so an Auto downgrade or P never
 # has to link the whole village during play. Leave the Auto history,
 # chosen mode and saved preferences alone.
 if !game.native_renderer and game.sun.shadow_enabled:
  alternate=true
  remaining+=2
  game.sun.shadow_enabled=false
  game.env.glow_enabled=false
  game.post.set_shader_parameter("ultra",false)
  game.post.set_shader_parameter("grade",1)
  game.get_viewport().scaling_3d_scale=minf(.58,game.frames.scale)
 if game.test.has("preflight"):print("PREPARED ",draws," draws for ",seen.size()," materials, alternate=",alternate)

func advance(game):
 remaining-=1
 if alternate and remaining==3:
  game.apply_graphics()
  alternate=false
 if remaining==1:visible=false
 if remaining>0:return false
 queue_free()
 return true
