extends Control
const C=preload("res://src/course.gd")
const SERIF=preload("res://art/Peak.ttf")
const FONT=preload("res://art/Trail.ttf")
const GOLD=Color("ffda94")
const TEAL=Color("87efff")
const MILK=Color("f8f8f4")
const MUTE=Color("c4d3e3")
const RED=Color("ff837b")
const DEEP=Color("091528")
const INK=Color("061225d0")
const HAIR=Color("d2e8ff4a")
const District=preload("res://src/hunt/layouts.gd")
var town
var show_hunt=false
var game
var focus=0
var buttons=[]
var left=0.
var right=1920.
var top=0.
var bottom=1080.
var veil
var grad
var src="menu"
var styles={}
var pad=Vector2.ZERO
var sz=Vector2(1920,1080)
func _ready():
 town=preload("res://src/hunt/interface.gd").new(self)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 veil=GradientTexture2D.new()
 var g=Gradient.new()
 g.colors=PackedColorArray([Color("031129f5"),Color("06152cd9"),Color("08193500")])
 g.offsets=PackedFloat32Array([0.,.36,1.])
 veil.gradient=g
 veil.width=512
 grad=GradientTexture2D.new()
 var v=Gradient.new()
 v.colors=PackedColorArray([Color("031127c9"),Color("03112700")])
 grad.gradient=v
 grad.fill_to=Vector2(0.,1.)
 grad.height=256
func box(x,y,w,h,col):draw_rect(Rect2(x,y,w,h),col)
func line(x,y,u,v,col=HAIR,thick=1.):
 draw_line(Vector2(x,y),Vector2(u,v),col,thick,true)
func jewel(x,y,r,color=GOLD,fill=true):
 var p=PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y),Vector2(x,y-r)])
 if fill:draw_colored_polygon(p,color)
 else:draw_polyline(p,color,1.8,true)
func text(t,x,y,px=23,col=MILK,align=0,font=FONT,tracking=0,shadow=false):
 t=str(t)
 if tracking>0:
  var id=tracking*10+int(font==SERIF)
  if !styles.has(id):
   var fv=FontVariation.new()
   fv.base_font=font
   fv.spacing_glyph=tracking
   styles[id]=fv
  font=styles[id]
 var width=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 if align==1:x-=width*.5
 if align==2:x-=width
 var p=Vector2(round(x),round(y))
 if shadow:draw_string_outline(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color(INK,.751*col.a))
 draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)
func face(t,x,y,px=32,col=MILK,align=0):text(t,x,y,px,col,align,SERIF,2)
func cap(t,x,y,col=MILK,align=0,px=17,space=3):text(t,x,y,px,col,align,FONT,space)
func button(action,label,x,y,w=492,h=69,detail="",enabled=true):
 var rect=Rect2(x,y,w,h)
 var sel=enabled and buttons.size()==focus
 if enabled:buttons.append([rect,action])
 if sel:
  box(x,y+3,w,h-6,Color("ffc86c21"))
  box(x,y+4,3,h-8,GOLD)
  jewel(x+27,y+h*.5,7,GOLD)
 else:jewel(x+27,y+h*.5,5,HAIR,false)
 line(x,y+h,w+x,y+h,HAIR)
 text(label,x+56,y+h*.5+8,23,GOLD if sel else MILK if enabled else Color("a7b6c982"),0,FONT,1)
 if detail!="":text(detail,x+w-20,y+h*.5+7,18,GOLD if sel else MUTE,2,FONT,1)
func emblem(x,y,k):
 for side in [-1,1]:
  var path=PackedVector2Array()
  for p in [Vector2(0,28),Vector2(30,-7),Vector2(34,-32),Vector2(10,-17),Vector2(0,-20)]:path.append(Vector2(x+side*p.x*k,y+p.y*k))
  draw_polyline(path,GOLD,2.45*k,true)
  line(x+side*24*k,y-10*k,x+side*3*k,y+22*k,GOLD,2.*k)
  line(x+side*5*k,y+1*k,x+side*14*k,y-4*k,GOLD,3.*k)
 jewel(x,y-35*k,k*5,GOLD)
