extends RefCounted
## Per-battle scenario. Only IDs, flags and coordinates are serialized.
const NAMES=["","邊境新生","黑松林的威脅","斷橋之戰","礦谷哨站","決戰赤牙","重燃爐火","荒原石印","林間新礦","斷其援軍","歸途之戰"]
const LORE=["","霜季將至，流民來到河谷。","巡邏隊在黑松林失聯了。","渡口被截斷，還有村民在岸邊等待。","北方礦區失去了守衛。","赤牙主力退至岩城。","敗兵退回礦谷。","雪地掩去舊路，祖先的石印在山中。","返鄉的族人需要一座新礦場。","山口外響起軍號。","故鄉只隔一條河。"]
const MAIN=["","建農舍、兵營，採集 160 資源","找到巡邏隊，清除前方三名伏兵","修橋並護送至少一名村民回城","起始金礦入口 8 格內有哨塔","與盟軍一同攻下赤牙主堡","建鐵匠鋪，研發磨刃並採集 240 資源","派部隊到兩處古蹟旁探索","野外金礦入口 8 格內有收集站","摧毀敵軍初始兵營或主堡","攻下王國主堡"]
const BONUS=["","再訓練兩名士兵","全隊無人陣亡","三名村民全數生還","礦區也有收集站","保住翠羽軍的主城","再研發硬皮","不損失任何部隊","分礦也有哨塔","保住兩頭巨獸","保住隨軍祭司"]
const LIMIT=[0,5,6,8,10,14,5,6,7,12,15]
const SEEDS=[0,60811,23664,60811,46805,84336,29461,29632,60811,29544,29627]
const LAND=[0,0,1,0,3,2,2,3,1,4,0]
var id:=0
var stage:=0
var marked:=[]
var rescued:=[]
var stars:=0

func setup(g):
	id=g.rules.mission
	if id==3: g.set_deck(true)
	if id==4: g.tech[0]=true
	if id in [4,5] or id>=6:
		g.add(g.FARM,g.land.blue.farm)
		g.add(g.BARRACKS,g.land.blue.camp)
		g.refresh_graph()
	if id==5:
		g.tech[0]=true
		g.tech[3]=true
		for role in [7,8,4,5]:
			var unit=g.add(g.GUARD,g.destination(g.land.blue.gate,{}))
			g.equip(unit,role)

	if id==8:
		for role in [1,1,5]:
			var archer=g.add(g.GUARD,g.destination(g.land.blue.gate,{}))
			g.equip(archer,role)
	if id in [9,10]:
		g.tech[0]=true
		g.tech[3]=true
		if id==9: marked.append(g.find_red(g.BARRACKS).id)
		for role in ([10,10,2] if id==9 else [9,10,5,4,3]):
			var unit=g.add(g.GUARD,g.destination(g.land.blue.gate,{}))
			g.equip(unit,role)
			if role==(10 if id==9 else 5): rescued.append(unit.id)

func nearest_mine(g)->Vector2i:
	var best:=INF
	var goal:Vector2i=g.land.blue.gate
	for at in g.land.mines:
		if at==g.land.blue.mine or at==g.land.red.mine: continue
		var gate:Vector2i=at+g.Map.MINE_GATE
		var distance:=gate.distance_to(g.land.blue.gate)
		if distance<best:
			best=distance
			goal=gate
	return goal

func mining_site(g,gate:Vector2i,variants:Array)->bool:
	for p in g.forces.values():
		if p.kind!=g.FARM or p.red or p.banner or p.progress<1: continue
		if p.variant in variants and p.near(gate)<=8: return true
	return false

func expansion(g,guarded:bool)->bool:
	for at in g.land.mines:
		if at==g.land.blue.mine or at==g.land.red.mine: continue
		var gate:Vector2i=at+g.Map.MINE_GATE
		if mining_site(g,gate,[10]) and (not guarded or mining_site(g,gate,[2,7,8])): return true
	return false

func point(g)->Vector2i:
	match id:
		1: return g.land.blue.farm if not g.count(g.FARM,true) else g.land.blue.camp
		2:
			for key in marked:
				if g.forces.has(key): return g.forces[key].at
			return g.land.main_path[int(g.land.main_path.size()*.26)]
		3:
			for key in rescued:
				if g.forces.has(key): return g.forces[key].at
			return g.land.bridge.get_center()
		4: return g.land.blue.mine+g.Map.MINE_GATE
		6: return g.land.blue.hall
		7:
			var next:Vector2i=g.land.red.gate
			var best:=INF
			for pos in g.land.ruins:
				if pos in g.claimed: continue
				var distance:float=pos.distance_to(g.land.blue.gate)
				if distance<best:
					best=distance
					next=pos
			return next
		8: return nearest_mine(g)
		9: return g.land.red.camp
	return g.land.red.gate

