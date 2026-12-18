extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	var g:=S.new(60811,0)
	var deck:=g.land.bridge.get_center()
	var army:=[]
	var goal:=deck+Vector2i(14,-4)
	for i in 28:
		var p:=g.add(S.GUARD,g.destination(deck+Vector2i(-12,0),{}))
		g.equip(p,i%7)
		army.append(p.id)
	g.order(army,goal)
	var crossed:={}
	var start:={}
	for id in army:
		start[id]=g.forces[id].at
		assert(g.forces[id].pace==2)
	for frame in 180:
		g.step()
		for id in army:
			var p:S.Piece=g.forces[id]
			if frame==0: assert(p.at==start[id])
			if g.land.bridge.has_point(p.at): crossed[id]=true
	var front:=0
	var back:=0
	var arrived:=0
	for id in army:
		var p:S.Piece=g.forces[id]
		if p.variant in [0,2]: front+=p.at.x
		if p.variant in [1,5]: back+=p.at.x
		if p.at.x>deck.x and p.task!="move": arrived+=1
	print("Bridge ",crossed.size()," / 28 stopped ",arrived," front ",front/8.," back ",back/8.)
	var ok:=front>back and arrived==28 and crossed.size()>=23
	print("Mixed formations ","PASS" if ok else "FAIL")
	quit(int(not ok))