func _draw():
 buttons=[]
 self_modulate.a=1.-smoothstep(.0,.62,game.arrival)
 sz=get_viewport_rect().size
 pad=(sz-Vector2(1920.,1080.))*.5
 left=-pad.x
 right=1920+pad.x
 top=-pad.y
 bottom=1080+pad.y
 draw_set_transform(pad)
 if game.warmup:
  # Cache common glyphs before the first cast, hit and score popup.
  if game.warmup.remaining==3:
   for px in [16,17,18,19,20,21,22,23,24,26,30,39,51]:
    text("ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789 . / + - %",5,300,px)
   if game.hunt:
    town.briefing()
    town.draw_map(Vector2(960.,540.),794.)
   else:briefing()
  box(left,top,sz.x,sz.y,DEEP)
  emblem(960,480,1.6)
  face(District.NAMES[game.stage] if game.hunt else "Free run" if game.endless else C.TITLES[game.stage],960,616,54,MILK,1)
  cap("PREPARING THE COURSE",960,684,GOLD,1)
  return
 match game.state:
  "menu":menu()
  "intro":game.intro.overlay(self)
  "levels","pause","guide","options","lost","won":
   if game.hunt and game.state in ["lost","won"]:town.results()
   else:panel()
  "run":
   if game.hunt:town.hud()
   else:hud()
  "ready":
   if game.hunt:town.briefing()
   else:briefing()
  "load":
   box(left,top,sz.x,sz.y,DEEP)
   emblem(960,480,1.6)
   face(District.NAMES[game.loading-6] if game.loading>=6 else "Free run" if game.loading==5 else C.TITLES[game.loading] if game.loading>=0 else "Whiteout",960,616,54,MILK,1)
   cap("LOADING",960,684,GOLD,1)
 var f=game.frames
 if f.stats or f.notice_age>.0:
  var msg=f.notice
  if f.stats:
   msg="%d FPS   /   %d ms peak   /   %s   %d%%"%[f.fps,f.worst,f.label(),roundi(f.scale*100.)]
  var history=""
  if f.stats and f.run_peak and game.stage>=0 and game.state in ["run","pause","lost","won"]:
   history="Run peak %d ms   /   %d %s ≥ 50 ms"%[f.run_peak,f.long_frames,"frame" if f.long_frames==1 else "frames"]
  var device=""
  var location=""
  if f.stats and game.state=="pause":
   var title=District.NAMES[game.stage] if game.hunt else "Free run" if game.endless else C.TITLES[game.stage]
   var renderer="WebGL 2" if game.web else "Forward+" if game.native_renderer else "OpenGL"
   var pixels=game.get_window().size
   device="%s   /   %s   /   %d × %d"%[title,renderer,pixels.x,pixels.y]
   if !f.peak_info.is_empty():location="Peak at "+f.peak_info
  var w=FONT.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
  var height=45.
  for row in [history,device,location]:
   if row.is_empty():continue
   height+=26.
   w=maxf(w,FONT.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)
  w+=38.
  var x=right-w-33.
  var y=top+190. if game.state=="run" else top+32.
  box(x,y,w,height,INK)
  text(msg,x+19,y+29,19,MILK)
  for row in [history,device,location]:
   if row.is_empty():continue
   y+=26.
   text(row,x+19,y+29,17,GOLD if row==location else MUTE)
func shade(end):
 draw_texture_rect(veil,Rect2(left,top,end-left,sz.y),false)
func menu():
 shade(1170)
 var x=132
 emblem(x+47,225,1.31)
 line(x+124,220,x+553,220,Color(GOLD,.52))
 jewel(x+565,220,4,GOLD)
 text("WHITEOUT",x-5,376,106,MILK,0,SERIF,4)
 cap("R U N   W I T H   T H E   P A C K",x+4,428,GOLD,0,19,2)
 var n=game.next_trail()
 var index=game.hunt_choice
 button("play","Avalanche Chase",x,476,548,66,C.ROMAN[n]+"    "+C.TITLES[n])
 button("hunt"+str(index),"Pack Hunt",x,542,548,66,District.NAMES[index])
 var clean=game.prefs.get_value("wild","clean",0)
 button("free","Free run",x,608,548,66,("%.2f km clean"%(clean*.001)) if clean else "Endless")
 button("levels","Choose level",x,674,548,66,"5 trails   /   3 districts")
 button("guide","How to play",x,740,548,66)
 button("options","Settings",x,806,548,66)
 button("intro","Replay intro" if game.intro_seen() else "Watch intro",x,872,548,66,C.TITLES[n])
 if !game.web:button("quit","Quit",x,938,548,66)
