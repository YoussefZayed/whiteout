extends "res://src/hunt/structures.gd"
## A high road can meet a lower road without a barrier across the alley.
## Draw the supports in the same batch as the local houses and leave the
## underpass open. Gold-tipped planks mark the beginnings of longer leaps.
func landing(x:float,end:float,rise:float):
 var w=5.68
 var edge=absf(x)-w*.5
 var side=signf(x)
 var a=side*PI*.5
 var h=1.51
 block(Vector2(x,92.),Vector2(w,6.),-.26,h,.0,"house",DECK)
 incline(Vector2((edge+3.28)*.5*side,92.),5.9,edge-3.28,.0,h,a)
 incline(Vector2(x,99.5),w,9.,.0,h)
 incline(Vector2(x,(end+89.)*.5),w,89.-end,h,rise)
 if visuals:
  var mid=Vector3(x,h,92.)
  prism(mid,Vector3(w-.24,.08,5.8),SNOW)
  for j in 5:
   var t=j*PI*.125
   var l=Vector3(side*sin(t),.0,cos(t))
   var r=Vector3(side*sin(t+.385),.0,cos(t+.385))
   var at=mid+UP*.074+Vector3(-2.8*side,0.,-2.87)
   beam(at+l*2.47,at+r*2.47,.081,.054,BRASS)

func catwalk(start:Vector3,stop:Vector3,width:float=4.2,jump:float=.0):
 var offset=plane(stop-start)
 var length=offset.length()
 var a=atan2(offset.x,-offset.y)
 if jump>.0:
  var near=start.lerp(stop,.5-jump*.5/length)
  var far=start.lerp(stop,.5+jump*.5/length)
  world.lines.append({"a":near,"b":far,"width":width,"cleared":false,"length":jump,"axis":offset.normalized()})
  plank(start,near,width,a)
  plank(far,stop,width,a)
  if visuals:
   var u=along(a)
   var z=u.cross(UP)
   for side in [-1.,1.]:
    var lip=near if side>0. else far
    prism(lip+UP*.045+z*.08*side,Vector3(width+.22,.082,.269),BRASS,a)
    for d in [-1.,1.]:
     var stand=lip+u*d*(width*.5+.17)
     prism(stand+UP*.45,Vector3(.149,1.92,.174),WOOD,a)
     prism(stand+UP*1.39,Vector3(.196,.24,.19),BRASS,a)
     standard(stand+UP*1.245+u*(d*.28),.43,1.04,a)
    for j in 3:
     var point=lip+z*side*(j*.376+.74)+UP*.068
     for d in [-1.,1.]:
      var p0=point+u*d*width*.39
      beam(p0,p0-u*d*.482-z*side*.27,.14,.069,SEAM)
 else:plank(start,stop,width,a)

func plank(start:Vector3,stop:Vector3,w:float,a:float):
 var length=plane(stop-start).length()
 var mid=(start+stop)*.5
 var bottom=minf(start.y,stop.y)-.46
 var slope=Vector2(.0,(start.y-stop.y)/length)
 block(plane(mid),Vector2(w,length),bottom,mid.y,a,"ramp" if absf(slope.y)>.001 else "bridge",DECK,slope)
 if !visuals:return
 var u=along(a)
 var count=ceili(length/1.43)
 for d in [-1.,1.]:
  var off=u*d*(w*.5-.036)
  beam(start+off-UP*.168,stop+off-UP*.168,.32,.412,RED)
  beam(start+off+UP*.07,stop+off+UP*.07,.146,.087,BRASS)
  beam(start+off+u*d*.09+UP*.102,stop+off+u*d*.09+UP*.102,.067,.106,SNOW)
 for j in count:
  var at=start.lerp(stop,(j+.5)/count)
  var x=u*(w*.5+.24)
  beam(at-x-UP*.42,at+x-UP*.42,.205,.21,WOOD)
  if j%2==0:
   beam(at-x+UP*.025,at+x+UP*.025,.084,.093,BRASS if j==0 else SNOW)
 if length>6.:
  for d in [-1.,1.]:
   var tip=mid+u*(w*.5+.19)*d
   var drop=clampf(tip.y-2.84,.34,.96)
   beam(tip-UP*.17,tip-UP*drop,.049,.052,STEEL)
   bell(tip-UP*drop,.701)

