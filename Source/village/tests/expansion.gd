extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	var g=S.new(60811,2)
	g.tick=750
	g.red_gold=500
	g.red_wood=300
	var b=g.ai.expansion(g)
	assert(b and b.progress==0 and g.red_gold==380 and g.red_wood==240)
	var p=g.find_red(S.RAIDER)
	p.task="raid"
	p.hp=10
	g.ai.act(g,p)
	assert(p.task=="withdraw")
	for i in 200:
		g.step()
		if b.progress>=1: break
	assert(b.progress==1 and g.find_red(S.FARM)!=b)
	print("Paid enemy outpost and low-health retreat PASS")
	quit()