func panel():
 var mode=game.state
 shade(1600)
 box(left,top,sz.x,sz.y,Color("06152742"))
 var x=145.
 var h={"guide":"Field guide","options":"Settings","levels":"Choose level","pause":"Paused","won":"Trail clear","lost":"Whiteout"}[mode]
 if mode=="won" and game.stage==4:h="Winter broken"
 cap("W H I T E O U T     /     "+("THE PACK" if game.stage==-1 else District.NAMES[game.stage].to_upper() if game.hunt else "FREE RUN" if game.endless else C.TITLES[game.stage].to_upper()),x,150,GOLD)
 face(h,x-4,254,73)
 line(x,299,x+810,299,Color(GOLD,.55))
 if mode=="guide":
  var rows=[
   ["W   /   S","Sprint or brake. The avalanche keeps coming."],
   ["MOUSE   /   A D","Turn or carve across the slope. Hold Alt to look freely."],
   ["SPACE","Tap to hop, hold to leap. Jump twice from trail III."],
   ["SHIFT   /   CTRL","Slide, dive or catch a landing. Leap out of a short slide."],
   ["LMB","Hold to cast wind. Aim at ravens or red-fissured ice."],
   ["RMB   /   E","Dash through blue ice curtains from trail II."],
   ["HOLD SPACE","Glide on IV and V. Dive to leave a glide or ridge leap."],
   ["F   /   Q","Hold F to slow time. Q spends a full meter on a protected sprint."],
   ["R   /   SHIFT + R","Retry from the last checkpoint or restart the trail."],
   ["C   /   H   /   ESC","Look back, cycle the HUD or pause. F11 toggles fullscreen."]]
  if show_hunt:
   rows=[
    ["WASD   /   MOUSE","Run, strafe and look freely. Find every red beacon in any order."],
    ["LMB","Break red ice and interrupt ravens. Reach the freed wolves."],
    ["SPACE","Tap to jump or vault. Hold to climb or run along a wall."],
    ["SHIFT   /   CTRL","Slide for double damage. Release after a turn to gain speed."],
    ["RMB","Dash to smash ice. In the Keep, dash on impact to deflect a strike."],
    ["E","Aim at blue bells to pull across gaps in districts II and III."],
    ["F   /   Q","Hold F to focus. Spend a full spirit meter with Q to howl."],
    ["TAB   /   H","Hold Tab to see the district map. H cycles the display."],
    ["R   /   SHIFT + R","Retry from the last rescue or restart the district."],
    ["X   /   C   /   ESC","Quick turn, look back or pause. F11 toggles fullscreen."]]
  for j in rows.size():
   var row_y=351+j*(44 if show_hunt else 47)
   text(rows[j][0],x,row_y,19,GOLD,0,FONT,1)
   text(rows[j][1],x+228,row_y,21)
  if show_hunt:
   text("Every rescue is a checkpoint. Bring the pack to the central golden gate.",x,832,22,TEAL)
   text("Finish without retries or Assist. Press G to race your best time.",x,872,21,MUTE)
  else:
   text("Follow tracks to a drift. Hold Space beside a gold seam to wall-run.",x,845,21,TEAL)
   text("Leap high or slide low at forks. Leap on landing for a faster rebound.",x,880,21,TEAL)
  button("back","Back",x,910,310)
  button("flip","Avalanche controls" if show_hunt else "Pack Hunt controls",x+340,910,482)
 elif mode=="levels" and show_hunt:
  cap("PACK HUNT    /    OPEN DISTRICTS",x,364,GOLD)
  for j in 3:
   var record=game.prefs.get_value("hunt_scores",str(j),0)
   var best=game.prefs.get_value("hunt_times",str(j),0.)
   var detail="%s     %d pts"%[format_time(best),record] if record else (District.REGION[j] if j<=game.hunt_open else "LOCKED")
   button("hunt"+str(j),C.ROMAN[j]+"     "+District.NAMES[j],x,410+100*j,810,100,detail,j<=game.hunt_open)
   if record:
    for star in 3:jewel(x+394+star*20,460+j*100,6,GOLD,star<game.prefs.get_value("hunt_stars",str(j),0))
  text("Rescue the pack and reach the gate to open the next district.",x,787,22,MUTE)
  button("back","Back",x,838,315,73)
  button("flip","Avalanche trails",x+341,838,469,73,"I – V")
 elif mode=="levels":
  for j in 5:
   var record=game.prefs.get_value("score",str(j),0)
   var best=game.prefs.get_value("time",str(j),0.)
   var detail="%s     %d pts"%[format_time(best),record] if record else (C.SKILL[j] if j<=game.unlocked else "LOCKED")
   button("map"+str(j),C.ROMAN[j]+"     "+C.TITLES[j],x,336+90*j,810,90,detail,j<=game.unlocked)
   if record:
    for star in 3:jewel(x+427+star*20,381+j*90,6,GOLD,star<game.prefs.get_value("stars",str(j),0))
  button("back","Back",x,838,315,73)
  button("flip","Pack Hunt districts",x+341,838,469,73,"I – III")
 elif mode=="options":
  var rows=[
   ["Graphics",game.frames.label()],
   ["Camera motion",["Minimal","Reduced","Full"][roundi(game.motion*2)]],
   ["Mouse sensitivity","%d%%"%roundi(game.sensitivity*100.)],
   ["Master volume","%d%%"%roundi(game.sound.master*100.)],
   ["Music volume","%d%%"%roundi(game.sound.music*100.)],
   ["Assist","On" if game.assist else "Off"],
   ["Display","Windowed" if get_window().mode==Window.MODE_WINDOWED else "Fullscreen"],
   ["In-run display",["Adaptive","Clear","Full"][game.hud_mode]],
   ["Chase steering","Turn and aim" if game.head_steering else "Aim only"]]
  for j in rows.size():
   button("opt_"+str(j),rows[j][0],x,311+j*59,806,59,"<    "+rows[j][1]+"    >")
  text("P    Performance mode        V    Frame rate" if focus!=5 else "Assist helps aim and softens hits. One star maximum.",x,882,20,MUTE)
  button("back","Back",x,900,316)
 elif mode=="pause":
  cap("%.2f KM    /    %s    /    %d PTS"%[game.usage_distance()*.001,format_time(game.elapsed),game.score],x,371,MUTE)
  var rows=[["resume","Resume"],["retry","Retry checkpoint"],["restart","Restart trail"],["options","Settings"],["guide","How to play"],["home","Main menu"]]
  if game.hunt:
   rows[2][1]="Restart hunt"
   town.draw_map(Vector2(1331.,549.),610.,false)
   var left_count=game.hunt.found
   var count=game.hunt.fight.shrines.size()
   text("%d of %d rescued     /     Three stars under %d s"%[left_count,count,District.PAR[game.stage]],x,961.,21,GOLD)
  if game.endless:
   rows.remove_at(1)
   rows[1][1]="Start fresh"
   var record=maxi(game.best_clean,game.prefs.get_value("wild","clean",0))
   text("Clean distance    %d m       /       Best    %d m"%[game.clean_meters,record],x,876,22,GOLD)
   var best_steps=maxi(game.landings,game.prefs.get_value("wild","steps",0))
   text("Sky Steps     /     Best    %d of %d landings"%[best_steps,C.Wild.STEPS.size()],x,921,21,MUTE)
  for j in rows.size():button(rows[j][0],rows[j][1],x,438+j*78,575,78)
 elif mode=="lost":
  text(game.lost_reason,x,390,35,GOLD)
  text("%d m travelled     /     %s     /     %d pts"%[game.s,format_time(game.elapsed),game.score],x,460,24)
  text("Hold fire on the crowned raven during the final stretch." if game.crown>0 and game.s>=game.course.distance else "When your meter fills, howl with Q for three seconds of protection.",x,521,22,MUTE)
  button("retry","Retry checkpoint",x,625,587,79,"%d m"%game.checkpoint)
  button("restart","Restart trail",x,704,587,79)
  button("options","Settings",x,783,587,79)
  button("home","Main menu",x,862,587,79)
 elif mode=="won":
  for j in 3:jewel(x+21+j*54,379,17,GOLD,j<game.stars)
  text("%d PTS"%game.score,x+210,395,45)
  if game.best:cap("PERSONAL BEST",x+535,390,TEAL)
  text("%s     /     %d km/h peak     /     %d shattered     /     %d retries"%[format_time(game.elapsed),game.speed_peak*3.6,game.kills,game.attempts],x,482,22)
  text("Assist limits this run to one star." if game.assisted else "No retries earns two stars. Also average over 122.4 km/h for three.",x,541,21,MUTE)
  if game.stage<4:button("next","Next trail",x,628,656,84,C.TITLES[game.stage+1])
  else:button("levels","Choose trail",x,628,656,84,"ALL TRAILS OPEN")
  button("restart","Race again",x,712,656,84)
  button("home","Main menu",x,796,656,84)
