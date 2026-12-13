extends "res://src/hunt/dressing.gd"
## The low houses have walkable roofs. Red wood and brass follow each
## accessible eave, with taller tiled towers marking the district boundary.
func house(p:Vector2,w:float,l:float,h:float,a=.0,trim=RED):
 var b=block(p,Vector2(w,l),-.56,h,a,"house",PLASTER)
 if not visuals:return b
 var mid=vec(p)
 var floors=maxi(1,roundi(h/3.81))
 var rise=h/floors
 roofs.append([mid,w,l,h,a,trim])
 for d in 4:
  var phi=a+d*PI*.5
  var u=along(phi)
  var width=w if d%2==0 else l
  var depth=l if d%2==0 else w
  var n=u.cross(UP)
  var center=mid+n*depth*.5
  var pieces=maxi(2,roundi(width/3.34))
  var panel=width/pieces
  for j in floors:
   var at=center+UP*j*rise
   prism(at+UP*.33,Vector3(width,.73,.23),STONE,phi)
   prism(at+UP*.76,Vector3(width,.128,.27),WOOD,phi)
   prism(at+UP*(rise-.45),Vector3(width+.18,.34,.26),WOOD,phi)
   for i in pieces:
    var fp=at+u*(panel*(i+.5)-width*.5)
    var door=j==0 and i==pieces/2 and d%2==0
    var warm=(i+2*d+floors)%4!=1
    var at_y=.0 if door else rise*.354
    var y1=rise-.807
    var w0=panel*.69
    var panel_h=y1-at_y
    var pt=fp+UP*(at_y+panel_h*.5)+n*.097
    if door:
     doors.append([fp,phi,y1,w0,trim])
     prism(pt,Vector3(w0+.34,panel_h,.16),DECK,phi,.65)
     prism(pt+UP*panel_h*.314+n*.124,Vector3(w0,panel_h*.17,.08),WINDOW,phi)
     prism(pt+n*.128,Vector3(.084,panel_h,.09),BRASS,phi)
    else:
     prism(pt,Vector3(w0,panel_h,.135),WINDOW if warm else STEEL,phi)
     for j0 in [-1,1]:
      prism(pt+u*(j0*w0*.172)+n*.086,Vector3(.056,panel_h,.074),WOOD,phi)
     prism(pt+UP*.159+n*.098,Vector3(w0,.072,.076),WOOD,phi)
    for side in [-1.,1.]:
     prism(pt+u*side*(w0*.5+.048)+n*.058,Vector3(.126,panel_h+.27,.135),WOOD,phi)
    prism(fp+n*.153+UP*y1,Vector3(w0+.38,.139,.32),trim,phi)
    if !door:
     prism(fp+n*.135+UP*at_y,Vector3(w0+.37,.15,.38),WOOD,phi)
     prism(fp+n*.18+UP*(at_y+.098),Vector3(w0+.34,.067,.32),SNOW,phi)
   for i in range(pieces+1):
    var pt=at+u*(i*panel-width*.5)
    prism(pt+UP*rise*.5,Vector3(.236,rise,.298),trim,phi)
    for y0 in [.52,rise-.648]:
     prism(pt+UP*y0,Vector3(.269,.12,.335),BRASS,phi)
    if i%2==0 and d%2==0:bell(pt+UP*(rise-.937)+n*.481,.87)
    if j==floors-1 and i==1 and width>6.1 and d%2==1:
     standard(pt+n*.282+UP*(rise-.56),.891,2.37,phi)
  for k in 3:
   prism(center+UP*(h-.454+k*.149),Vector3(width+.39,.117,.381+k*.061),[trim,STEEL,BRASS][k],phi)
 # Hand-placed cap, thin enough that the motor runs over it from a ramp.
 prism(mid+UP*(h-.038),Vector3(w+.32,.126,l+.32),TERRACE,a)
 return b

