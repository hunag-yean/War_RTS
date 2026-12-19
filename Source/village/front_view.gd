extends RefCounted
## Landmarks are drawn below the troops. Public badges never include unit information.
const F=preload("res://front.gd")
const BLUE:=Color("71cdff")
const RED:=Color("ff876d")
const AMBER:=Color("ffcf70")
const GREEN:=Color("8df8bf")
const STONE:=Rect2(392,363,295,334)
const WAGON:=Rect2(951,316,300,299)
const ROWS:=["main","flank","supply"]

static func color(side:int) -> Color:
	return BLUE if side==F.BLUE else (RED if side==F.RED else AMBER)

static func flag_rect(side:int) -> Rect2:
	return Rect2(456,727,164,343) if side==F.BLUE else Rect2(805,726,191,344)

static func beacon(v,pt:Vector2,post:F.Post) -> void:
	var board:Node2D=v.surface
	var tint:=color(post.side)
	v.ellipse(pt,v.CELL*F.RADIUS,Color(tint,.09))
	v.ellipse(pt,v.CELL*F.RADIUS,Color("1a1e27ba"),4)
	v.ellipse(pt,v.CELL*F.RADIUS,Color(tint,.88),2)
	v.shadow(pt,Vector2(43,14))
	board.draw_texture_rect_region(v.GROVE,Rect2(pt-Vector2(39,80),Vector2(77,86)),STONE)
	if post.side:
		var flag:=Rect2(pt-Vector2(51,96),Vector2(46,94))
		if post.side==F.RED: flag.position.x+=52
		board.draw_texture_rect_region(v.GROVE,flag,flag_rect(post.side))
	var bowl:=pt-Vector2(1,74)
	v.ellipse(bowl+Vector2(0,4),Vector2(18,7),Color("462714"))
	v.ellipse(bowl,Vector2(21,7),Color("dd9943"))
	v.ellipse(bowl,Vector2(19,5),Color("321f17"))
	if not post.side: return
	var t:float=v.g.tick+v.elapsed/v.Sim.STEP
	for i in 5:
		board.draw_circle(bowl-Vector2(0,8),11+6*i,Color(1,.55,.1,.065))
	for i in 12:
		var phase:=fposmod(t*.21+i*.618,1.)
		var offset:=Vector2((i%3-1)*8+3*sin(i+phase*5.),-phase*phase*35)
		board.draw_circle(bowl+offset,8*(1-phase),Color("ff6912"))
		board.draw_circle(bowl+offset+Vector2(0,1),5*(1-phase),Color("ffed87"))

static func terrain(v) -> void:
	var g=v.g
	for i in 2:
		if v.preview or g.sight.visible(g.land.posts[i]):
			beacon(v,v.loc(g.land.posts[i]),g.front.posts[i])
	var f:F=g.front
	if not f.expected() or not g.sight.visible(g.land.stops[f.lane]): return
	var pt:Vector2=v.loc(g.land.stops[f.lane])
	v.ellipse(pt,v.CELL*2,Color(GREEN,.13))
	v.ellipse(pt,v.CELL*2,GREEN,2)
	if f.phase==F.HERE:
		v.shadow(pt,Vector2(34,12))
		v.surface.draw_texture_rect_region(v.DETAILS,Rect2(pt-Vector2(34,63),Vector2(68,66)),WAGON)

static func status(post:F.Post) -> String:
	if post.contested: return "交戰中"
	if post.progress: return "佔領 %d%%"%int(post.progress*100./F.CAPTURE)
	return "王國" if post.side==F.BLUE else ("赤牙" if post.side==F.RED else "中立")

# On the full 128² map, a supply stop may be only 20 screen pixels from
# its beacon. Keep the pins fixed and put each badge in the nearest clear row.
static func label_slot(box:Rect2,reserved:Array[Rect2],top:float,bottom:float,pin:=Vector2.INF) -> Rect2:
	var fallback:=box
	var found:=false
	for i in 33:
		var test:=box
		test.position.y+=ceilf(i*.5)*(8 if i%2==0 else -8)
		if test.position.y<top or test.end.y>bottom: continue
		var clear:=true
		var clear_line:=true
		var path:=test.expand(pin) if pin.is_finite() else test
		for busy in reserved:
			if busy.intersects(test):
				clear=false
				break
			if path.intersects(busy) and not busy.has_point(pin):
				clear_line=false
		if clear and clear_line: return test
		if clear and not found:
			fallback=test
			found=true
	return fallback

