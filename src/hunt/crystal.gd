extends RefCounted
## Bake a formation into one mesh. Each facet stores its own pivot so it can
## break free in the shader without allocating a node or body per chip.
var pos=PackedVector3Array()
var norm=PackedVector3Array()
var color=PackedColorArray()
var pivot=PackedVector2Array()
var uv=PackedVector2Array()
var index=PackedInt32Array()
var rand=RandomNumberGenerator.new()
func _init(seed_value):
 rand.seed=seed_value
func face(a:Vector3,b:Vector3,c:Vector3,inside:Vector3):
 var n=(c-a).cross(b-a).normalized()
 var center=(a+b+c)/3.
 if n.dot(center-inside)<0.:
  var tmp=c
  c=b
  b=tmp
  n=-n
 var seed_value=rand.randf()
 var i=0
 for point in [a,b,c]:
  index.append(pos.size())
  pos.append(point)
  norm.append(n)
  pivot.append(Vector2(center.x,center.z))
  uv.append(Vector2(seed_value,point.y))
  color.append(Color(center.y*.125+.25,float(i==0),float(i==1),float(i==2)))
  i+=1
func grow(at:Vector3,size:Vector3,rot:Vector3):
 var axes=Basis.from_euler(rot).scaled_local(size)
 var count=rand.randi_range(5,7)
 var bottom=[]
 var shoulder=[]
 var start=rand.randf()*TAU
 var lean=Vector3(rand.randf_range(-.4,.4),1.,rand.randf_range(-.53,.53))
 var tip=at+axes*lean
 for j in count:
  var a=start+(j+rand.randf_range(-.21,.21))*TAU/count
  var rim=Vector3(cos(a),0.,sin(a))
  var h=rand.randf_range(.29,.64)+.13*rim.x
  bottom.append(at+axes*(rim*rand.randf_range(.94,1.23)-Vector3.UP))
  shoulder.append(at+axes*(rim*rand.randf_range(.64,.93)+lean*h))
 for j in count:
  face(bottom[j-1],bottom[j],shoulder[j],at)
  face(shoulder[j],shoulder[j-1],bottom[j-1],at)
  face(shoulder[j-1],shoulder[j],tip,at)
func bake(world,entry,mat):
 var models=world.models
 var crystal=models.put(world,models.mesh(pos,norm,uv,index,mat,color,pivot))
 crystal.transform=entry.node.transform
 crystal.extra_cull_margin=6.4
 entry.skin=crystal