func format_time(t):return "%02d:%02d.%02d"%[int(t/60),int(t)%60,int(t*100.)%100]
func briefing():
 var g=game
 var i=g.stage
 bottom_fade(491)
 var x=left+103.
 var b=bottom-104.
 cap("FREE RUN     /     ALL MOVES" if g.endless else "TRAIL    "+C.ROMAN[i]+"     /     "+C.SKILL[i],x,b-251,GOLD,0,17,4)
 face(C.Wild.ENTRIES[g.entry][1] if g.endless else C.TITLES[i],x-3,b-155,67)
 text(C.Wild.ENTRIES[g.entry][2] if g.endless else C.LESSON[i],x,b-103,24)
 if g.endless:
  var selector=right-104.
  cap("START    %02d   /   %02d"%[g.entry+1,C.Wild.ENTRIES.size()],selector,b-250,GOLD,2,17,3)
  text("Arrow keys or scroll to change start",selector,b-161,20,MILK,2)
  for slot in C.Wild.ENTRIES.size():
   jewel(selector-5.-(C.Wild.ENTRIES.size()-1-slot)*34.,b-211.,6.,GOLD if slot==g.entry else MILK,slot==g.entry)
 var hints=[
  ["Space   Hold to leap","Mouse   Turn","A D   Carve","Shift   Slide","LMB   Fire"],
  ["RMB   Dash","F   Focus","Q   Howl"],
  ["Space twice   Double leap","RMB   Air dash","Shift   Dive"],
  ["Hold Space   Glide","Shift   Dive","Shift on landing   Carry speed"],
  ["LMB   Fire on the raven","F   Focus","Q   Howl"]]
 if g.endless:hints[i]=["A D   Carve","Space   Jump","Tap again   Double leap","Hold   Glide","Shift   Dive","RMB   Dash"]
 var offset=x
 for action in hints[i]:
  text(action,offset,b,21,MILK,0,FONT,1)
  offset+=FONT.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+68.
 var pulse=.72+.28*sin(g.clock*2.9)
 cap("HOLD   W   TO RUN",right-104,b-14,Color(GOLD,.79+.21*pulse),2,24,4)
 line(right-418,b+9,right-103,b+9,Color(GOLD,.43),1.3)
 line(right-418,b+9,right-418+315.*pulse,b+9,GOLD,2.4)
 cap("ESC    PAUSE",right-104,b-84,Color(MILK,.77),2,15,2)
