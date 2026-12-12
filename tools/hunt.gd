extends RefCounted
func run(g):
 var tree=g.get_tree()
 var stage=int(g.test[1])
 var start=Time.get_ticks_msec()
 g.load_level(6+stage)
 var h=g.hunt
 print("HUNT ",stage,"  shapes ",h.map.shapes.size(),"  load ms ",Time.get_ticks_msec()-start)
 if g.test.has("huntcheck"):
  var pilot=load("res://tools/pursuit.gd").new(g,int(g.test.has("reverse")))
  var success=await pilot.trial(float(g.test[2]))
  if !success:push_error("Hunt run failed")
  return
 var path=OS.get_cache_dir()+"/skybreak/"+g.test[2]+"/"
 DirAccess.make_dir_recursive_absolute(path)
 var views=[
  [0.,.0,91.,0.,.0],
  [.0,.0,71.,.0,-6.],
  [.0,.0,47.,.0,-5.],
  [22.,7.,56.,-25.,6.],
  [19.,12.,42.,-33.,12.],
  [-5.,14.,24.,7.,11.],
  [38.,4.8,29.,14.,6.],
  [15.,4.,12.,-77.,7.],
  [-62.,.0,2.,-90.,0.],
  [-81.,7.,31.,-18.,9.],
  [-52.,23.,-3.,52.,14.],
  [0.,44.,70.,0.,32.]]
 if g.test.size()>3:
  views=[]
  for spec in g.test[3].split(";"):views.append(spec.split_floats(","))
 g.ui.visible=false
 var k=0
 for data in views:
  h.body.p=Vector2(data[0],data[2])
  h.body.y=data[1]
  g.aim=Vector2(deg_to_rad(data[3]),deg_to_rad(data[4]))
  g.current_t=3.9+k*.13
  g.clock=g.current_t
  h.preview(.016,true)
  for j in (14 if k==0 else 5):await tree.process_frame
  g.get_viewport().get_texture().get_image().save_jpg(path+"%02d.jpg"%k,.965)
  print("Captured ",k,"  ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," calls")
  k+=1