func incline(p:Vector2,width:float,length:float,low:float,high:float,a=.0):
 # In local space the shallow end faces +Z.
 var climb=high-low
 var b=block(p,Vector2(width,length),low-.47,(low+high)*.5,a,"ramp",DECK,Vector2(0.,-climb/length))
 if !visuals:return b
 var u=along(a)
 var z=u.cross(UP)
 var start=vec(p)+z*length*.5+UP*low
 var stop=vec(p)-z*length*.5+UP*high
 for d in [-1.,1.]:
  var side=u*(width*.5-.164)*d
  var offset=u*(width*.5+.033)*d
  beam(start+side,stop+side,.15,.17,RED)
  beam(start+side+UP*.074,stop+side+UP*.074,.062,.058,SEAM)
  beam(start+offset,stop+offset,.147,.213,SNOW)
  beam(start+offset-UP*.26,stop+offset-UP*.26,.106,.142,TILE)
 var n=ceili(length/.58)
 for j in n:
  var f=(float(j)+.52)/n
  var at=start.lerp(stop,f)
  var crossbar=u*(width*.5-.29)
  beam(at-crossbar,at+crossbar,.15,.044,SNOW if j%3==1 else WOOD)
  if j%4==0 and f<.86:
   for side in [-1.,1.]:
    var pt=at+u*side*(width*.5-.55)
    beam(pt,pt+u*(-side*.217)+z*.17,.081,.087,BRASS)
 return b

func bridge(p:Vector2,w:float,length:float,h:float,a=.0):
 var b=block(p,Vector2(w,length),h-.49,h,a,"bridge",DECK)
 if !visuals:return
 var mid=vec(p)+UP*h
 var u=along(a)
 var z=u.cross(UP)
 prism(mid-UP*.032,Vector3(w*.897,.103,length),SNOW,a)
 for side in [-1.,1.]:
  var at=mid+u*side*(w*.5-.093)
  prism(at-UP*.18,Vector3(.293,.46,length),RED,a)
  prism(at+UP*.06,Vector3(.106,.059,length),BRASS,a)
  for j in [-1.,1.]:
   var anchor=at+z*(length*.5-.36)*j
   var reach=clampf(h-2.41,.49,1.56)
   beam(anchor-UP*.13,anchor-z*(length*.22)*j-UP*reach,.204,.187,WOOD)
   if length>3. and h>3.6:
    var place=anchor+u*.23*side
    beam(place-UP*.18,place-UP*.93,.042,.042,STEEL)
    bell(place-UP*.96,.682)
 var n=ceili(length/2.)
 for j in range(n):
  var at=mid+z*(float(j)/n-.5)*length
  prism(at-UP*.41,Vector3(w+.46,.217,.233),WOOD,a)
  if j%2==1:prism(at+UP*.015,Vector3(w-.351,.06,.115),DECK,a)

func yoke(base:Vector3,a:float):
 var u=along(a)
 var top=base+UP*5.29
 for d in [-1.,1.]:
  var foot=base+u*d*2.69
  block(plane(foot),Vector2(.29,.38),base.y-.11,top.y,a,"pillar",TEAL)
  if !visuals:continue
  prism(foot+UP*.26,Vector3(.61,.56,.72),STONE,a)
  prism(foot+UP*.57,Vector3(.44,.12,.51),BRASS,a)
  beam(foot+UP*4.,top-u*d*1.48+u*d*2.69,.19,.18,TEAL)
  standard(foot+UP*4.9+u*d*.51,.67,2.37,a,true)
  beam(top+u*d*2.7,top+u*d*3.59+UP*.39,.21,.27,BRASS)
 prism(top,Vector3(6.85,.254,.58),TEAL,a)
 prism(top+UP*.12,Vector3(6.92,.132,.62),BRASS,a)
 prism(top+UP*.246,Vector3(6.96,.121,.647),SNOW,a)
 prism(top-UP*.28,Vector3(5.61,.093,.44),RED,a)

