extends RefCounted
## Both regular play and the training scenario use the same paid construction and orders.
const S=preload("res://settlement.gd")
const RECOMMENDED:=10

static func friendly(g:S,k:int) -> S.Piece:
	var found:S.Piece
	for p:S.Piece in g.things.values():
		if p.red or p.banner or p.kind!=k or (k==S.FARM and p.variant): continue
		found=p
		if p.progress>=1: break
	return found

static func workers(g:S) -> Array:
	return g.things.values().filter(func(p):return not p.red and not p.banner and p.kind==S.WORKER)

static func gather(g:S) -> void:
	var crew:=workers(g)
	var sent:=0
	for i in crew.size():
		var p:S.Piece=crew[i]
		if p.task=="build": continue
		var kind:=S.TREE if i%3==2 or (crew.size()==1 and g.wood<90) else S.MINE
		var node:=g.closest(p,kind)
		if not node: node=g.closest(p,S.TREE if kind==S.MINE else S.MINE)
		if node:
			g.order([p.id],node.at,node.id)
			sent+=1
	g.alert("已派 %d 名農民採集，資源會自動送回主城"%sent if sent else "附近沒有可採集的資源，請先探路")

# Use the same known clearings as the guide, with a nearby visible fallback.
static func schedule_village(g:S,ids:Array) -> void:
	for k:int in [S.FARM,S.BARRACKS]:
		if g.count(k)>0 or g.plans.any(func(job):return job.kind==k): continue
		var at:Vector2i=g.land.blue.farm if k==S.FARM else g.land.blue.camp
		if not g.valid_site(k,at): at=g.destination_for_building(k,at)
		if at==S.INVALID:
			g.alert("沒有合適的"+S.NAMES[k]+"空地，請移開部隊或伐木")
			break
		if not g.enqueue(k,at,ids): break

static func construct(g:S,k:int) -> void:
	var crew:=workers(g).filter(func(p):return p.task!="build")
	if crew.is_empty():
		g.alert("農民正在施工，請等完工後再派工")
		return
	var site:=friendly(g,k)
	var plan:=g.land.blue.farm if k==S.FARM else g.land.blue.camp
	if k==S.HALL: plan=g.land.blue.hall
	if site and site.progress<1: plan=site.at
	else:
		site=null
		if not g.valid_site(k,plan):
			plan=g.destination_for_building(k,plan)
			if plan==S.INVALID:
				g.alert("附近空地不足，請先移開部隊或伐木")
				return
	crew.sort_custom(func(a,b):return a.at.distance_squared_to(plan)<b.at.distance_squared_to(plan))
	var p:S.Piece=crew[0]
	var resume:=p.resource
	if site: g.order([p.id],site.at,site.id)
	elif not g.build(k,plan,[p.id]): return
	if p.task=="build": p.resume_gather=resume

static func option(n:int,title:String,explain:String,label:String,key:String) -> Dictionary:
	return {"step":n,"title":title,"explain":explain,"label":label,"key":key}

static func next(g:S) -> Dictionary:
	var crew:=workers(g)
	var collecting:=crew.any(func(p):return p.task in ["gather","return"])
	var guards:=g.count(S.GUARD)
	if g.count(S.HALL)==0 and not g.plans.any(func(job):return job.kind==S.HALL):
		return option(1,"重建城鎮中心","需要 200 金、160 木","派農民重建","quick_hall")
	if crew.is_empty() and g.pop()<g.cap():
		return option(1,"補充農民","從城鎮中心訓練農民。","訓練農民","quick_worker")
	for k:int in [S.HALL,S.FARM,S.BARRACKS]:
		var site:=friendly(g,k)
		if not site or site.progress>=1: continue
		var active:=crew.any(func(p):return p.task=="build" and p.target==site.id)
		if not active: return option(k+1,"工地停工","派農民回去完成"+S.NAMES[k]+"。","繼續施工","quick_"+str(k))
		return option(k+1,"正在建造"+S.NAMES[k],"農民會自行完成施工。","施工進度   %d%%"%floori(site.progress*100),"")
	if not collecting and guards<RECOMMENDED and not crew.is_empty():
		return option(1,"先收集資源","農民會採金、伐木並運回主城。","派農民採集","quick_gather")
	if not g.plans.is_empty():
		var job:Dictionary=g.plans.front()
		return option(job.kind+1,"預排"+S.NAMES[job.kind],"農民會依序動工，完工後復工。","查看工地","locate_0")
	for k:int in [S.FARM,S.BARRACKS]:
		if g.count(k)>0: continue
		var can:=g.afford(k)
		var why:="農舍能增加人口上限。" if k==S.FARM else "兵營能訓練更多盾衛。"
		var label:="建造%s   %d 金  %d 木"%[S.NAMES[k],S.COST[k][0],S.COST[k][1]]
		return option(k+1,"擴充人口" if k==S.FARM else "準備訓練士兵",why if can else "等農民送回足夠的資源。",label,"quick_"+str(k) if can else "")
	var camp:=friendly(g,S.BARRACKS)
	var queued:=camp.queue
	var ready:=guards>=RECOMMENDED or (not queued and g.pop()>=g.cap() and guards>0)
	if not ready:
		var detail:="現有 %d 名，訓練中 %d 名。"%[guards,queued]
		if queued and (guards+queued>=RECOMMENDED or queued>=5 or g.pop()>=g.cap()):
			return option(4,"集結盾衛",detail,"訓練進度   %d%%"%floori(camp.trained*20./S.TIMES[S.GUARD]),"")
		var can:=g.afford(S.GUARD)
		if not can: detail="等資源送回，現有 %d 名盾衛。"%guards
		return option(4,"建議集結 %d 名盾衛"%RECOMMENDED,detail,"訓練 1 名   80 金  10 木","quick_train" if can else "")
	return option(5,"攻下赤牙主堡","盾衛會沿路找敵營並自動攻擊。","派全部盾衛進攻","quick_attack")

static func lesson(v):
	var g:S=v.g
	var phase:=next(g)
	var index:int=clampi(phase.step-1,0,4)
	var attacking:bool=not v.marching().is_empty()
	if attacking: index=4
	var tasks:=["採集金木","建造農舍","建立兵營","訓練士兵","攻下主堡"]
	var tips:=[
		"先派人採集。也可選農民，右鍵點金礦或樹。",
		"每棟農舍增加 6 人口，農民會走到工地。",
		"兵營完成後，選取它就能訓練新兵。",
		"集結 10 名盾衛。可連按訓練，等候出兵。",
		"按進攻跟隨軍隊，戰鬥時可點上方盾陣。"]
	var box:=Rect2(839,96,422,184)
	v.panel(box,Color("101b26f5"),v.GOLD,8)
	v.text(Vector2(859,127),"教學  %d / 5　　%s"%[index+1,tasks[index]],19,v.GOLD)
	v.text(Vector2(860,158),tips[index],16,v.CREAM)
	for i in 5:
		v.draw_rect(Rect2(860+i*76,171,71,4),v.MINT if i<=index else Color("405566"))
	var key:String="follow" if attacking else phase.key
	var label:String="跟隨進攻部隊" if attacking else phase.label
	v.button(Rect2(859,187,382,44),label,key if key else "info","",not key.is_empty(),16)
	v.text(Vector2(860,259),"練習不覆蓋存檔　 ·　 F10 返回主選單",14,v.MUTED)