func bottom_fade(h):
 draw_set_transform(pad+Vector2(0,bottom),0,Vector2(1,-1))
 draw_texture_rect(grad,Rect2(left,0,sz.x,h),false)
 draw_set_transform(pad)
func whisper(t,x,y,px,c,opacity=1.,align=1,tracking=2):
 if opacity<=.02:return
 text(t,x,y,px,Color(c,opacity),align,FONT,tracking,true)
func hud():
 var g=game
 var b=bottom-67
 var l=left+72
 var r=right-72
 var wide=g.hud_mode==2
 var clean=g.hud_mode==1
 var alpha=1.
 if g.rear:alpha*=.54
 var show=alpha
 if !wide:show*=1.-.81*smoothstep(.33,.82,g.fluid)
 if g.in_focus:show=maxf(show,.61)
 if g.danger>.27:show=maxf(show,.91)
 var full=g.spirit>=100.
 var meter=minf(1.,g.spirit*.01 if g.howl<=0 else g.howl/3.)
 var danger=g.danger>.22
 if !clean and show>.025:
  if wide:
   draw_texture_rect(grad,Rect2(left,top,sz.x,137),false)
   bottom_fade(165)
   var t=top+69
   var name=C.Wild.region(g.s).to_upper() if g.endless else C.ROMAN[g.stage]+"   /   "+C.TITLES[g.stage].to_upper()
   whisper(name,l,t,17,GOLD,show,0)
   whisper(format_time(g.elapsed),l+309,t,19,MILK,show,0)
   whisper("%06d"%g.score,r,t,25,MILK,show,2)
   if g.combo>0:whisper("× %.1f"%g.mult(),r-159,t,18,GOLD,show,2)
   var d=g.course.distance
   var ratio=clampf(g.s/d,0.,1.)
   line(702,t-7,1218,t-7,Color(MILK,.43*show),2.)
   line(702,t-7,702+516*ratio,t-7,Color(GOLD,show),2.)
   for check in g.course.checks:jewel(702+516.*check/d,t-7,4,Color(GOLD if check<=g.s else MUTE,show))
   jewel(702+516*ratio,t-7,6,Color(MILK,show))
  # Speed and breath are deliberately quiet. The instruments fade during
  # an uninterrupted run, and return when the player needs them.
  whisper("%03d"%roundi(g.speed*3.6),l,b,39,MILK,show,0,0)
  whisper("KM/H",l+85,b-1,14,MILK,show,0,2)
  if g.endless:
   whisper("CLEAN    %d M"%floori(g.clean_meters),l,b-56,16,GOLD,show,0,2)
   if wide:whisper("%.2f KM"%[g.usage_distance()*.001],l+242,b-56,16,MILK,show,0,2)
  elif wide or danger:whisper("AVALANCHE    %d M"%roundi(g.gap),l,b-56,16,RED if danger else MILK,show,0,2)
  var along=clampf(g.flow*.01,0.,1.)
  line(l,b+16,l+146,b+16,Color(MILK,show*.36),2.)
  line(l,b+16,l+146*along,b+16,Color(GOLD,show),3.)
  if wide or g.spirit>2.:
   var name="Q   HOWL" if full else "F   FOCUS"
   if g.howl>0.:name="HOWLING"
   if g.in_focus:name="FOCUS"
   whisper(name,r,b,17,GOLD if full else MILK,show,2)
   line(r-146,b+16,r,b+16,Color(MILK,show*.36),2.)
   line(r-146*meter,b+16,r,b+16,Color(GOLD,show),3.)
  if g.tier>0 and (wide or g.cooldown>0.):
   whisper("RMB    DASH" if g.cooldown<=0 else "DASH    %.1f"%g.cooldown,r,b-43,16,MILK,show,2)
 if g.rear:return
 if !clean and alpha>.1:
  if g.endless and g.s>=C.Wild.ENTRIES[1][0] and g.s<4480.:
   var fade=smoothstep(3824.,3860.,g.s)*(1.-smoothstep(4440.,4480.,g.s))
   var y=top+(121 if wide else 74)
   var count=C.Wild.STEPS.size()
   for i in count:
    var landed=(g.step_mask&(1<<i))!=0
    var x=960.+(i-(count-1)*.5)*28.
    var pulse=g.step_pulse if landed and g.s<C.Wild.STEPS[i][0]+106 else .0
    jewel(x,y,7.+pulse*5.,Color(INK,.6*fade))
    jewel(x,y,4.5+pulse*5.,Color(GOLD if landed else MILK,fade),landed)
  if g.note_left>.0:
   var rise=smoothstep(.0,.24,g.note_left)
   whisper(g.note,l+177.,b-1+(1.-rise)*7.,17,GOLD,minf(alpha,rise),0,3)
  elif g.speed<15. and g.elapsed>.92:whisper("HOLD W TO SPRINT",960,b-16,18,MILK)
  elif full and !wide and show<.3 and fmod(g.elapsed,9.)<1.56:
   whisper("Q    HOWL",r,b,17,GOLD,.77,2)
  if g.stage==4 and g.crown>0 and g.relics.boss.visible:
   whisper("THE   STORM   CROWN",960,top+(112 if wide else 69),16,MILK,alpha)
   var u=top+(131 if wide else 89)
   line(798,u,1122,u,Color(INK,.51),4.)
   line(798,u,798+324.*g.crown/36.,u,RED,3.)
   for v in [906.,1014.]:line(v,u-4,v,u+4,INK,3.)
 if g.attacking>.01:
  var pos=g.camera.unproject_position(g.course.at(g.s+5.1,g.lock_lane,.21))-pad
  var center=clampf(pos.x,left+161.,right-161.)
  var amount=clampf(g.attacking/.86,0.,1.)
  var y=clampf(pos.y,672.,791.)
  line(center-103*amount,y,center+103*amount,y,Color(RED,.89),4.)
  if !clean:whisper("DODGE",center,y-20,17,MILK)
 var it=g.next_hazard
 var aim_now=it!=null and it.type in ["eye","wall"] and it.s-g.s<82.
 var sight=(g.firing or aim_now or g.in_focus or g.target!=null or g.confirmed>0. or wide)
 if sight and !g.ridge_air and alpha>.21:
  var p=g.reticle()-pad
  var tint=GOLD if g.target!=null else MILK
  draw_circle(p,3.67,Color(INK,.51))
  draw_circle(p,2.31,tint)
  if g.target!=null or g.confirmed>.0:
   var radius=8.+g.shot*19.
   for j in 4:
    var v=Vector2.RIGHT.rotated(PI*.5*j+PI*.25)
    var col=GOLD if g.confirmed>0 else MILK
    draw_line(p+v*radius,p+v*(radius+6.),Color(INK,.43),3.,true)
    draw_line(p+v*radius,p+v*(radius+6.),col,1.65,true)
 if clean or alpha<.22:return
 var wall=g.course.wall_at(g.s)
 if g.wall_side!=0:
  whisper("RELEASE    TO KICK OFF",960,822,18,MILK)
 elif wall!=0 and g.x*wall>3.66 and g.ground and (it==null or it.type in ["rock","log","gate","gap"]) and g.wall_hold==0.:
  whisper("HOLD   SPACE    WALL RUN",960+wall*208,804,18,GOLD)
 elif g.shelf_touch and g.ground:
  whisper("SPACE    KICK OFF",960,822,19,GOLD)
 elif !g.ground and g.course.pit(g.s)!=null:
  if g.endless and g.s>=3800. and !g.climbing_out and g.course.pit(g.s)[1]<31.:
   if g.glide:whisper("SHIFT    DIVE TO LAND",960,827,18,MILK)
   return
  var info="SPACE   AGAIN" if g.jumps<2 else "HOLD   SPACE   TO GLIDE" if g.tier>=3 else "RMB   DASH"
  if g.glide:info="SHIFT    DIVE"
  if g.climbing_out:return
  if g.tier<2:
   if g.jumps==0:info="SPACE    JUMP"
   elif g.y<g.course.elevation(g.s):info="HOLD    SPACE"
   else:return
  whisper(info,960,827,18,MILK)
 elif it!=null and !g.launched and !g.ridge_air:
  var dist=it.s-g.s
  var eta=dist/maxf(10.,g.speed)
  var labels={"split":"CHOOSE A LINE","arch":"SHIFT    SLIDE","log":"SPACE    LEAP","rock":"A    /    D     CUT","gate":"CARVE","eye":"LMB    FIRE","wall":"HOLD   LMB","rift":"RMB    DASH","gap":"SPACE    LEAP","drop":"SPACE    LEAP     /     SHIFT    DESCEND"}
  var hint=labels[it.type]
  if it.type=="gate":hint="D    RIGHT" if it.arg>0 else "A    LEFT"
  if it.type=="gap":
   if !g.ground and g.jumps>0 and g.tier<2:return
   hint="HOLD   SPACE    LONG JUMP" if g.tier<2 else "SPACE    LEAP"
   if dist<13. and !g.ground and g.tier>=2:hint="SPACE    AGAIN"
   if g.endless and it.s>=3800.:
    hint="TAP   SPACE" if it.arg<31. else "HOLD   SPACE    GLIDE"
    if !g.ground and dist>12.:return
    if !g.ground and g.vy>1.:return
    if !g.ground and g.jumps==1:hint="SPACE    AGAIN"
  var lead=1.56 if g.stage<2 or wide else 1.33
  if it.type=="gap":lead=1.71
  if it.type=="split":
   lead=2.19
   if g.branch==0:
    hint="A   LEAP       /       D   SLIDE" if it.arg<0 else "A   SLIDE       /       D   LEAP"
   elif g.branch==int(it.arg):
    if !g.ground:return
    hint="SPACE    LEAP"
   else:
    if g.slide>.46:return
    hint="SHIFT    SLIDE"
  if it.type=="rock" and absf(g.x-it.arg)>3.15:return
  if it.type=="gate" and absf(g.x-it.arg)<1.44:return
  if it.type=="log" and !g.ground:return
  if it.type=="arch" and g.slide>.46:return
  if it.type=="rift" and g.dash>.05:return
  if eta<lead or aim_now:
   var when=.265 if it.type=="rift" else .243 if it.type in ["gap","drop"] else .298 if it.type in ["log","split"] else .47
   var now=eta<when or aim_now
   var opacity=alpha*(1.-smoothstep(lead-.28,lead,eta)) if !aim_now else alpha
   opacity*=smoothstep(.0,.106,eta)
   var u=960.
   var loc=it.node.position
   if it.type=="split":loc=g.course.at(it.s,g.branch*9.62)
   if !g.camera.is_position_behind(loc):
    var view=g.camera.unproject_position(loc)-pad
    u=clampf(960.+(view.x-960.)*.48,532.,1388.)
   var y=790.-(1.-opacity)*9.
   var tint=GOLD if now else MILK
   whisper(hint,u,y,20,tint,opacity,1,2)
   if !aim_now:
    var w=83.*clampf(eta/lead,0.,1.)
    line(u-w,y+13,u+w,y+13,Color(tint,.91*opacity),2.)