func rail(p:Vector2,width:float,a=.0,h=1.09,base=.0):
 var b=block(p,Vector2(width,.565),base-.073,base+h,a,"vault",WOOD)
 if !visuals:return
 var o=vec(p)+UP*base
 var u=along(a)
 prism(o+UP*h*.86,Vector3(width+.171,.35,.664),RED,a)
 prism(o+UP*(h+.022),Vector3(width+.081,.129,.67),SNOW,a)
 for side in [-1.,1.]:
  var edge=o+u*side*(width*.5-.249)
  prism(edge+UP*h*.51,Vector3(.484,h+.13,.734),WOOD,a)
  prism(edge+UP*(h-.037),Vector3(.519,.115,.761),BRASS,a)
  prism(edge+UP*(h+.087),Vector3(.553,.133,.782),SNOW,a)
 for t in [-1.,1.]:
  var face=o+u.cross(UP)*t*.347+UP*(h-.145)
  prism(face,Vector3(width-.819,.061,.059),SEAM,a)
  for k in [-1.,1.]:
   var left=face+u*(width*.5-1.04)*k-UP*.36
   beam(left+u*.43*k-UP*.185,left-u*.43*k+UP*.195,.053,.148,BRASS)
func lintel(p:Vector2,width:float,a=.0,base=.0):
 block(p,Vector2(width+.62,1.19),base+.864,base+3.39,a,"lintel",DECK)
 var u=along(a)
 var z=u.cross(UP)
 var o=vec(p)+UP*base
 for side in [-1.,1.]:
  var end=o+u*(width*.5+.321)*side
  block(plane(end),Vector2(.64,1.63),base-.29,base+3.42,a,"pillar",STONE)
 if !visuals:return
 prism(o+UP*.985,Vector3(width+.73,.304,1.38),RED,a)
 prism(o+UP*.906,Vector3(width+.82,.066,1.398),SEAM,a)
 prism(o+UP*3.26,Vector3(width+1.89,.134,1.65),BRASS,a)
 prism(o+UP*3.391,Vector3(width+1.86,.143,1.68),SNOW,a)
 for d in [-1.,1.]:
  for t in [-1.,1.]:
   var node=o+u*(width*.5-.857)*t+z*.67*d
   standard(node+UP*3.05,.757,1.93,a)
   bell(node+u*t*1.21+UP*2.33+z*d*.361,.96)
   var top=o+z*.682*d+u*t*.78+UP*2.35
   beam(top,top-u*t*.78-UP*.58,.068,.118,BRASS)
   beam(top+UP*.37,top-u*t*.78-UP*.21,.065,.085,BRASS)
 var n=maxi(2,ceili(width/1.8))
 for i in n:
  var loc=o+u*((i+.523)/n-.5)*width
  prism(loc+UP*2.21,Vector3(.19,1.95,1.34),WOOD,a)
func gate(p:Vector2,width:float,a=.0,base=.0,large=false):
 var k=1.38 if large else 1.
 var u=along(a)
 var z=u.cross(UP)
 var o=vec(p)+UP*base
 var h=6.29*k
 var s=(width+1.03*k)*.5
 for d in [-1.,1.]:
  var base_p=o+u*d*s
  block(plane(base_p),Vector2(1.16,1.38)*k,base-.41,base+h+.1,a,"pillar",RED)
  if !visuals:continue
  for n in 3:
   var w=1.74-n*.22
   prism(base_p+UP*k*(.136+n*.24),Vector3(w,.251,w+.16)*k,STONE if n<2 else BRASS,a)
  for h0 in [.83,1.09,4.4,4.83,5.76,6.04]:
   prism(base_p+UP*h0*k,Vector3(1.238,.092,1.442)*k,BRASS if h0<5. else STEEL,a)
  for t in [-1.,1.]:
   var v=base_p+z*.763*k*t
   var top=v+UP*5.84*k
   beam(top-u*d*1.5*k,top-UP*1.5*k,.181*k,.171*k,WOOD)
   bell(top-z*.21*t+u*1.093*d*k-UP*k*1.35,k*1.22)
   standard(top+u*d*.216*k,.784*k,3.25*k,a)
 block(p,Vector2(width+4.72*k,2.35*k),base+5.7*k,base+h,a,"bridge",WOOD)
 if !visuals:return
 var crown=o+UP*h
 var lint=width+4.57*k
 prism(crown-UP*1.55*k,Vector3(lint-.43,.282*k,.47*k),RED,a)
 prism(crown-UP*.094*k,Vector3(lint+.38,.141*k,2.42*k),BRASS,a)
 roof(crown,lint+.61*k,3.65*k,1.264*k,a,k)
 for d in [-1.,1.]:
  var t=crown+z*d*.71*k-UP*k*1.03
  guardian(t,u*d,k)
