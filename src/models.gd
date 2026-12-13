extends RefCounted
var cache={}
var level=3
var compatibility=false
var grain=preload("res://art/surface.png")
var stone
var bark
var leaf
var far_leaf

func shader(name,params={}):
 var m=ShaderMaterial.new()
 m.shader=load("res://shaders/"+name+".gdshader")
 for k in params:m.set_shader_parameter(k,params[k])
 return m
func _init():
 stone=shader("stone",{"grain":grain})
 bark=shader("stone",{"grain":grain,"bark":true})
 leaf=shader("fir",{"image":preload("res://art/fir0.png")})
 far_leaf=shader("fir",{"image":preload("res://art/spruce.png"),"far_tree":true})
 var frozen=shader("ice",{"flecks":grain})
 for base in ["crag","serac","cedar","brush","thicket"]:
  var plant=base in ["cedar","brush","thicket"]
  for j in (3 if plant else 4):
   var key=base+str(j)
   var file=FileAccess.open("res://art/"+key+".bin",FileAccess.READ)
   var count=file.get_32()
   var idx=file.get_32()
   var v=file.get_buffer(count*12).to_vector3_array()
   var norm=file.get_buffer(count*12).to_vector3_array()
   var tris=file.get_buffer(idx*4).to_int32_array()
   cache[key]=mesh(v,norm,null,tris,bark if plant else frozen if base=="serac" else stone)
 var palettes={}
 for kind in ["wolf","stag"]:
  var img=Image.create_from_data(48,107,false,Image.FORMAT_RGBAF,FileAccess.get_file_as_bytes("res://art/"+kind+"_bones.bin"))
  palettes[kind]=ImageTexture.create_from_image(img)
 var wing=shader("raven")
 for key in ["raven","ravenfar","muzzle","paw","wolfhero","wolfrun","stagrun","stagfar","wolfmid","wolffar"]:
  var f=FileAccess.open("res://art/"+key+".bin",FileAccess.READ)
  var n=f.get_32()
  var count=f.get_32()
  var verts=f.get_buffer(n*12).to_vector3_array()
  var norms=f.get_buffer(n*12).to_vector3_array()
  var uv=f.get_buffer(n*8).to_vector2_array()
  var skin=null
  var colors=null
  var bird=key.begins_with("raven")
  if !bird and key!="paw":
   skin=f.get_buffer(n*8).to_vector2_array()
   colors=f.get_buffer(n*16).to_color_array()
  var ids=f.get_buffer(count*4).to_int32_array()
  var mat=wing if bird else shader("beast",{"muzzle":key=="muzzle","foreleg":key=="paw","deer":key.begins_with("stag"),"bones":palettes["stag" if key.begins_with("stag") else "wolf"],"herd":key=="stagfar"})
  cache[key]=mesh(verts,norms,uv,ids,mat,colors,skin)
 for j in 4:
  cache["pine"+str(j)]=pine(j)
  cache["rock"+str(j)]=rock(j)
 cache["far"]=pine(4)
 cache["pebble"]=rock(2,9,6)
 var log_mesh=CylinderMesh.new()
 log_mesh.top_radius=.028
 log_mesh.bottom_radius=.29
 log_mesh.height=14.
 log_mesh.radial_segments=12
 log_mesh.material=bark
 cache.log=log_mesh

func mesh(v,n,uv,idx,mat,c=null,skin=null,lods={}):
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=v
 arrays[Mesh.ARRAY_NORMAL]=n
 if uv!=null:arrays[Mesh.ARRAY_TEX_UV]=uv
 if skin!=null:arrays[Mesh.ARRAY_TEX_UV2]=skin
 if c!=null:arrays[Mesh.ARRAY_COLOR]=c
 arrays[Mesh.ARRAY_INDEX]=idx
 var m=ArrayMesh.new()
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
 m.surface_set_material(0,mat)
 return m

func put(parent,m,p=Vector3.ZERO):
 var obj=MeshInstance3D.new()
 obj.mesh=cache[m] if m is String else m
 obj.position=p
 parent.add_child(obj)
 return obj

func batch(parent,m,transforms,shadow=true,data=null):
 if transforms.size()==0:return
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=data!=null
 mm.mesh=cache[m] if m is String else m
 mm.instance_count=transforms.size()
 for i in transforms.size():
  mm.set_instance_transform(i,transforms[i])
  if data!=null:mm.set_instance_custom_data(i,data[i])
 var obj=MultiMeshInstance3D.new()
 obj.multimesh=mm
 if !shadow:obj.cast_shadow=0
 parent.add_child(obj)
 return obj

func pine(index):
 var rng=RandomNumberGenerator.new()
 rng.seed=870+index
 var v=PackedVector3Array()
 var n=PackedVector3Array()
 var uv=PackedVector2Array()
 var ids=PackedInt32Array()
 var colors=PackedColorArray()
 for j in (2 if index==4 else 104):
  var t=j/104.
  var a=j*2.4+rng.randf_range(-.17,.17)
  var along=Vector3(sin(a),0,cos(a))
  var across=Vector3(along.z,0,-along.x)
  var l=(1.-.9*t)*rng.randf_range(1.75,2.58)
  var h=1.21+t*10.85+rng.randf_range(-.24,.24)
  var start=v.size()
  for k in 3:
   var q=k*.5
   for side in [-1.,1.]:
    var p=Vector3.UP*(h+l*(q*q*.68-q*(1.12-.23*t)+.171*t))+along*l*q+across*side*l*.462-Vector3.UP*absf(side)*l*(.091+.099*sin(a*4.+index))
    var normal=(Vector3.UP+along*(.77-q)+across*side*.61).normalized()
    if index==4:
     p=Vector3.UP*(1.-q)*11.8+Vector3.RIGHT.rotated(Vector3.UP,j*PI*.5)*side*2.95
     normal=Vector3.FORWARD.rotated(Vector3.UP,j*PI*.5)
    v.append(p)
    n.append(normal)
    uv.append(Vector2(.5+.5*side,q))
    colors.append(Color.WHITE*(.44+.53*q+.18*t) if index!=4 else Color.WHITE)
   if k>0:
    var b=start+2*k
    ids.append_array(PackedInt32Array([b-2,b,b-1,b-1,b,b+1]))
 return mesh(v,n,uv,ids,far_leaf if index==4 else leaf,colors)

func rock(index,meridians=18,parallels=11):
 var sphere=SphereMesh.new()
 sphere.radius=1.
 sphere.height=2.
 sphere.radial_segments=meridians
 sphere.rings=parallels
 var arr=sphere.get_mesh_arrays()
 var v=arr[Mesh.ARRAY_VERTEX]
 var n=arr[Mesh.ARRAY_NORMAL]
 for i in v.size():
  var p=v[i]
  var a=p*4.7+Vector3.ONE*index
  v[i]=p.sign()*Vector3(pow(abs(p.x),.69),pow(abs(p.y),.74),pow(abs(p.z),.81))*(1.+.11*sin(a.x)*cos(a.y)+.086*sin(a.z*2.+a.x))
  v[i].x+=p.y*.22
  n[i]=(p+Vector3(.12*sin(a.z),.07*cos(a.x),.13*sin(a.y))).normalized()
 return mesh(v,n,null,arr[Mesh.ARRAY_INDEX],stone)
