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
	g.tech[3]=true
	g.wood=3000
	g.gold=3000
	var w:int=v.ids(S.WORKER)[0]
	v.selected=[w]
	for road in [true,false]:
		var line:Array=[]
		for y in 128:
			for x in 128:
				var a:=Vector2i(x,y)
				if not g.sight.visible(a): continue
				var b:=a+Vector2i(4 if road else 5,0)
				var cells:Array=g.works.segments(a,b,road)
				if cells.all(func(c):return g.works.valid(g,c,road)):
					line=cells
					break
			if line: break
		assert(line.size()==(5 if road else 2))
		v.activate("industry")
		v.activate("place_14" if road else "place_11")
		var shift:=Vector2i.ZERO if road else Vector2i(2,1)
		v.start=v.loc(line.front()+shift)*v.zoom+v.offset
		v.point=v.loc(line.back()+shift)*v.zoom+v.offset
		v.down_line=true
		v.click(false,false)
		assert(v.place==-1)
		for i in 250:
			g.step()
			if not g.works.line and g.things[w].task!="build": break
		assert(not g.works.line)
		if road: assert(g.works.roads.size()==5)
		else: assert(g.forces.values().filter(func(p):return p.kind==S.FARM and p.variant==11 and p.progress>=1).size()==2)
	var restored:=C.restore(C.capture(v))
	assert(restored and restored.works.roads.size()==5)
	print("Drag to build a five-tile road and two consecutive walls PASS")
	v.queue_free()
	quit()
