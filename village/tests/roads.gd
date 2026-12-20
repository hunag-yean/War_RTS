extends SceneTree
const S=preload("res://settlement.gd")
const C=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	g.wood=3000
	g.gold=3000
	var w:int=v.ids(S.WORKER)[0]
	v.selected=[w]
	var line:Array=[]
	for y in 128:
		for x in 128:
			var a:=Vector2i(x,y)
			if not g.sight.visible(a): continue
			var cells:Array=g.works.segments(a,a+Vector2i(4,0))
			if cells.all(func(c):return g.works.valid(g,c)):
				line=cells
				break
		if line: break
	assert(line.size()==5)
	v.activate("build")
	v.activate("place_14")
	v.start=v.loc(line.front())*v.zoom+v.offset
	v.point=v.loc(line.back())*v.zoom+v.offset
	v.down_line=true
	v.click(false,false)
	assert(v.place==-1 and g.works.line)
	var old:=C.capture(v)
	old.version=16
	var copy:=C.restore(old)
	assert(copy and copy.works.line==g.works.line and copy.works.mason==w)
	for i in 250:
		g.step()
		if not g.works.line: break
	assert(not g.works.line and g.works.roads.size()==5)
	assert(g.gold==3000 and g.wood==2990)
	var restored:=C.restore(C.capture(v))
	assert(restored and restored.works.roads.size()==5)
	print("Road drag, cost and pending road restore PASS")
	v.queue_free()
	quit()
