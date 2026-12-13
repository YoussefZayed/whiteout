extends RefCounted
const H=preload("res://src/hunt/layouts.gd")
const GOLD=Color("ffda94")
const TEAL=Color("87efff")
const MILK=Color("f8f8f4")
const MUTE=Color("c4d3e3")
const RED=Color("ff837b")
const DEEP=Color("091528")
const INK=Color("061225d0")
const HAIR=Color("d2e8ff4a")
var u
var g
var h
var b
var f
var board=[]
var maps={}
var map_stamp=0
var label=""
var action_time=.0
var advice=.0
var contact_in=-1.
var timing=.0
func _init(ui):
 u=ui
 g=ui.game
func sync():
 h=g.hunt
 b=h.body
 f=h.fight
func briefing():
 sync()
 var i=h.stage
 var left=u.left+104.
 var bottom=u.bottom-98.
 u.bottom_fade(536.)
 u.cap("PACK HUNT     /     %02d     /     "%(i+1)+H.REGION[i],left,bottom-278,GOLD,0,17,4)
 u.face(H.NAMES[i],left-3,bottom-178,73)
 var label0="Shoot red ice, then reach each wolf. Rescue all %d in any order."%f.shrines.size()
 if i==1:label0="Aim at a blue bell and press E to cross the ice. Rescue all four wolves in any order."
 if i==2:label0="Dash as a strike lands to send it back. Save all five wolves, then break the crown."
 if h.found>0:
  label0="At the last rescue. %d wolves still need you."%(f.shrines.size()-h.found)
  if h.found==f.shrines.size():label0="Break the storm crown above the central gate." if f.king and f.king.active else "Bring the pack to the golden gate."
 u.text(label0,left,bottom-118,25)
 var tips=[["WASD","Move"],["MOUSE","Look"],["SPACE","Jump"],["SHIFT","Slide"],["LMB","Cast"],["RMB","Dash"],["TAB","Map"]]
 if i>0:tips.insert(6,["E","Bell pull"])
 var x=left
 for pair in tips:
  u.text(pair[0],x,bottom,19,GOLD,0,u.FONT,1)
  x+=u.FONT.get_string_size(pair[0],HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+16.
  u.text(pair[1],x,bottom,21,MILK)
  x+=u.FONT.get_string_size(pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+42.
 var right=u.right-97.
 if h.ghost.duration()>.0:
  u.cap("G   GHOST    "+("ON" if h.ghost.setting else "OFF")+"   /   "+u.format_time(h.ghost.duration()),right,bottom-148.,TEAL,2,16)
 u.cap("MOVE   TO   START",right,bottom-4,GOLD,2,24,4)
 u.line(right-286.,bottom+17.,right,bottom+17.,Color(GOLD,.36),1.35)
 u.line(right-286.,bottom+17.,right-286.+286.*(.63+.37*sin(g.clock*3.)),bottom+17.,GOLD,2.44)
 u.cap("ESC   PAUSE",right,bottom-80.,MUTE,2,16)
func results():
 sync()
 var i=h.stage
 var x=143.
 u.shade(1610.)
 u.box(u.left,u.top,u.sz.x,u.sz.y,Color("06152752"))
 u.cap("PACK HUNT    /    %02d    /    "%(i+1)+H.NAMES[i].to_upper(),x,153,GOLD)
 var won=g.state=="won"
 u.face("Home together" if won else "Pack scattered",x-4,256,71)
 u.line(x,301,x+827.,301,Color(GOLD,.57))
 if won:
  for j in 3:u.jewel(x+21.+55.*j,378,17,GOLD,j<g.stars)
  u.text("%d PTS"%g.score,x+222.,393.,43)
  if g.best:u.cap("PERSONAL BEST",x+559.,384.,TEAL)
 else:u.text(g.lost_reason,x,390.,35,GOLD)
 u.text("%s   /   %d of %d rescued   /   %d ravens   /   %d retries"%[u.format_time(g.elapsed),h.found,f.shrines.size(),g.kills,g.attempts],x,471,23)
 var detail="All rescued wolves stay with you on retry. Move out of red circles."
 if won:detail="Assist limits the run to one star." if g.assisted else "Two stars for a clean run. Finish under %d seconds for three."%H.PAR[i]
 u.text(detail,x,524,22,MUTE)
 if won and !h.lines.is_empty():faint("ROOF GAPS    %d OF %d"%[h.cleared,h.lines.size()],x,571.,16,GOLD,1.,0)
 if won and h.ghost.duration()>.0:
  var ghost_label="NEW BEST TIME" if h.ghost.personal else "BEST TIME"
  faint(ghost_label+"   "+u.format_time(h.ghost.duration())+"     /     G   GHOST "+("ON" if h.ghost.setting else "OFF"),x+259.,571.,16,TEAL,1.,0,1)
 if won:
  if i<2:u.button("hunt"+str(i+1),"Next district",x,623.,696.,81,H.NAMES[i+1])
  else:u.button("levels","Choose level",x,623.,696.,81,"ALL DISTRICTS OPEN")
  u.button("restart","Hunt again",x,704.,696.,81)
 else:
  u.button("retry","Retry checkpoint",x,623.,696.,81,"+3 s")
  u.button("restart","Restart hunt",x,704.,696.,81)
 u.button("home","Main menu",x,785.,696.,81)
func faint(t,x,y,px,col=MILK,a=1.,align=1,space=2):
 u.whisper(t,x,y,px,col,a,align,space)
func marker(at,r,tint,alive=true):
 u.jewel(at.x,at.y,r+1.84,Color(DEEP,.76))
 u.jewel(at.x,at.y,r,tint,alive)
 if alive:u.jewel(at.x,at.y,r*.397,Color(DEEP,.91))
func objective():
 if f.goal.visible:return [f.home,"GOLDEN GATE",GOLD]
 if f.king and f.king.active:return [f.king.point,"STORM CROWN",RED]
 return []
func objectives():
 var icon=objective()
 if !icon.is_empty():return [icon]
 var list=[]
 for s in f.shrines:
  if s.visited:continue
  var name0=H.PLACE_NAMES[h.stage][s.index].to_upper()
  list.append([s.spot,name0,RED if s.active else GOLD])
 return list
func compass():
 var top=u.top+71.
 var entries=objectives()
 var player=b.position()
 var emphasis=INF
 var selected=null
 var closest=INF
 var near=null
 var angle=g.aim.x
 var points=[]
 for obj in entries:
  var target=obj[0]
  var delta=target-player
  var d=delta.length()
  var a=angle_difference(angle,atan2(delta.x,-delta.z))
  if d<closest:
   closest=d
   near=obj
  if absf(a)<emphasis:
   emphasis=absf(a)
   selected=obj
  points.append([a,obj,d])
 var seen={}
 for point in points:
  var a=point[0]
  var obj=point[1]
  var d=point[2]
  var unit=clampf(a/1.164,-1.,1.)
  var active=selected==obj and absf(a)<.59
  var end=absf(unit)>.995
  var x=960.+unit*334.
  var y=top
  var key=roundi(x/27.)
  if seen.has(key):y+=27.*seen[key]
  seen[key]=seen.get(key,0)+1
  marker(Vector2(x,y),9.4 if active else 7.41,obj[2])
  if end:
   u.line(x+unit*13.,y-5.,x+unit*18.,y,Color(INK,.85),5.)
   u.line(x+unit*13.,y+5.,x+unit*18.,y,Color(INK,.85),5.)
   u.line(x+unit*13.,y-5.,x+unit*18.,y,obj[2],1.96)
   u.line(x+unit*13.,y+5.,x+unit*18.,y,obj[2],1.96)
  if active:
   var word=obj[1]+"    "+str(roundi(d))+" M"
   var vertical=obj[0].y-b.y
   if vertical>2.46 and d<47.:word+="    /    ABOVE"
   faint(word,x,top+39.,16,MILK,.94)
 if f.king and f.king.active and f.king.node.visible and f.king.point.distance_to(player)<66.:
  var ratio=float(f.king.hp)/f.king.max_hp
  u.line(822.,top+67.,1098.,top+67.,Color(DEEP,.71),6.)
  u.line(822.,top+67.,822.+276.*ratio,top+67.,RED,3.)
 var timed=g.elapsed<8. or g.hud_mode==2 or f.announce>.0 or h.ghost.showing
 if timed:
  var active=objective()
  var text="FIND THE PACK" if active.is_empty() else "HOME TOGETHER" if f.goal.visible else "BREAK THE CROWN"
  faint(text,u.left+74.,top+3.,17,MILK,1.,0)
  faint("TAB    MAP",u.left+74.,top+40.,15,MUTE,.84,0)
  faint(u.format_time(g.elapsed),u.right-74.,top+3.,19,MILK,.97,2)
  if h.ghost.showing:
   var tale=h.ghost
   var ahead=tale.split<.0
   var split=tale.split_age>.0
   var word="GHOST    "+u.format_time(tale.duration())
   if split:word="%.2f S    "%absf(tale.split)+("AHEAD" if ahead else "BEHIND")
   faint(word,u.left+74.,top+75.,16,TEAL if ahead or !split else GOLD,.96,0)
 var count=f.shrines.size()
 var right=u.right-74.
 for j in count:
  var at=right-10.-(count-1-j)*28.
  var y=top+(38. if timed else .0)
  marker(Vector2(at,y),7.,GOLD if j<h.found else MILK,j<h.found)
 if g.hud_mode==2:
  faint("%06d"%g.score,right,top+86.,24,GOLD,1.,2)
  if g.combo>0:faint("× %.1f"%g.mult(),right-166.,top+86.,18,MILK,1.,2)
func sight():
 var center=Vector2(960,540)
 var target=g.target
 var tint=GOLD if target!=null else MILK
 var scale=(1.+g.shot*1.63)
 u.draw_circle(center,4.1,Color(DEEP,.63))
 u.draw_circle(center,2.35,tint)
 if target!=null or g.confirmed>.02:
  var size=(10.72 if g.confirmed>0. else 14.4)*scale
  for j in 4:
   var dir=Vector2.RIGHT.rotated((.5+j)*PI*.5)
   var a=center+dir*size
   var z=center+dir*(size+6.73)
   u.draw_line(a,z,Color(DEEP,.53),4.1,true)
   u.draw_line(a,z,GOLD if g.confirmed>.02 else MILK,1.84,true)
  if target!=null and target.kind!="king" and target.max_hp>1 and g.hud_mode!=1:
   var gap=8.
   for n in target.max_hp:
    var p=center+Vector2((n-(target.max_hp-1)*.5)*gap,31.)
    u.draw_circle(p,3.2,Color(DEEP,.76))
    if n<target.hp:u.draw_circle(p,2.2,GOLD)
func pull_cue():
 var station=h.bells.selected
 if !station or b.rope:return
 var location=g.camera.unproject_position(station.point)-u.pad
 var d=b.position().distance_to(station.landing)
 var ring=clampf(1420./d,18.,154.)*.604+8.
 for j in 4:
  var phi=j*PI*.5
  u.draw_arc(location,ring,phi-.39,phi+.39,10,Color(DEEP,.64),5.21,true)
  u.draw_arc(location,ring,phi-.39,phi+.39,10,TEAL,2.1,true)
 if g.hud_mode!=1:
  var y=location.y-ring-18.
  if y<137.:y=location.y+ring+37.
  faint("E    PULL",location.x,y,20,TEAL,1.,1,2)
func hazard():
 var strength=0.
 var counter=.0
 for v in f.charges:
  var frac=clampf(v.pounce/v.window,.0,1.)
  var direction=v.point-b.position()
  var heading=angle_difference(g.aim.x,atan2(direction.x,-direction.z))
  var dir=Vector2.UP.rotated(heading)
  var pos=Vector2(960.,540.)+dir*109.
  var perp=dir.rotated(PI*.5)
  var width=6.+(1.-frac)*7.
  u.draw_polyline(PackedVector2Array([pos+perp*width,pos+dir*9.,pos-perp*width]),Color(DEEP,.647),6.,true)
  u.draw_polyline(PackedVector2Array([pos+perp*width,pos+dir*9.,pos-perp*width]),RED,3.3,true)
  var distance=v.lock.position.distance_to(b.position())
  if distance<3.05:strength=maxf(strength,1.-frac)
  if h.stage==2 and v.pounce<.27 and g.cooldown<=.0 and distance<9.4:
   counter=maxf(counter,1.-frac)
 if counter>.0:
  var spread=95.*(1.-counter)
  faint("RMB    DEFLECT",960.,694.,18,GOLD,1.)
  u.line(960.-spread,708.,960.+spread,708.,GOLD,4.)
  return true
 if strength>.34:
  var spread=95.*(1.-strength)
  faint("DODGE",960.,694.,18,MILK,.97)
  u.line(960.-spread,708.,960.+spread,708.,RED,4.)
  return true
 return false
func vitals():
 var x=u.left+71.
 var r=u.right-71.
 var y=u.bottom-65.
 var show=.98
 if g.hud_mode==0 and g.elapsed>6.:show=1.-.49*g.fluid
 faint("%03d"%roundi(g.speed*3.6),x,y,38,MILK,show,0,0)
 faint("KM/H",x+87.,y-2.,14,MILK,show,0)
 u.line(x,y+17.,x+144.,y+17.,Color(DEEP,.59),5.)
 u.line(x,y+17.,x+144.*.01*g.flow,y+17.,Color(GOLD,show),3.)
 for j in 4:marker(Vector2(x+8.+j*29.,y-58.),7.53,RED if h.health<=1 else MILK,j<h.health)
 if g.note_left>0.:
  faint(g.note,x+168.,y-3.,17,GOLD,minf(1.,g.note_left*5.),0,2)
 var q="Q    HOWL" if g.spirit>=100. else "F    FOCUS"
 var ready=g.cooldown<=.0
 if g.howl>.0:q="HOWLING"
 if g.in_focus:q="FOCUS"
 var value=g.spirit*.01 if g.howl<=0. else g.howl/3.
 faint(q,r,y,17,GOLD if g.spirit>=100. else MILK,show,2)
 u.line(r-143.,y+17.,r,y+17.,Color(DEEP,.53),5.)
 u.line(r-143.*value,y+17.,r,y+17.,Color(GOLD,show),3.)
 faint("RMB   DASH" if ready else "DASH    %.1f"%g.cooldown,r,y-47.,16,MILK if ready else MUTE,show,2)
func mentor():
 contact_in=-1.
 if b.rope or b.scramble:return ""
 if b.release_ready():return "RELEASE SLIDE    /    CARVE"
 # Predict contact along velocity and leave the rest of the view clear.
 if b.wall!=null:return "RELEASE    KICK OFF"
 if g.target!=null and g.target.kind in ["raven","king"]:return "LMB    CAST" if !g.firing else ""
 if g.target!=null and g.target.kind=="seal":return "LMB    BREAK THE SEAL"
 var at=b.position()
 for it in f.shrines:
  if it.visited:continue
  var delta=it.spot-at
  if delta.length()>12.:continue
  if delta.y>2.6:return "CLIMB TO THE ROOF"
  if !it.active:return "REACH YOUR PACKMATE"
  return "LMB    BREAK THE SEAL"
 if b.v.length()<2.:
  for it in h.map.near(b.p):
   if !it.enabled or !it.contains(it.local(b.p),1.34) or it.height(it.local(b.p))<b.y+.48:continue
   match it.kind:
    "shard":return "LMB    BREAK     /     RMB    DASH"
    "vault","rail":return "SPACE    VAULT"
    "lintel":return "SHIFT    SLIDE"
    "house","wall","bridge":
     if it.height(it.local(b.p))<b.y+5.54 and it.bottom<b.y+1.31:return "HOLD   SPACE    CLIMB"
    "cliff","tower":return "A   /   D    STRAFE" if b.hard_stop>.0 else ""
  if g.elapsed<3.5:return "WASD    MOVE"
  return ""
 if b.ground:
  var direction=b.v.normalized()
  var travel=clampf(b.v.length()*.89,5.,19.)
  if b.y>2.:
   for line in h.lines:
    var d=direction.dot(line.axis)
    if absf(d)<.55:continue
    var point=line.a if d>.0 else line.b
    var span=Vector2(point.x,point.z)-b.p
    if span.dot(direction)<.0 or span.dot(direction)>travel or absf(point.y-b.y)>1.6:continue
    if absf(direction.cross(span))<line.width*.61:
     contact_in=span.dot(direction)/maxf(1.,b.v.length())
     timing=.204
     return "HOLD   SPACE    ROOF GAP"
  var along=1.
  while along<travel:
   var next=b.p+direction*along
   var eta=along/maxf(2.,b.v.length())
   if h.map.ground_at(next)<-.1 and h.map.surface(next,b.y+.5)<b.y-6.:
    contact_in=eta
    timing=.213
    return "E    BELL PULL      /      SPACE    JUMP" if h.bells.selected else "SPACE    JUMP"
   for it in h.map.near(next):
    if !it.enabled or it.bottom>b.y+1.46:continue
    var local=it.local(next)
    if it.height(local)<b.y+.43 or !it.contains(local,.45):continue
    match it.kind:
     "vault","rail":
      contact_in=eta
      timing=.568
      return "SPACE    VAULT"
     "lintel":
      contact_in=eta
      timing=.58
      return "SHIFT    SLIDE" if !b.crouched else ""
     "house","wall":
      if it.height(local)<b.y+5.61 and along<12. and it.height(local)>b.y+1.24:
       var check=it.normal_and_depth(it.local(b.p+direction*(along-.83)),1.93)
       var normal=Vector2(check.x,check.y)
       if normal.dot(b.gaze)<-.71:
        contact_in=eta
        timing=.269
        return "HOLD   SPACE    CLIMB"
     "shard":return "LMB    BREAK ICE" if g.cooldown>.0 else "LMB    BREAK     /     RMB    DASH"
   along+=.91
  for block in h.map.near(b.p):
   if block.kind!="wall":continue
   var q=block.local(b.p)
   if absf(q.x)<block.extent.x+2.11 and absf(q.y)<block.extent.y and absf(direction.dot(block.axis))<.5:return "HOLD   SPACE    WALL RUN"
 if g.target!=null and g.target.kind=="ice":return "LMB    BREAK ICE"
 if f.goal.visible and f.home.distance_to(at)<22.:return "REACH THE GOLDEN GATE"
 if h.found>0 and b.ground and h.pivot_age>.47 and g.safety>.18:
  return "X    QUICK TURN"
 return ""
func map_layer(scale:float):
 # The town plan never moves. Triangulate each colored footprint once
 # and send one mesh for an entire map. Broken ice and actors stay live.
 if map_stamp!=h.get_instance_id():
  board.clear()
  maps.clear()
  map_stamp=h.get_instance_id()
  for span in h.map.shapes:
   if span.kind=="shard":board.append(span)
 if maps.has(scale):return maps[scale]
 var points=PackedVector2Array()
 var colors=PackedColorArray()
 var indices=PackedInt32Array()
 for span in h.map.shapes:
  if span.kind=="shard":continue
  var tint=Color("53677e")
  match span.kind:
   "house","wall","cliff","tower":tint=Color("8d9eaf")
   "ramp","bridge":tint=Color("f0c88a")
   "tree","rock":tint=Color("315062")
   "lintel","vault":tint=Color("b68563")
  var pt=span.center*scale
  var x=span.axis*maxf(span.extent.x*scale,1.4)
  var y=span.axis_z()*maxf(span.extent.y*scale,1.4)
  var base=points.size()
  points.append_array(PackedVector2Array([pt-x-y,pt+x-y,pt+x+y,pt-x+y]))
  for j in 4:colors.append(tint)
  indices.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_INDEX]=indices
 var layer=ArrayMesh.new()
 layer.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 maps[scale]=layer
 return layer
func draw_map(center,size,live=true):
 sync()
 var half=size*.5
 var scale=half/(h.map.radius+6.)
 var origin=center-Vector2.ONE*half
 u.box(origin.x-16.,origin.y-16.,size+32.,size+32.,Color("030f21ed"))
 u.box(origin.x,origin.y,size,size,Color("142a40"))
 for i in range(1,8):
  var x=origin.x+i*size/8.
  var y=origin.y+i*size/8.
  u.line(x,origin.y,x,origin.y+size,Color(MILK,.072))
  u.line(origin.x,y,origin.x+size,y,Color(MILK,.072))
 for pit in h.map.voids:
  u.draw_rect(Rect2(center+pit.position*scale,pit.size*scale),Color("060e20"))
 u.draw_mesh(map_layer(scale),null,Transform2D(.0,center))
 for span in board:
  if !span.enabled:continue
  var pt=center+span.center*scale
  var x=span.axis*maxf(span.extent.x*scale,1.4)
  var y=span.axis_z()*maxf(span.extent.y*scale,1.4)
  var points=PackedVector2Array([pt-x-y,pt+x-y,pt+x+y,pt-x+y])
  u.draw_colored_polygon(points,Color("b74f4f"))
 for line in h.lines:
  var a=center+Vector2(line.a.x,line.a.z)*scale
  var z=center+Vector2(line.b.x,line.b.z)*scale
  u.draw_dashed_line(a,z,Color(GOLD,.31 if line.cleared else .99),1.89,3.6,true,true)
 if h.ghost.showing:
  var path=h.ghost.route(center,scale)
  if path.size()>1:u.draw_polyline(path,Color(TEAL,.69),1.88,true)
  var at=center+h.ghost.location*scale
  u.draw_circle(at,7.5,Color(DEEP,.79))
  u.draw_arc(at,5.8,.0,TAU,21,TEAL,2.,true)
 for site in h.bells.sites:
  var p=center+Vector2(site.point.x,site.point.z)*scale
  u.draw_circle(p,5.2,Color(INK,.93))
  u.draw_arc(p,4.,.0,TAU,16,TEAL,1.9,true)
 for it in f.shrines:
  if it.visited:continue
  var where=center+Vector2(it.spot.x,it.spot.z)*scale
  marker(where,11.,RED if it.active else GOLD)
  faint(H.PLACE_NAMES[h.stage][it.index],where.x,where.y-18.,17,MILK,1.,1,0)
 var exit=center+Vector2(f.home.x,f.home.z)*scale
 marker(exit,12.,GOLD,f.goal.visible)
 faint("Gate",exit.x,exit.y+29.,16,GOLD,1.,1,0)
 for bird in f.birds:
  if bird.active and bird.node.visible:
   var pt=center+Vector2(bird.point.x,bird.point.z)*scale
   u.draw_circle(pt,6. if bird.king else 3.,RED)
 var here=center+b.p*scale
 var dir=Vector2(sin(g.aim.x),-cos(g.aim.x))
 var across=dir.rotated(PI*.5)
 u.draw_circle(here,13.,Color(DEEP,.81))
 u.draw_colored_polygon(PackedVector2Array([here+dir*16.,here-dir*9.+across*10.,here-dir*4.,here-dir*9.-across*10.]),TEAL)
 if !live and g.frames.stats and !g.frames.peak_info.is_empty():
  var peak=center+g.frames.peak_position*scale
  u.draw_arc(peak,18.,.0,TAU,40,DEEP,5.,true)
  u.draw_arc(peak,18.,.0,TAU,40,GOLD,2.3,true)
  faint("GOLD RING    /    SLOWEST FRAME",center.x,origin.y+size+53.,16,GOLD)
 if live:
  faint(H.NAMES[h.stage].to_upper(),center.x,origin.y-45.,25,MILK)
  var key="RED    SEALS      /      GOLD    RAMPS      /      ARROW    YOU"
  if h.stage>0:key+="      /      BLUE    BELLS"
  faint(key,center.x,origin.y+size+57.,16,MILK)
func hud():
 sync()
 if g.rear:return
 if Input.is_key_pressed(KEY_TAB):
  draw_map(Vector2(960,540),794.)
  return
 sight()
 pull_cue()
 var warning=hazard()
 if g.hud_mode==1:return
 compass()
 vitals()
 if warning:return
 if action_time<=g.clock or advice>g.elapsed:
  label=mentor()
  action_time=g.clock+.054
  advice=g.elapsed
 if !label.is_empty():
  var now=b.ground and (contact_in<.0 or contact_in<timing)
  faint(label,960,797,21,GOLD if now else MILK,.98)
  if contact_in>=.0:
   var extent=74.*clampf(contact_in/.89,.0,1.)
   u.line(886.,815.,1034.,815.,Color(DEEP,.65),3.6)
   u.line(960.-extent,815.,960.+extent,815.,GOLD if now else MILK,2.41)
   u.jewel(960.,815.,4.,GOLD if now else MILK)
 elif h.found==0 and g.elapsed>5.1 and g.elapsed<10.7:faint("FOLLOW A RED BEACON    /    TAB FOR MAP",960.,834.,17,MILK,.89)
