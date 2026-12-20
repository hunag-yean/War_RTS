extends RefCounted
## Jobs belong to individual buildings. Technologies are shared by the faction
## after completion, while a keep or tower upgrade changes only its host.
const SECONDS:=[30,20,20,45,25,25,30,30,15,20]
const FEES:=[[240,160],[160,75],[145,90],[350,220],[220,120],[230,130],[240,100],[230,140]]
const KINGDOM:=["升級要塞","鍛造武器","鍛造護甲","升級城堡","精英近衛","精準射術","軍團訓練","工程技術","升級箭塔","升級砲塔"]
const CLAN:=["氏族要塞","磨刃","硬皮","氏族堡壘","嗜血","戰獵","掠奪技術","野性衝鋒","升級箭塔","升級砲塔"]
const EFFECTS:=["解鎖二階建築","攻擊 +4","減傷 3","解鎖三階建築","盾衛攻擊 +6","遠攻 +5","結陣 +5","加強維修與投石","對敵射箭","砲擊敵軍"]
const FANG_EFFECTS:=["半血近戰 +12","矛、狼、巫攻擊 +5","擊破獲金","首次接戰 +18"]
const KEYS:="QW"
# Building ID -> (project ID, simulation tick at which payment was made).
var jobs:Dictionary={}

func title(g,id:int)->String:
	return (CLAN if g.rules.clan else KINGDOM)[id]

func fee(g,id:int)->Array:
	return FEES[id] if id<8 else g.Industry.PRICE[id-1]

func duration(g,id:int)->int:
	return roundi(SECONDS[id]/g.STEP)

func options(g,b)->Array:
	if not b or g.forces.get(b.id)!=b or b.red or b.banner or b.progress<1: return []
	if b.kind==g.HALL:
		if b.variant==0: return [0]
		if b.variant==1: return [3]
	if b.kind==g.BARRACKS: return [4]
	if b.kind==g.FARM:
		match b.variant:
			1: return [1,2]
			2: return [8,9]
			3: return [7] if g.rules.clan else []
			4: return [] if g.rules.clan else [7]
			9: return [5]
			15: return [6]
	return []

func available_for_selection(v)->Array:
	if v.selected.size()!=1: return []
	return options(v.g,v.g.forces.get(v.selected[0]))

func busy(b)->bool:
	return b!=null and jobs.has(b.id)

func shared(id:int)->bool:
	return id in [1,2,4,5,6,7]

func conflict(g,b,id:int)->String:
	if id not in options(g,b): return "此建築無法研發"
	if busy(b): return "建築研發中"
	if b.queue: return "訓練佇列尚未清空"
	if shared(id):
		if g.tech[id]: return "已完成"
		for job:Vector2i in jobs.values():
			if job.x==id: return "其他建築研發中"
	return ""

func reason(g,b,id:int)->String:
	var why:=conflict(g,b,id)
	if why: return why
	if id<8 and not g.count(g.HALL,true): return "需要城鎮中心"
	if id in [4,5,6,7] and not g.tech[3]: return g.Industry.requirement(g,6)
	if id in [3,4,5,6,7] and not g.Industry.has_site(g,1): return "需要鐵匠鋪"
	var price:=fee(g,id)
	if g.gold<price[0] or g.wood<price[1]: return "資源不足"
	return ""

func hint(g,b,id:int)->String:
	var effect:String=FANG_EFFECTS[id-4] if g.rules.clan and id in [4,5,6,7] else EFFECTS[id]
	var why:=reason(g,b,id)
	var line:=title(g,id)+"　"+effect
	if why!="已完成": line+="　%d 金　%d 木　%d 秒"%[fee(g,id)[0],fee(g,id)[1],SECONDS[id]]
	return line+("　·　"+why if why else "")

func start(g,b,id:int)->bool:
	if g.result!="": return false
	var why:=reason(g,b,id)
	if why:
		g.alert(why)
		return false
	if not g.Industry.buy(g,fee(g,id)): return false
	jobs[b.id]=Vector2i(id,g.tick)
	g.alert(title(g,id)+"　研發開始","build")
	return true

func cancel(g,b):
	if not busy(b) or not g.own_unit(b.id) or g.forces[b.id]!=b: return
	var price:=fee(g,jobs[b.id].x)
	g.gold+=price[0]
	g.wood+=price[1]
	jobs.erase(b.id)
	g.alert("已取消研發，費用已退回")

func fraction(g,b)->float:
	var job:Vector2i=jobs[b.id]
	return clampf(float(g.tick-job.y)/duration(g,job.x),0.,1.)

func remaining(g,b)->int:
	var job:Vector2i=jobs[b.id]
	return ceili((duration(g,job.x)-(g.tick-job.y))*g.STEP)

func update(g):
	if not jobs: return
	for uid in jobs.keys():
		var job:Vector2i=jobs[uid]
		if g.tick-job.y<duration(g,job.x): continue
		var b=g.forces.get(uid)
		jobs.erase(uid)
		if job.x not in options(g,b): continue
		if job.x>=8:
			b.variant=job.x-1
		else:
			if job.x in [0,3]: b.variant+=1
			g.tech[job.x]=true
		g.alert(title(g,job.x)+"　完成","done")

func restore(g,records)->bool:
	if not records is Dictionary or records.size()>g.forces.size(): return false
	for uid in records:
		var job=records[uid]
		if not uid is int or not job is Vector2i: return false
		var b=g.forces.get(uid)
		if conflict(g,b,job.x)!="": return false
		if job.x in [4,5,6,7] and not g.tech[3]: return false
		if job.y<0 or job.y>g.tick or g.tick-job.y>=duration(g,job.x): return false
		# A prerequisite may have fallen after payment. Keep the paid job.
		jobs[uid]=job
	return true