func pass_roofs():
 # Both starting cuts turn through ninety degrees, then play differently.
 # West has a planted rail into a steep climb. East opens with a gap.
 landing(-13.16,81.,4.2)
 landing(14.3,83.,4.7)
 rail(Vector2(-13.39,73.1),6.15,.0,1.03,4.2)
 incline(Vector2(-13.42,60.5),5.73,5.14,4.2,7.4)
 catwalk(Vector3(-21.,7.4,40.2),Vector3(-41.,3.51,22.34),4.44,5.62)
 catwalk(Vector3(-52.37,3.51,17.),Vector3(-78.11,3.6,19.),4.16,5.84)
 catwalk(Vector3(15.,4.7,65.2),Vector3(16.,4.9,57.8),4.8,5.98)
 catwalk(Vector3(20.,4.9,44.54),Vector3(34.,4.14,32.94),4.24)
 catwalk(Vector3(48.4,4.14,18.4),Vector3(72.12,4.1,14.45),4.51,5.23)
 rail(Vector2(42.,21.),6.25,PI*.5,1.07,4.14)
 # Follow the north eaves to the bell house without cutting through the
 # middle. The raised crossings leave a second choice at street level.
 catwalk(Vector3(33.51,4.14,-14.93),Vector3(27.,6.18,-29.55),4.4)
 incline(Vector2(23.1,-61.),5.07,21.16,.0,6.18,PI)
 house(Vector2(-87.,-49.),14.,18.,5.23,.0,TEAL)
 catwalk(Vector3(-87.,5.9,-20.32),Vector3(-87.,5.23,-40.21),4.53,4.7)
 incline(Vector2(-87.,-66.),5.37,16.,.0,5.23,PI)
 incline(Vector2(-103.,-15.),5.72,13.,.0,5.9,PI*.5)
 catwalk(Vector3(-9.,4.06,-60.4),Vector3(1.,3.5,-76.1),4.74,4.6)
 # Low routes. Timed alternate inputs keep long straights active.
 lintel(Vector2(-62.,2.),7.72,PI*.5)
 rail(Vector2(22.1,8.),6.72,PI*.5)
 rail(Vector2(-58.,-54.),8.7,-.74)
 lintel(Vector2(45.8,-57.),9.14,.61)
 rail(Vector2(-47.,42.),8.78,.61)
 gate(Vector2(83.,56.),10.36)
 gate(Vector2(-84.,44.),10.73)
 canopy(Vector3(-13.22,4.2,81.),6.2)
 canopy(Vector3(14.3,4.7,82.),6.8)

func canopy(p:Vector3,w:float,a:float=.0):
 var arm=along(a)*(w*.5)
 var top=p+UP*4.03
 for d in [-1.,1.]:
  var tip=top+arm*d
  block(plane(tip),Vector2(.23,.25),p.y-.63,tip.y,a,"pillar",RED)
  if visuals:
   prism(tip,Vector3(.367,.39,.361),BRASS,a)
   bell(tip-UP*.86+arm.normalized()*.378*d,.79)
 if visuals:line_of_flags(top-arm,top+arm,.63)


func harbor_roofs():
 # A row of warehouses gives the western side a high crossing parallel
 # to the canal. A fall puts the runner beside a ramp back to the docks.
 incline(Vector2(-30.,94.),6.,21.,.0,4.37)
 house(Vector2(-33.,46.),13.,9.,4.04,.0,TEAL)
 catwalk(Vector3(-30.,4.37,62.64),Vector3(-32.,4.04,50.38),4.31,5.2)
 catwalk(Vector3(-35.,4.04,41.6),Vector3(-29.,3.2,16.79),4.36,6.)
 house(Vector2(-84.,-6.),13.,14.,4.03)
 house(Vector2(-85.,-46.),18.,15.,4.34,.0,TEAL)
 catwalk(Vector3(-86.,4.5,22.72),Vector3(-84.,4.03,.51),4.3,4.9)
 # The narrowest part of the west dock has an open side on the lake.
 catwalk(Vector3(-89.,4.03,-12.74),Vector3(-90.,4.34,-38.68),4.78,6.32)
 incline(Vector2(-85.,-65.),6.73,23.1,.0,4.34,PI)
 house(Vector2(-45.,-96.),15.,11.,4.06)
 incline(Vector2(-65.,-96.),6.18,25.,.0,4.06,PI*.5)
 catwalk(Vector3(36.,3.8,-59.),Vector3(48.,3.6,-66.),4.77)
 catwalk(Vector3(54.3,3.9,-21.),Vector3(35.9,3.8,-27.),4.28,6.)
 bridge(Vector2(73.,21.),12.,19.,4.2)
 incline(Vector2(84.,21.),5.9,10.,.0,4.2,-PI*.5)
 catwalk(Vector3(68.,4.2,11.74),Vector3(59.,3.9,-8.76),5.,6.05)
 house(Vector2(37.,28.),16.,11.,3.95)
 catwalk(Vector3(44.9,3.95,28.),Vector3(67.12,4.2,24.),4.82,5.56)
 catwalk(Vector3(29.11,3.95,31.),Vector3(22.,3.9,37.),4.91)
 incline(Vector2(38.,50.),5.94,33.3,.0,3.95)
 canopy(Vector3(13.,3.9,54.),5.8)
 canopy(Vector3(-24.,4.1,-22.),5.62)
 canopy(Vector3(28.,3.8,-43.),6.16)
 # Sliding through a loading gate is fast, vaulting the cargo is safer
 # when a raven is attacking and a rooftop line skips both.
 rail(Vector2(-22.,33.),9.2,PI*.5)
 lintel(Vector2(-88.,-31.),8.1)
 rail(Vector2(-17.,-88.),9.8,PI*.5)
 lintel(Vector2(26.,-87.),9.23,PI*.5)
 lintel(Vector2(93.,-46.),11.13)
 rail(Vector2(92.,5.),9.86)
 rail(Vector2(37.,7.4),13.4,PI*.5)
 lintel(Vector2(80.,42.),10.12,PI*.5)
 guide_posts(Vector2(-100.,-61.),Vector2(-78.,-73.))
 guide_posts(Vector2(84.,-59.),Vector2(103.,-61.))
 gate(Vector2(-73.,-50.),9.3,-.79)
 gate(Vector2(46.,-16.),9.1,-1.04)
 courtyard(Vector2(48.,-9.),4.3)
 courtyard(Vector2(-4.,-48.),6.)
 courtyard(Vector2(25.,96.),3.17)
 for pos in [Vector2(29.,64.),Vector2(81.,-12.),Vector2(-41.,-16.),Vector2(-72.,-73.),Vector2(-38.,-65.),Vector2(85.,67.)]:
  tree(pos,1.31)

