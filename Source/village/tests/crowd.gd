extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	var g:=S.new(60811,0)
	var deck:=g.land.bridge.get_center()
	var team:=[]
	var end:=deck+Vector2i(14,-4)
	for i in 50:
		var pos:=g.destination(deck+Vector2i(-12,0),{})
		assert(pos!=S.INVALID)
		team.append(g.add(S.GUARD,pos).id)
	g.order(team,end)
	var crossed:={}
	for t in 135:
		g.step()
		for id in team:
			var p:S.Piece=g.things[id]
			if g.land.bridge.has_point(p.at): crossed[id]=true
			assert(g.occupied[p.at]==id)
	var arrived:=0
	for id in team:
		var p:S.Piece=g.things[id]
		if p.at.x>deck.x and p.task!="move": arrived+=1
		else: print(p.at," task ",p.task," goal ",p.goal, " column ",p.column," blocks ",p.blocked)
	print("bridge ",crossed.size()," stopped on opposite bank ",arrived)
	var ok:=arrived==50 and crossed.size()>=40
	print("Crowd ", "PASS" if ok else "FAIL")
	quit(int(not ok))
