extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g=v.g
	var deck:Vector2i=g.land.bridge.get_center()
	var actor=g.add(S.GUARD,deck+Vector2i(3,0))
	g.bridge_order([actor.id])
	for i in 28: g.step()
	assert(g.broken and not g.graph.open(deck))
	g=Save.restore(Save.capture(v))
	assert(g and g.broken and not g.graph.open(deck))
	var worker=g.add(S.WORKER,deck-Vector2i(3,0))
	var wood:int=g.wood
	g.bridge_order([worker.id])
	for i in 28: g.step()
	assert(not g.broken and g.graph.open(deck) and g.wood==wood-60)
	var opts=S.Rules.new()
	opts.biome=1
	var wild=S.new(60811,0,opts)
	var tree=wild.land.trees[0]
	assert(wild.sight.opaque.has(tree))
	for item in wild.things.values():
		if item.at==tree: wild.destroy(item)
	assert(not wild.sight.opaque.has(tree))
	print("Bridge demolition, repair, save, and woodland cover PASS")
	v.queue_free()
	quit()
