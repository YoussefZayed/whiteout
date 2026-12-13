extends "res://src/hunt/rooftops.gd"
## Silhouettes above the roof line give the player a bearing without
## looking at the map. Both the deck and the stone steps are solid.
var bronze
func sentinel(p:Vector2,a:float,k:float):
 var h=1.98
 var width=3.71
 var depth=2.63*k
 var mid=vec(p)
 var forward=along(a+PI*.5)*-1.
 var across=along(a)
 terrain.insert(p,Vector2(width,depth),-.22,h,a,"house")
 # Leave the side ledge traversable, with a solid chest and hindquarters.
 terrain.insert(p+plane(forward)*k*.157,Vector2(.42*k,1.296*k),h-.12,h+k*.89,a,"pillar")
 terrain.insert(p+plane(forward)*k*.86,Vector2(.324*k,.37*k),h+k*.58,h+k*1.19,a,"pillar")
 if !visuals:return
 for spec in [[.0,.44,.0,STONE],[.44,.51,.06,BRASS],[.51,.71,.084,TILE],
              [.71,1.49,.19,STONE],[1.49,1.64,.054,WOOD],[1.64,1.78,.028,BRASS],
              [1.78,1.92,-.027,TILE],[1.92,h+.03,-.052,SNOW]]:
  var low=spec[0]
  var high=spec[1]
  prism(mid+UP*(low+high)*.5,Vector3(width-2.*spec[2],high-low,depth-2.*spec[2]),spec[3],a)
 for side in [-1.,1.]:
  guardian(mid+UP*1.079+forward*(depth*.5-.158)*side,across*-side,.46)
  for j in 5:
   var pt=mid+UP*1.108+across*(width*.5-.177)*side+forward*(j-2.)*depth*.181
   var crossbeam=forward*.72
   var rise=UP*.262
   for i in [-1.,1.]:
    beam(pt+crossbeam*i,pt+rise,.045,.046,BRASS)
    beam(pt+crossbeam*i,pt-rise,.045,.046,BRASS)
 if bronze==null:
  bronze=m.shader("sentinel",{"grit":m.grain,"bones":m.cache.wolfmid.surface_get_material(0).get_shader_parameter("bones")})
 var statue=m.put(world,"wolfmid",mid+UP*(h-.03))
 statue.material_override=bronze
 statue.set_instance_shader_parameter("rest",1.)
 statue.rotation.y=-a
 statue.scale=Vector3.ONE*k
 statue.extra_cull_margin=.92


func skiff(p:Vector2,a:float,trim:int,canvas=true):
 # A low cargo deck held in the ice. The flared ends use narrower
 # footprints, so an oblique approach can skim the stem or vault over it.
 var x=along(a)
 var z=x.cross(UP)
 var at=vec(p)
 var deck=1.02
 terrain.insert(p,Vector2(3.91,7.84),-.34,deck,a,"vault")
 terrain.insert(p-plane(z)*4.69,Vector2(2.97,1.62),-.34,deck+.082,a,"vault")
 terrain.insert(p+plane(z)*4.71,Vector2(2.53,1.72),-.34,deck+.11,a,"vault")
 if canvas:terrain.insert(p,Vector2(.379,.379),deck-.12,10.3,a,"pillar")
 if !visuals:return
 var q=chunk(at)
 var bands=[[-5.57,1.07,.21],[-4.7,1.73,.07],[-3.1,2.03,.0],[.0,2.09,.0],[3.13,1.93,.0],[4.73,1.44,.096],[5.68,.54,.241],[6.1,.096,.51]]
 for j in range(1,bands.size()):
  var left=bands[j-1]
  var right=bands[j]
  var low1=at+z*left[0]*.92-UP*.43
  var low2=at+z*right[0]*.92-UP*.43
  var hi1=at+z*left[0]+UP*(deck+left[2])
  var hi2=at+z*right[0]+UP*(deck+right[2])
  var beam1=x*left[1]
  var beam2=x*right[1]
  faces(q,[low1-beam1*.72,low1+beam1*.72,low2+beam2*.72,low2-beam2*.72],
        [hi1-beam1,hi1+beam1,hi2+beam2,hi2-beam2],WOOD)
  for d in [-1.,1.]:
   var l=hi1+beam1*d
   var r=hi2+beam2*d
   beam(l,r,.18,.169,trim)
   beam(l+UP*.103,r+UP*.103,.185,.06,SNOW)
   beam(l-UP*.121,r-UP*.121,.14,.065,BRASS)
   beam(l.lerp(low1+beam1*d*.72,.4),r.lerp(low2+beam2*d*.72,.4),.115,.11,STEEL)
   if j<bands.size()-1:prism(r+UP*.08,Vector3(.126,.38,.126),BRASS,a)
 for j in 7:
  prism(at+UP*deck+z*(j-3)*1.01,Vector3(3.62,.054,.826),DECK,a,.87)
 for d in [-1.,1.]:
  prism(at-z*5.32+x*d*.78+UP*1.47,Vector3(.091,.635,.091),WOOD,a)
  bell(at-z*5.32+x*d*.78+UP*1.96,.73)
 var stem=at+z*6.46+UP*2.41
 beam(stem,at+z*5.62+UP*.373,.147,.19,trim)
 bell(stem,.91)
 if !canvas:
  for j in 3:
   var rb=at+z*(j-1)*1.47+UP*1.126
   prism(rb,Vector3(3.42,.16,.49),trim,a)
  return
 var column=at+UP*10.31
 beam(at+UP*deck,column,.326,.326,WOOD)
 for y in [1.24,1.39,3.68,9.67,10.2]:
  prism(at+UP*y,Vector3(.424,.095,.424),BRASS,a)
 beam(column,stem,.031,.038,STEEL)
 for d in [-1.,1.]:
  beam(column-UP*.32,at+UP*1.13-z*4.93+x*d*1.33,.041,.033,WOOD)
  beam(column-UP*4.36,at+UP*1.16+x*d*2.,.033,.034,WOOD)
 var u=along(a+.167)
 var n=u.cross(UP)
 var corner=column-UP*.66+n*.21
 for j in 7:
  var v=j/6.
  var k=1.21+1.56*v
  var point=corner-UP*5.67*v+u*(.45-.72*v)
  var tip=point+u*(k+.238)
  var end=point-u*(k+.238)
  beam(end,tip,.071,.082,WOOD)
  if j==0:
   beam(end,column,.029,.029,BRASS)
   beam(tip,column,.029,.029,BRASS)
  if j==6:
   beam(end,at+UP*1.12-x*1.87-z*1.37,.034,.037,WOOD)
   beam(tip,at+UP*1.12+x*1.87-z*1.37,.034,.037,WOOD)
 # The cloth billows between battens and stays stitched along each spar.
 var pigment=Color(1.,.48,.82 if trim==TEAL else .21)
 for j in 18:
  for i in 8:
   var grid=[]
   for corner0 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
    var s=(i+corner0.x)/8.
    var v=(j+corner0.y)/18.
    var billow=sin(v*6.*PI)*sin(v*6.*PI)*.32*(.46+sin(s*PI)*.54)
    grid.append(corner-UP*5.67*v+u*(.45-.72*v+(s*2.-1.)*(1.21+1.56*v))+n*billow)
   var index=strips.uv.size()
   strips.add(grid[0],grid[1],grid[2],grid[3],pigment,j/18.,(j+1)/18.,true)
   for c in 4:strips.uv[index+c].x=(i+int(c==1 or c==2))/8.