static func badge(v,pt:Vector2,label:String,tint:Color,progress:float,raised:float,reserved:Array[Rect2]) -> void:
	# Place labels in screen coordinates for legibility at every zoom level.
	var target:Vector2=v.display_origin+pt*v.zoom
	var pos:=target-Vector2(0,raised*v.zoom+15)
	var width:=float(v.FACE.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+22
	pos.y=clampf(pos.y,83 if v.atlas else v.FIELD.position.y+45,694 if v.atlas else v.FIELD.end.y-18)
	if not v.atlas and not v.FIELD.grow_individual(0,0,0,30).has_point(target): return
	pos.x=clampf(pos.x,(214 if v.atlas else v.FIELD.position.x+4)+width*.5,(1066 if v.atlas else 1276)-width*.5)
	var box:=Rect2((pos-Vector2(width*.5,13)).round(),Vector2(width,26))
	var slot:=label_slot(box,reserved,69 if v.atlas else v.FIELD.position.y+31,708 if v.atlas else v.FIELD.end.y-4,target if raised==0 else Vector2.INF)
	if slot!=box and raised==0:
		v.draw_line(target,slot.get_center(),tint,1.5,true)
	box=slot
	reserved.append(box.grow(5))
	v.panel(box,Color("0b1829ed"),tint,5)
	v.text(box.position+Vector2(0,18),label,14,tint,box.size.x)
	if progress>0: v.draw_rect(Rect2(box.position.x+4,box.end.y-3,(width-8)*progress,3),tint)
	if raised==0:
		v.draw_circle(target,6,v.INK)
		v.draw_circle(target,4,tint)

static func overlay(v) -> void:
	var g=v.g
	var f:F=g.front
	var reserved:Array[Rect2]=[]
	var pins:Array[Vector2i]=g.land.posts.duplicate()
	if f.expected(): pins.append(g.land.stops[f.lane])
	for cell in pins:
		if not v.preview and not g.sight.visible(cell):
			var center:Vector2=v.display_origin+v.loc(cell)*v.zoom
			reserved.append(Rect2(center-Vector2(6,6),Vector2(12,12)))
	for i in 2:
		var post:=f.posts[i]
		var label:String=F.ROUTES[i]+("烽火臺" if v.preview else "  "+status(post))
		var raised:=87. if v.preview or g.sight.visible(g.land.posts[i]) else 0.
		if post.side and raised: raised=111.
		# Clear the wagon and fighting troops on the upper edge of the circle.
		if raised and f.expected() and f.lane==i and g.land.stops[i].y<=g.land.posts[i].y:
			raised=-86.-30./v.zoom
		var tint:=color(post.claimant if post.progress else post.side)
		badge(v,v.loc(g.land.posts[i]),label,tint,float(post.progress)/F.CAPTURE,raised,reserved)
	if f.expected():
		var stop:Vector2i=g.land.stops[f.lane]
		var time:=ceili((f.until-g.tick)*.2)
		var label:=("補給將至" if f.phase==F.DUE else ("爭奪中" if f.blocked else "補給"))+" %d 秒"%time
		badge(v,v.loc(stop),label,GREEN,float(f.collecting)/F.PICKUP,102. if g.sight.visible(stop) else 0.,reserved)

static func minimap(v) -> void:
	var g=v.g
	for i in 2:
		var c:Vector2=v.map_to_overview(v.loc(g.land.posts[i]))
		v.draw_circle(c,5,v.INK)
		v.draw_circle(c,3.5,color(g.front.posts[i].side))
	if g.front.expected():
		var s:Vector2=v.map_to_overview(v.loc(g.land.stops[g.front.lane]))
		v.draw_rect(Rect2(s-Vector2(4,4),Vector2(8,8)),v.INK)
		v.draw_rect(Rect2(s-Vector2(3,3),Vector2(6,6)),GREEN)

static func hud(v) -> void:
	var g=v.g
	var f:F=g.front
	var box:=Rect2(1029,64,237,164)
	v.panel(box,Color("091827ec"))
	v.text(Vector2(1042,91),"野外爭奪",17,AMBER)
	v.button(Rect2(1150,71,108,28),"分兵搶點  Z","split","全軍分三隊，兩隊搶點，留一隊守家",false,14)
	for i in 3:
		var rect:=Rect2(1037,105+i*39,155,35)
		var hot:=rect.has_point(v.point)
		v.draw_rect(rect,Color("294861") if hot else Color("172e42"))
		var pos:=rect.position
		var route:String=ROWS[i]
		var hint:="定位烽火臺並選取駐軍，單獨守圈 4 秒取得視野"
		if i<2:
			var post:=f.posts[i]
			var tint:=color(post.claimant if post.progress else post.side)
			v.draw_texture_rect_region(v.GROVE,Rect2(pos+Vector2(0,1),Vector2(30,32)),STONE)
			v.text(pos+Vector2(34,23),F.ROUTES[i],15,v.CREAM)
			v.text(pos+Vector2(69,23),status(post),14,tint,85)
			if post.progress: v.draw_rect(Rect2(pos.x,pos.y+33,155.*post.progress/F.CAPTURE,2),tint)
		else:
			var label:="補給已結束"
			var secs:=ceili((f.until-g.tick)*.2)
			if f.expected():
				label=F.ROUTES[f.lane]+("將至" if f.phase==F.DUE else "剩餘")+" %d 秒"%secs
				if f.blocked: label="爭奪中  %d 秒"%secs
			if f.phase==F.AWAY: label=f.last
			hint="定位補給車，守住 2 秒可回血並獲得 15 秒護甲"
			v.draw_texture_rect_region(v.DETAILS,Rect2(pos+Vector2(2,3),Vector2(29,29)),WAGON)
			v.text(pos+Vector2(33,23),label,14,GREEN)
		v.zones.append([rect,"look_"+route])
		if hot: v.hover=hint
		if i==2 and not f.expected(): continue
		v.button(Rect2(1197,pos.y,61,35),"派兵 "+["Q","W","Y"][i],route,"派選取的盾衛前往，並移動鏡頭",false,13)
	v.zones.append([box,"info"])