func ridge(p:Vector2,length:float,h:float,a=.0,width=1.4):
 block(p,Vector2(width,length),-.3,h,a,"wall",STONE)
 if !visuals:return
 var o=vec(p)
 var x=along(a)
 var z=x.cross(UP)
 prism(o+UP*(h-.18),Vector3(width+.22,.263,length+.08),WOOD,a)
 prism(o+UP*(h-.03),Vector3(width+.282,.186,length+.108),SNOW,a)
 for side in [-1.,1.]:
  var face=o+x*(width*.5+.028)*side
  for y0 in [1.7,1.92,h-.37]:
   prism(face+UP*y0,Vector3(.09,.091,length),SEAM if y0<1.8 else BRASS,a)
  var count=roundi(length/3.91)
  for j in range(count+1):
   var center=face+z*length*(float(j)/count-.5)
   prism(center+UP*h*.46,Vector3(.21,h*.93,.259),RED,a)
   prism(center+UP*1.74,Vector3(.221,.345,.32),BRASS,a)
   if j%2==0:standard(center+UP*(h-.59)+x*side*.108,1.06,minf(1.58,h-3.4),a+PI*.5)
func shrine(p:Vector2,h:float,a:float):
 var o=vec(p)+UP*h
 var x=along(a)
 var z=x.cross(UP)
 # Sanctuary open on four sides. The circular stepping stone is flush
 # enough to be entered from every direction, including backwards.
 for j in 3:
  var w=6.71-j*.3
  prism(o+UP*.038*j,Vector3(w,.076,w),[BRASS,TILE,SNOW][j],a)
 for i in [-1.,1.]:
  for j in [-1.,1.]:
   var d=o+x*i*3.68+z*j*3.68
   block(plane(d),Vector2(.481,.481),h-.28,h+4.22,a,"pillar",TEAL)
   prism(d+UP*4.06,Vector3(.78,.27,.81),BRASS,a)
   prism(d+UP*4.27,Vector3(.624,.22,.63),SNOW,a)
   prism(d+UP*.59,Vector3(.792,1.22,.792),STONE,a)
   prism(d+UP*1.26,Vector3(.84,.13,.86),BRASS,a)
   standard(d+UP*3.8+x*i*.62,.694,2.65,a)
   bell(d+UP*2.84+z*j*.474,.78)
func courtyard(p:Vector2,r:float,a=.0):
 # Tangled roots and hollow rocks fill the islands outside the fast lines.
 var n=roundi(r*.37)+2
 for i in n:
  var side=Vector2.RIGHT.rotated(a+float(i)*TAU/n)
  var pt=p+side*(r*.69)
  tree(pt,.69+.49*absf(cos(i+pt.x)))
  if !visuals:continue
  for j in 5:
   var low=pt+Vector2.from_angle(rng.randf_range(-PI,PI))*rng.randf_range(.2,1.52)
   var h=rng.randf_range(.29,.69)
   batch("thicket"+str(j%3),Transform3D(basis(1.09*j).scaled(Vector3.ONE*h),vec(low)-UP*.03))
 var w=Vector2.ONE*r*.89
 terrain.insert(p,w,-.6,1.38,a,"rock")
 if visuals:batch("crag0",Transform3D(basis(a).scaled_local(Vector3(w.x*.78,1.76,w.y*.78)),vec(p)-UP*.34))
func guide_posts(a:Vector2,b:Vector2):
 var d=(b-a).normalized()
 for p in [a,b]:
  block(p,Vector2(.24,.24),-.3,5.84,d.angle(),"pillar",WOOD)
  bell(vec(p)+UP*4.38,.814)
 line_of_flags(vec(a)+UP*5.61,vec(b)+UP*5.61,1.3)