func goal(g)->String:
	match id:
		1: return "農舍 %d/1　兵營 %d/1　採集 %d/160"%[mini(1,g.count(g.FARM,true)),mini(1,g.count(g.BARRACKS,true)),mini(160,g.delivered)]
		2:
			if stage==0: return "巡邏隊失聯"
			return "擊退伏兵　剩 %d 人"%alive(g,marked)
		3:
			if g.broken: return "斷橋　維修 60 木"
			return "護送村民回城　存活 %d/3"%alive(g,rescued)
		4: return MAIN[4]
		6: return ("鐵匠鋪 0/1" if not g.Industry.has_site(g,1) else ("磨刃完成" if g.tech[1] else "磨刃 0/1"))+"　採集 %d/240"%mini(g.delivered,240)
		7: return "探索古蹟　%d/2"%mini(2,g.claimed.size())
		8: return MAIN[8]
		9: return "摧毀敵軍兵營或主堡"
		10: return "保護祭司，攻下敵方主堡"
	return "集結盟軍，攻下敵方主堡"

func alive(g,units:Array)->int:
	var count:=0
	for key in units:
		if g.forces.has(key): count+=1
	return count

func bonus(g)->bool:
	match id:
		1: return stage==2
		2: return g.losses==0
		3: return alive(g,rescued)==3
		4: return mining_site(g,point(g),[10])
		6: return g.tech[2]
		7: return not g.losses
		8: return expansion(g,true)
		9: return alive(g,rescued)==2
		10: return alive(g,rescued)==1
		5:
			for w in g.wings:
				if w.side==1 and g.forces.has(w.base): return true
	return false

func update(g):
	if id==0 or g.result=="lost" or stars: return
	var done:bool=g.result=="won"
	match id:
		1: done=g.count(g.FARM,true)>0 and g.count(g.BARRACKS,true)>0 and g.delivered>=160
		2:
			if stage==0:
				var target:=point(g)
				for p in g.forces.values():
					if p.kind!=g.GUARD or p.near(target)>4: continue
					stage=1
					g.ai.departed=g.tick
					for i in 2:
						var unit=g.add(g.GUARD,g.destination(target,{}))
						g.equip(unit,1)
					for i in 3:
						var foe=g.add(g.RAIDER,g.destination(target+Vector2i(i-1,2),{}),true)
						foe.task="raid"
						foe.goal=target
						foe.home=target
						marked.append(foe.id)
					g.alert("巡邏隊已歸隊","warning")
					break
			done=stage==1 and alive(g,marked)==0
		3:
			if stage==0 and not g.broken:
				stage=1
				var c:Vector2i=g.land.bridge.get_center()
				var d:=1 if g.land.blue.center.x<c.x else -1
				for i in 3:
					var unit=g.add(g.WORKER,g.destination(c+Vector2i(d*3,i-1),{}))
					rescued.append(unit.id)
				g.order(rescued,g.land.blue.gate)
				for i in 2: g.add(g.RAIDER,g.destination(c+Vector2i(d*6,i),{}),true)
				g.alert("村民正趕往主城","warning")
			done=false
			if stage:
				if not alive(g,rescued): g.result="lost"
				for key in rescued:
					if g.forces.has(key) and g.forces[key].near(g.land.blue.gate)<=6: done=true
		4: done=mining_site(g,point(g),[2,7,8])
		6: done=g.tech[1] and g.delivered>=240
		7: done=g.claimed.size()>=2
		8: done=expansion(g,false)
		9: done=done or not alive(g,marked)
	if done:
		stars=1+int(bonus(g))+int(g.tick<=LIMIT[id]*300)
		g.result="won"
		g.cue("won")

func restore(g,data)->bool:
	if not data is Array or data.size()!=4: return false
	if not data[0] is int or data[0]<0 or data[0]>(150 if id==8 else (2 if id==1 else 1)) or data[3] not in [0,1,2,3]: return false
	for list in [data[1],data[2]]:
		if not list is Array or list.size()>3: return false
		for key in list:
			if not key is int or key<1 or key>g.uid: return false
	stage=0 if id==8 else data[0]
	marked=data[1].duplicate()
	rescued=data[2].duplicate()
	stars=data[3]
	return true