func hover(point):
 for j in buttons.size():
  if buttons[j][0].has_point(point-pad):
   if j!=focus:game.sound.play("tick",.12)
   focus=j
   return
func click(point):
 for j in buttons.size():
  var r=buttons[j][0]
  if r.has_point(point-pad):
   focus=j
   select(buttons[j][1],-1 if point.x-pad.x<r.end.x-155 and point.x-pad.x>r.end.x-325 else 1)
   return
func key(code):
 if buttons.is_empty():return
 if code in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
  focus=posmod(focus+(-1 if code in [KEY_UP,KEY_W] else 1),buttons.size())
  game.sound.play("tick",.17)
 elif code in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:select(buttons[focus][1])
 elif code in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D] and buttons[focus][1].begins_with("opt_"):select(buttons[focus][1],-1 if code in [KEY_LEFT,KEY_A] else 1)
 elif code==KEY_R and game.state in ["lost","pause"]:select("restart" if game.endless else "retry")
func back():
 match game.state:
  "guide","options","levels":game.switch(src)
  "pause":game.switch(game.return_to)
  "lost","won":game.prepare(-1)
func select(act,dir=1):
 var g=game
 g.sound.play("tick",.34)
 if act.begins_with("hunt"):g.prepare(6+int(act[-1]))
 elif act.begins_with("map"):g.prepare_chase(int(act[-1]))
 elif act.begins_with("opt_"):
  match int(act[-1]):
   0:
    g.choose_graphics(g.quality+dir)
   1:g.motion=posmod(roundi(g.motion*2)+dir,3)*.5
   2:g.sensitivity=.3+posmod(roundi(g.sensitivity*10.)-3+dir,19)*.1
   3:g.sound.master=posmod(roundi(g.sound.master*10)+dir,11)*.1
   4:g.sound.music=posmod(roundi(g.sound.music*10)+dir,11)*.1
   5:g.assist=!g.assist
   6:g.toggle_full()
   7:g.hud_mode=posmod(g.hud_mode+dir,3)
   8:g.head_steering=!g.head_steering
  g.save_game()
 else:
  match act:
   "free":g.prepare(5)
   "play","intro":g.prepare_chase(g.next_trail(),act=="intro")
   "levels","options","guide":
    src=g.state
    show_hunt=g.hunt!=null
    g.switch(act)
   "flip":
    show_hunt=!show_hunt
    g.switch(g.state)
   "quit":g.shutdown()
   "home":g.prepare(-1)
   "back","resume":back()
   "restart":g.restart()
   "retry":
    if g.state=="pause":g.attempts+=1
    g.retry()
   "next":g.prepare(g.stage+1)
