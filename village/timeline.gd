extends RefCounted
const EXTRA=["首次交鋒","金礦耗盡","收集站失守","人口已滿","短時間損失三人"]
const LIMIT=180
var events:=[]
var earlier_missing:=false
var first:=false
var full:=false
var casualties:=[]

func mark(g,code:int,at:Vector2i):
	var rate:Vector2i=g.income()
	events.append([g.tick,code,at,Vector3i(rate.x,rate.y,g.count(g.GUARD))])
	if events.size()>LIMIT:
		events.pop_front()
		earlier_missing=true

func loss(g,at:Vector2i):
	while casualties and g.tick-casualties.front()>50: casualties.pop_front()
	casualties.append(g.tick)
	if casualties.size()==3:
		mark(g,20,at)
		casualties.clear()

func sample(g):
	var limit:int=g.cap()
	var now:bool=limit>0 and g.pop()>=limit
	if now and not full: mark(g,19,g.land.blue.center)
	full=now

func capture()->Array:
	return [events.duplicate(true),earlier_missing,first,full,casualties.duplicate()]

func restore(g,data)->bool:
	if data==null:
		earlier_missing=g.tick>0
		first=earlier_missing
		return true
	if not data is Array or data.size()!=5 or not data[0] is Array or data[0].size()>LIMIT: return false
	for i in [1,2,3]:
		if not data[i] is bool: return false
	if not data[4] is Array or data[4].size()>2: return false
	for t in data[4]:
		if not t is int or t<0 or t>g.tick: return false
	var last:=0
	for e in data[0]:
		if not e is Array or e.size()!=4 or not e[0] is int or e[0]<last or e[0]>g.tick: return false
		if not e[1] is int or e[1]<0 or e[1]>=16+EXTRA.size() or not e[2] is Vector2i or not e[3] is Vector3i: return false
		if e[2]!=g.INVALID and not g.land.bounds.has_point(e[2]): return false
		last=e[0]
	events=data[0].filter(func(e):return e[1]<5 or e[1]>10).duplicate(true)
	earlier_missing=data[1]
	first=data[2]
	full=data[3]
	casualties=data[4].duplicate()
	return true

var page:=0
var focus:=-1
func act(v,key:String):
	if key=="history":
		page=0
		v.confirm="history"
	elif key=="history_older": page+=1
	elif key=="history_newer": page-=1
	elif key=="history_return": v.confirm="report"
	elif key=="history_back": v.confirm="history"
	elif key.begins_with("history_at_"):
		focus=int(key.get_slice("_",2))
		if focus<0 or focus>=events.size() or events[focus][2]==v.Sim.INVALID: return
		v.focus_at(v.loc(events[focus][2]))
		v.confirm="history_focus"

func draw(v):
	if v.confirm=="history_focus":
		var cell:Vector2i=events[focus][2]
		var mark_at:Vector2=v.loc(cell)*v.zoom+v.offset
		v.draw_arc(mark_at,25,0,TAU,42,v.GOLD,3,true)
		v.button(Rect2(458,58,506,45),"返回時間軸　·　事件位置 %d, %d　·　目前戰場"%[cell.x,cell.y],"history_back")
		return
	var pages:=maxi(1,ceili(events.size()/7.))
	page=clampi(page,0,pages-1)
	v.panel(Rect2(181,55,918,605),v.INK,v.GOLD,11)
	v.text(Vector2(215,105),"戰局時間軸",27,v.GOLD)
	v.text(Vector2(425,102),"數字為事件當下的每分鐘入庫與兵力。定位顯示現有戰場。",16,v.MUTED)
	for col in [["時間",222],["事件",349],["黃金",610],["木材",716],["兵力",824],["位置",955]]:
		v.text(Vector2(col[1],151),col[0],16,v.MINT)
	var peak:=1
	for e in events: peak=maxi(peak,maxi(e[3].x,e[3].y))
	for i in 7:
		var index:=events.size()-1-page*7-i
		if index<0: break
		var e:Array=events[index]
		var top:=166+i*51
		var rates:Vector3i=e[3]
		v.draw_rect(Rect2(210,top,858,47),Color("162f43" if i%2==0 else "102638"))
		v.text(Vector2(222,top+30),v.clock_text(e[0]),16,v.MUTED)
		v.text(Vector2(349,top+30),v.Sim.EVENTS[e[1]] if e[1]<16 else EXTRA[e[1]-16],16,v.CREAM,223)
		for j in 3:
			var x:=609+j*106
			var color:Color=[v.GOLD,v.MINT,v.CREAM][j]
			v.text(Vector2(x,top+26),str(rates[j]),16,color)
			v.draw_rect(Rect2(x,top+34,72.*rates[j]/(peak if j<2 else v.Sim.GAME_LIMIT),3),color)
		if e[2]!=v.Sim.INVALID:
			v.button(Rect2(918,top+5,131,36),"定位","history_at_"+str(index))
		else: v.text(Vector2(963,top+31),"—",16,v.MUTED)
	if not events: v.text(Vector2(210,316),"尚無事件",20,v.CREAM,858)
	v.text(Vector2(211,553),"早期資料缺失，僅顯示已記錄事件。" if earlier_missing else "最近的事件排在最上方。",16,v.MUTED)
	v.text(Vector2(872,553),"%d / %d 頁"%[page+1,pages],16,v.GOLD,195)
	if page>0: v.button(Rect2(214,580,210,48),"較新","history_newer")
	if page+1<pages: v.button(Rect2(437,580,210,48),"較早","history_older")
	v.button(Rect2(808,580,253,48),"返回戰報","history_return")
