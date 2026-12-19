extends SceneTree
## Overlapping crowns must keep their draw order as units move and sight changes.
const S=preload("res://settlement.gd")
var v

func _initialize(): call_deferred("run")

func run():
	v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for job in [S.MINE,S.TREE]:
		var rules:=S.Rules.new()
		rules.practice=true
		v.restart(60811,null,rules,1)
		v.activate("play")
		var g:S=v.g
		var first_sight:=g.sight.revision
		g.assign_idle(job)
		var order:={}
		var checks:=0
		for frame in 120:
			v.refresh_actors()
			var trees:={}
			for tree:S.Piece in v.actors:
				if tree.kind!=S.TREE: continue
				for delta in [Vector2i.LEFT,Vector2i.RIGHT]:
					var neighbor:int=trees.get(tree.at+delta*S.Map.TREE_SIZE.x,0)
					if not neighbor: continue
					var pair:=Vector2i(mini(neighbor,tree.id),maxi(neighbor,tree.id))
					if order.has(pair):
						checks+=1
						if order[pair]!=neighbor:
							push_error("Canopy order changed at tick %d between trees %s"%[g.tick,pair])
							quit(1)
							return
					order[pair]=neighbor
				trees[tree.at]=tree.id
			g.step()
		assert(checks>0 and g.sight.revision>first_sight)
		if job==S.TREE: assert(not g.stumps.is_empty())
		print(S.NAMES[job]," stable tree comparisons ",checks)
	print("Woodland draw order during mining and logging PASS")
	v.queue_free()
	quit()