func keep_roofs():
 # Four upper arms converge on the boss arena. The west and east
 # crossings run beneath the outer bell platforms.
 for j in 4:
  var a=PI*.5*j
  var dir=Vector2.UP.rotated(a)
  var side=dir.rotated(PI*.5)
  var p=dir*35.34+side*14.76
  var q=dir*12.74+side*8.02
  catwalk(vec(p)+UP*5.21,vec(q)+UP*4.8,4.88,6.14)
  canopy(vec(dir*56.+side*17.)+UP*5.21,6.8,a)
  rail(dir*68.5+side*17.,8.3,a,1.18,5.21)
 catwalk(Vector3(-78.,5.21,-23.34),Vector3(-80.,5.6,-34.13),4.45,5.18)
 catwalk(Vector3(-23.21,5.21,63.7),Vector3(-50.71,3.3,63.7),4.13,6.7)
 catwalk(Vector3(80.,5.21,12.),Vector3(81.,4.7,-18.1),4.49,6.36)
 # A second belt of roofs and passages breaks up the long outside loop.
 house(Vector2(45.,76.),17.,12.,4.3,.0,TEAL)
 house(Vector2(36.,44.),13.,13.,4.36)
 incline(Vector2(45.,94.),6.12,24.,.0,4.3)
 catwalk(Vector3(42.,4.3,70.21),Vector3(36.,4.36,50.31),5.3,4.6)
 house(Vector2(-46.,-75.),20.,13.,4.47)
 house(Vector2(-53.,-100.),12.,12.,4.47,.0,TEAL)
 catwalk(Vector3(-53.,4.47,-81.3),Vector3(-53.,4.47,-94.15),4.1,5.81)
 incline(Vector2(-27.,-75.),5.77,18.,.0,4.47,-PI*.5)
 house(Vector2(49.,-58.),19.,12.,3.77)
 catwalk(Vector3(23.29,5.21,-64.),Vector3(39.72,3.77,-62.),4.29,6.21)
 incline(Vector2(49.,-77.),5.95,26.,.0,3.77,PI)
 bridge(Vector2(100.,27.),10.,10.,4.24)
 catwalk(Vector3(95.18,4.24,24.),Vector3(81.,5.21,21.),4.68,4.7)
 # The low circuit trades climbing for a tighter succession of braces,
 # timber rails and vaulted passages. Leave the outer snowfields open.
 rail(Vector2(-26.,59.),9.11,PI*.5)
 lintel(Vector2(-61.,10.),8.9)
 rail(Vector2(-34.,-19.),8.1)
 gate(Vector2(-87.,-82.),10.54,-.53)
 rail(Vector2(-65.,-88.),8.12,PI*.5)
 lintel(Vector2(-29.,-84.5),8.51,PI*.5+.38)
 rail(Vector2(0.,-43.),9.31)
 lintel(Vector2(0.,-83.),10.41)
 rail(Vector2(98.,7.),8.23,PI*.5)
 lintel(Vector2(106.,22.),8.73,.043)
 rail(Vector2(93.,38.),8.97,PI*.5+.231)
 lintel(Vector2(27.,65.),11.7,PI*.5)
 rail(Vector2(52.,62.),8.31,PI*.5)
 gate(Vector2(53.,7.),8.77)
 gate(Vector2(52.,-39.),11.62,-.67)
 gate(Vector2(-52.,-24.),9.83,.61)
 courtyard(Vector2(-46.,21.),4.7)
 courtyard(Vector2(75.,-61.),6.9)
 courtyard(Vector2(-39.,82.),6.7)
 courtyard(Vector2(72.,72.),5.74)
 for p in [Vector2(-90.,14.),Vector2(-70.,17.),Vector2(14.,95.),Vector2(-12.,-89.),Vector2(33.,-82.),Vector2(54.,86.)]:
  tree(p,1.37)
