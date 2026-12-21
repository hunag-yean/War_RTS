extends Node2D
@export var show_title:=false
var controls:=preload("res://bindings.gd").new()
var show_income:=false
var show_journal:=false
var sorted_at:=Vector4i(-1,-1,-1,-1)
var roster:=0
var story:=preload("res://campaign.gd").new()
var lobby:=preload("res://lobby.gd").new()
const SkirmishMenu=preload("res://skirmish_menu.gd")
var setup:=SkirmishMenu.new()
const BattleReport=preload("res://battle_report.gd")
const Painted=preload("res://painted.gd")
const Sim = preload("res://settlement.gd")
const HALL=Sim.HALL
const FARM=Sim.FARM
const BARRACKS=Sim.BARRACKS
const MINE=Sim.MINE
const TREE=Sim.TREE
const WORKER=Sim.WORKER
const GUARD=Sim.GUARD
const RAIDER=Sim.RAIDER
const CELL:=Vector2(32,24)
const VIEW:=Vector2(1280,720)
var MAP:Rect2
var classic:=true
const Ranks=preload("res://regiment.gd")
const Royal=preload("res://royal_art.gd")
var royal_style:=true
var action_preview:=true
var refined:=true
var gait=preload("res://footwork.gd").new()
const Frontier=preload("res://frontier_art.gd")
var fronts=Frontier.new()
var nature=preload("res://landscape_motion.gd").new()
var structures=preload("res://site_art.gd").new()
func refined_art() -> bool: return refined and action_preview and royal_style
const Actions=preload("res://action_art.gd")
var deck:=preload("res://classic_hud.gd").new()
const ATLAS:=Rect2(208,64,864,648)
const GroundLayer=preload("res://landscape.gd")
const DETAILS=preload("res://art/details.webp")
var FIELD:Rect2
var WORLD:Vector2
var FULL:float
const PEON:=preload("res://art/red_worker.tres")
const FORT:=preload("res://art/ironfang.webp")
const GROVE:=preload("res://art/groves.webp")
const RED_RECT:=[Rect2(630,3,304,300),Rect2(17,353,292,255),Rect2(947,15,304,287)]
const TREE_RECT:=[Rect2(7,4,351,352),Rect2(394,1,299,355)]
var ground_layer:GroundLayer
var atlas:=true
const Mist=preload("res://mist.gd")
const HIGHLANDS=preload("res://art/highlands.png")
const PEAKS:=[Rect2(1,0,756,398),Rect2(770,0,765,398)]
const SCARPS:=[Rect2(0,425,758,260),Rect2(768,425,768,260)]
const DECKS:=[Rect2(2,752,758,253),Rect2(774,752,762,253)]
var mist:Mist
var preview:=true
var started:=false
var previous_zoom:=1.0
var previous_offset:=Vector2.ZERO
const PEOPLE=preload("res://art/folk.png")
const HOUSES=preload("res://art/houses.png")
const ENEMY=preload("res://art/red_raider.tres")
const HREG:=[Rect2(8,8,549,496),Rect2(567,61,442,424),Rect2(1029,76,503,389),
	Rect2(13,555,509,441),Rect2(536,577,476,382),Rect2(1027,604,503,348)]
const PRECT:=[Rect2(26,16,281,279),Rect2(340,15,270,280),Rect2(640,15,280,280),Rect2(967,2,269,297),
	Rect2(41,318,259,288),Rect2(354,320,232,288),Rect2(667,320,248,294),Rect2(963,304,267,311),
	Rect2(57,636,195,282),Rect2(380,625,189,298),Rect2(673,635,216,294),Rect2(990,635,226,296),
	Rect2(12,931,300,318),Rect2(350,928,245,317),Rect2(644,939,277,303),Rect2(969,1011,264,205)]
const INK:=Color("0c1b2b")
const SLATE:=Color("20364a")
const GOLD:=Color("e1b96e")
const CREAM:=Color("fff5d9")
const MUTED:=Color("bfced6")
const MINT:=Color("7ef1a5")
const RED:=Color("ff8868")
const FACE=preload("res://art/Village.otf")
const CommandHud=preload("res://command_hud.gd")
const Checkpoint=preload("res://checkpoint.gd")
var saves:=Checkpoint.new()
var pending_save:Dictionary={}
var saved_tick:=-1
var save_delay:=-1.
var workers_open:=true
var audio:=preload("res://soundscape.gd").new()
var following:=false
var g: Sim
var selected: Array=[]
var label_scale:=100
var show_guide:=true
var drag_speed:=100
var wheel_speed:=100
var by_role:=true
var dispatch=preload("res://dispatch.gd").new()
var production_page:=0
var down_line:=false
var groups:={}
const GROUP_DIGITS:=[1,2,3,4,5,6,7,8,9,0]
var previous_group:=-1
var group_time:=0
var cycle_source:Array=[]
var cycle_view:Array=[]
var cycle_index:=-1
var cursor_in_window:=false
var elapsed:=0.0
var speed:=1.0
var paused:=false
var help:=false
var muted:=false
var zoom:=1.0
var offset:=Vector2.ZERO
var place:=-1
var special:=0
const Builder=preload("res://builder_menu.gd")
var builder_page:=0
var plan_mode:=false
var action:=""
var confirm:=""
var point:=Vector2(-1,-1)
var down:=false
var start: Vector2
var pan:=false
var minimap_drag:=false
var zones: Array=[]
var hover:=""
var actors: Array=[]
var tag_pos:=Vector2.ZERO
var tag_time:=0.0
const TerrainTiles=preload("res://terrain_tiles.gd")
const Effects=preload("res://field_fx.gd")
const Guard=preload("res://guard_rig.tscn")
var tiles:TerrainTiles
var field:=Node2D.new()
const Ink=preload("res://battle_ink.gd")
var trails:={}
var weapon_shapes:={}
var fx:=Effects.new()
var rig:=Guard.instantiate()
var surface:Node2D
var enhanced:=true
var display_origin:=Vector2.ZERO

var duel=preload("res://duel.gd").new()

func _ready() -> void:
	get_window().mouse_exited.connect(func(): cursor_in_window=false)
	get_window().focus_exited.connect(func(): cursor_in_window=false)
	light_mask=0
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	field.z_index=-2
	field.draw.connect(draw_world)
	add_child(field)
	foreground.z_index=-2
	foreground.hide()
	foreground.draw.connect(paint_foreground)
	add_child(foreground)
	fx.z_index=-1
	add_child(fx)
	add_child(rig)
	add_child(audio)
	layout(true)
	if show_title:
		lobby.prefs(self)
		controls.load_keys()
	var query=""
	if OS.has_feature("web"):
		query=JavaScriptBridge.eval("window.location.search")
	if show_title and (query=="?crowd=150" or "--crowd=150" in OS.get_cmdline_user_args()):
		duel.crowd(self)
		return
	open_skirmish(query if query is String else "")
	pending_save=saves.latest(self)
	if show_title and query=="?trial=1":
		duel.scenario=3
		lobby.page="duel"
	elif show_title and query=="": lobby.enter(self)
	elif not pending_save.is_empty(): confirm="resume"

func open_skirmish(query:String) -> void:
	var params:=Sim.Rules.parameters(query)
	var seed_text:String=params.get("seed","")
	var level:=["easy","normal","hard","expert","master"].find(params.get("level","normal"))
	var options:=Sim.Rules.new()
	if params.get("army")=="small": options.army=0
	if params.get("stock")=="low": options.stock=0
	if params.get("stock")=="high": options.stock=2
	restart(seed_text.to_int() if Sim.Map.valid_seed(seed_text) else Sim.Map.DEMO,null,options,1 if level<0 else level)

func save_game() -> void:
	if not started or not saves.enabled or g.rules.practice or duel.active: return
	save_delay=-1.
	var store=story.archive if g.rules.mission else saves
	if store.write(self): saved_tick=g.tick
	else: save_delay=10.

func _notification(what:int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_PAUSED]:
		save_game()

func resume_game() -> void:
	if pending_save.is_empty(): return
	var data:=pending_save
	pending_save={}
	restart(data.seed,data.simulation)
	Checkpoint.apply_fields(self,Checkpoint.UI,data.ui)
	layout(data.get("classic",true))
	var saved_center:=FIELD.get_center()
	if show_title: lobby.prefs(self)
	atlas=false
	preview=false
	started=true
	paused=g.result==""
	zoom=clampf(data.zoom,FULL,2.3)
	offset=data.camera+FIELD.get_center()-(Vector2(640,304) if data.version<7 else saved_center)
	clamp_pan()
	selected=selected.filter(func(id):return g.things.has(id) and g.seen(g.things[id]))
	saved_tick=g.tick
	refresh_display(0,[])

func restart(number:=Sim.Map.DEMO,restored:Sim=null,options:Sim.Rules=null,level:=-1) -> void:
	duel.active=false
	audio.stop_all()
	if level<0: level=g.ai.level if g else 1
	if not options and g: options=g.rules
	g=restored if restored else Sim.new(number,level,options)
	gait.reset()
	structures.reset()
	nature.reset()
	story.saved=false
	sorted_at.x=-1
	show_income=false
	show_journal=false
	plan_mode=false
	saved_tick=-1
	save_delay=-1.
	workers_open=true
	pan=false
	minimap_drag=false
	following=false
	WORLD=CELL*g.land.side
	FULL=VIEW.x/WORLD.x
	mist=Mist.new(g.land.side)
	preview=true
	started=false
	if is_instance_valid(ground_layer): ground_layer.queue_free()
	ground_layer=GroundLayer.new()
	add_child(ground_layer)
	ground_layer.paint(g.land)
	if is_instance_valid(tiles): tiles.queue_free()
	tiles=TerrainTiles.new()
	tiles.z_index=-3
	add_child(tiles)
	tiles.setup(g.land,ground_layer.get_texture())
	nature.seed_meadow(g.land,tiles)
	fx.clear()
	selected=[]
	groups.clear()
	previous_group=-1
	cycle_source=[]
	cycle_view=[]
	cycle_index=-1
	elapsed=0
	paused=false
	help=false
	zoom=.74 if classic else .92
	speed=1
	atlas=false
	focus_base(g.land.blue.center)
	show_chart()
	refresh_display(0,[])
	down=false
	tag_time=0
	cancel()
	queue_redraw()

func layout(use_deck:bool) -> void:
	classic=use_deck
	FIELD=Rect2(264,0,1016,720) if classic else Rect2(0,50,1280,508)
	MAP=Rect2(20,48,224,168) if classic else Rect2(34,609,128,96)

func edge_scroll(at:Vector2)->Vector2:
	if not Rect2(Vector2.ZERO,VIEW).has_point(at) or down or pan or minimap_drag: return Vector2.ZERO
	var edge:=9.0
	var direction:=Vector2(int(at.x>=VIEW.x-edge)-int(at.x<edge),int(at.y>=VIEW.y-edge)-int(at.y<edge))
	if direction==Vector2.ZERO: return direction
	# Keep buttons at the rim usable without moving the camera under them.
	for zone in zones:
		if zone[0].has_point(at): return Vector2.ZERO
	return direction.normalized()

func _process(dt: float) -> void:
	if lobby.page!="":
		queue_redraw()
		return
	var impacts:=[]
	var delta:=0.0
	if not atlas and not help and confirm=="" and g.result=="" and not pan and not minimap_drag:
		var direction:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		if direction==Vector2.ZERO and cursor_in_window and get_window().has_focus() and not paused:
			direction=edge_scroll(point)
		if direction!=Vector2.ZERO:
			following=false
			offset-=direction*dt*6.8*drag_speed
			clamp_pan()
	if not atlas and not paused and not help and confirm=="" and g.result=="":
		delta=minf(.4,dt)*speed
		elapsed+=delta
		while elapsed>=Sim.STEP:
			elapsed-=Sim.STEP
			g.step()
			gait.sample(g)
			structures.sample(g)
			nature.sample(g)
			story.record(self)
			if enhanced:
				for e in g.effects:
					if e.age==g.tick and e.style=="impact" and g.sight.sees(e.area): impacts.append(e)
			if g.result!="": break
	if not atlas:
		selected=selected.filter(func(id):return g.things.has(id) and g.seen(g.things[id]))
		if builder_page and not Builder.available(self): cancel()
	if following and not atlas and g.result=="" and not paused and not help and confirm=="":
		var team:=marching()
		if team.is_empty():
			following=false
		else:
			var center:=Vector2.ZERO
			for p in team: center+=foot(p)
			var dest:=FIELD.get_center()-(center/team.size()-Vector2(0,35))*zoom
			offset=offset.lerp(dest,1.-exp(-dt*6.))
			clamp_pan()
	if started and saves.enabled and not g.rules.practice and not duel.active:
		if save_delay>=0: save_delay=maxf(0.,save_delay-dt)
		if save_delay==0 or (not saves.problem and (saved_tick<0 or g.tick-saved_tick>=50 or (g.result!="" and saved_tick!=g.tick))):
			save_game()
	audio.mix(g,Rect2(world(FIELD.position),FIELD.size/zoom),dt,muted or atlas)
	tag_time=maxf(0,tag_time-dt)
	if g.result!="" and not (atlas or paused or help or confirm!=""):
		structures.finish(dt*speed)
	refresh_display(delta,impacts)

func refresh_display(dt:float,impacts:Array) -> void:
	var now:=g.tick*Sim.STEP+elapsed
	var view:=Rect2(world(FIELD.position),FIELD.size/zoom)
	fx.visible=enhanced and not atlas
	if fx.visible:
		fx.update(g,dt,now,view,speed if dt>0 else 0.0)
		for e in impacts: fx.impact(e,view,0)
	display_origin=offset
	fx.position=display_origin
	fx.scale=Vector2.ONE*zoom
	tiles.reveal_clearings(g.clearings)
	tiles.update_view(display_origin,zoom,now,enhanced)
	refresh_actors()
	field.queue_redraw()
	queue_redraw()

func ids(kind: int) -> Array:
	return g.things.keys().filter(func(id):return not g.things[id].red and not g.things[id].banner and g.things[id].kind==kind)

func filtered(kind: int) -> Array:
	return selected.filter(func(id):return g.things.has(id) and not g.things[id].red and not g.things[id].banner and g.things[id].kind==kind)

# Resolve the speaker once, after selection changes and before simulation ticks.
# Selecting a structure, a neutral object or another player's unit has no voice.
func unit_reply(key:String) -> void:
	if muted or atlas or g.result!="" or not selected or not g.own_unit(selected[0]): return
	var first:Sim.Piece=g.forces[selected[0]]
	if first.kind==WORKER:
		audio.respond(key,"苦工" if g.rules.clan else "農民")
	elif first.kind==GUARD:
		audio.respond(key,(Sim.Corps.RED if g.rules.clan else Sim.Corps.BLUE)[first.variant])

func selected_troops() -> Array:
	return selected.filter(func(id):return g.own_unit(id) and g.forces[id].kind in [WORKER,GUARD])

func world(p: Vector2) -> Vector2: return (p-offset)/zoom
func tile(p: Vector2) -> Vector2i: return Vector2i((p/CELL).floor())
func loc(p: Vector2i) -> Vector2: return (Vector2(p)+Vector2(.5,.5))*CELL
func foot(p:Sim.Piece) -> Vector2:
	if p.kind>=WORKER:
		var anchor:Vector2=gait.position(self,p) if gait.active(self) else loc(p.prev).lerp(loc(p.at),elapsed/Sim.STEP)
		return anchor+Vector2(Actions.contact(self,p),0)
	return Vector2(p.at.x+p.area.size.x*.5,p.area.end.y)*CELL
func avatar_bounds(p:Sim.Piece) -> Rect2:
	return bounds_at(p,foot(p))

func bounds_at(p:Sim.Piece,pt:Vector2) -> Rect2:
	if p.kind<=BARRACKS: return structures.bounds(p.kind,p.red,pt)
	var size:=Vector2(62,65)
	match p.kind:
		MINE: size=Vector2(172,148)
		TREE: size=Vector2(113,122) if p.variant!=1 else Vector2(99,143)
		WORKER: size=Vector2(49,59) if p.red else Vector2(47,58)
		GUARD: size=Vector2(77,76)
		RAIDER: size=Vector2(68,77)
	if p.flying(): return Rect2(pt-Vector2(51,112),Vector2(102,69))
	return Rect2(pt-Vector2(size.x*.5,size.y),size)

func single_cut(shift:bool) -> bool:
	return action=="fell" or (shift and action in ["","work"] and not filtered(WORKER).is_empty())

func hall_selected() -> bool:
	if action!="" or selected.is_empty(): return false
	var first:Sim.Piece=g.forces.get(selected[0])
	return first and first.kind==HALL and not first.red and not first.banner

func rally_job(hall:Sim.Piece) -> String:
	if hall.kind!=HALL or not hall.resource: return ""
	var source:Sim.Piece=g.known.get(hall.resource)
	if not source: return ""
	return "採金" if source.kind==MINE else "伐木"

func pick(p:Vector2,tree_first:=false,resource_first:=false) -> Sim.Piece:
	var best:Sim.Piece
	var cell:=tile(p)
	var depth:=-1.0
	var dist:=INF
	for a:Sim.Piece in g.things.values():
		if absi(a.at.x-cell.x)>10 or absi(a.at.y-cell.y)>13 or not g.seen(a): continue
		# Existing miners can cover the deposit. A hall targets the resource
		# footprint first. Unit selection and normal orders keep their priority.
		if resource_first and a.kind in [TREE,MINE] and a.area.has_point(cell): return a
		if tree_first and a.kind==TREE and a.area.has_point(cell): return a
		var b:=avatar_bounds(a)
		if a.kind>=WORKER:
			if not b.grow(clampf(5/zoom,2,14)).has_point(p): continue
			var d:=b.get_center().distance_to(p)
			if d<dist:
				dist=d
				best=a
		elif dist==INF and b.end.y>depth:
			var shape:=b.grow_individual(-b.size.x*.09,-b.size.y*.18,-b.size.x*.09,0)
			if shape.has_point(p) or a.area.has_point(tile(p)):
				best=a
				depth=b.end.y
	return best

func build_hint()->String:
	var cost:Array=Sim.Industry.PRICE[special] if special else Sim.COST[place]
	var title:String=Sim.Industry.title(special,g.rules.clan) if special else Sim.NAMES[place]
	var count:=maxi(1,filtered(WORKER).size())
	if plan_mode and not Input.is_key_pressed(KEY_SHIFT): count=1
	var effect:="　升級後射程 9" if special==2 else ""
	if special==15: effect="　護盾半徑 5" if g.rules.clan else "　射程 10"
	return "%s　%d 金 %d 木　%d 人施工約 %d 秒%s"%[title,cost[0],cost[1],count,ceili(float(Sim.TIMES[place])/count),effect]

func site() -> Vector2i:
	return tile(world(point))-Vector2i(Vector2(Sim.SIZE[place])*.5)

func ellipse(center:Vector2, radius:Vector2, color:Color, width:=0.0) -> void:
	var pts:=PackedVector2Array()
	for i in 33: pts.append(center+Vector2.from_angle(TAU*i/32)*radius)
	if width>0: surface.draw_polyline(pts,color,width,true)
	else: surface.draw_colored_polygon(pts,color)

# Simulation ownership always stays player-relative. Only presentation swaps banners.
func clan_text(s:String)->String:
	if not g or not g.rules.clan or lobby.page!="" or confirm=="setup" or s=="王國邊境": return s
	if s in ["赤牙長槍","赤牙獸欄","赤牙兵營"]: return s.replace("赤牙","王國")
	return s.replace("馬廄","狼欄").replace("修道院","祭壇").replace("法師塔","巫術塔").replace("赤牙","@enemy@").replace("星鐵王國","赤牙氏族").replace("王國盾衛","狂戰士").replace("盾衛","狂戰士").replace("農民","苦工").replace("@enemy@氏族","星鐵王國").replace("@enemy@戰士","王國衛兵").replace("@enemy@","王國")

func caption(p:Vector2,s:String,size:int,color:Color,wide:=0.0) -> void:
	s=clan_text(s)
	var align:=HORIZONTAL_ALIGNMENT_CENTER if wide>0 else HORIZONTAL_ALIGNMENT_LEFT
	var w:=wide if wide>0 else -1.0
	surface.draw_string_outline(FACE,p,s,align,w,size,4,Color("121719c0"))
	surface.draw_string(FACE,p,s,align,w,size,color)

func sprite(idx:int,rect:Rect2,flip:=false,mod:=Color.WHITE) -> void:
	if flip:
		rect.size.x*=-1
	surface.draw_texture_rect_region(PEOPLE,rect,PRECT[idx],mod)

func house(idx:int,rect:Rect2,mod:=Color.WHITE) -> void:
	surface.draw_texture_rect_region(HOUSES,rect,HREG[idx],mod)

func show_house(k:int,r:Rect2,red:bool,tint:=Color.WHITE) -> void:
	if royal_style and k!=MINE and red!=g.rules.clan: Ranks.site(self,true,[0,2,1][k],r,tint)
	elif k!=MINE and red!=g.rules.clan: surface.draw_texture_rect_region(FORT,r,RED_RECT[k],tint)
	elif royal_style and k in [HALL,FARM,BARRACKS]: Royal.building(self,k,r,tint)
	else: house(k,r,tint)

func faction_icon(red:bool,worker:bool,r:Rect2):
	if royal_style and (worker or red!=g.rules.clan):
		Ranks.portrait(self,red!=g.rules.clan,11 if worker else 0,r)
	elif red!=g.rules.clan:
		var tex:AtlasTexture=(PEON if worker else ENEMY).get_frame_texture("idle_se",0) as AtlasTexture
		surface.draw_texture_rect_region(tex.atlas,r,tex.region)
	else:
		if royal_style and not worker:
			Royal.bust(self,r)
			return
		var k:=int(worker)
		var c:Array=Painted.CUTS[k][0][1]
		surface.draw_texture_rect_region(Painted.SHEETS[k],r,Rect2(c[0],c[1],c[2],c[3]))

func show_tree(v:int,r:Rect2,tint:=Color.WHITE,standing=null) -> void:
	if royal_style:
		Royal.tree(self,v,r,tint,standing)
		return
	tint*=Color(.59,.83,.74)
	if v>=3: surface.draw_texture_rect_region(GROVE,r,TREE_RECT[v-3],tint)
	else: sprite(12+v,r,false,tint)

func shadow(pt:Vector2,scale:Vector2) -> void:
	ellipse(pt+Vector2(3,-2),scale,Color("151b1140"))
	ellipse(pt+Vector2(2,-2),scale*.77,Color("18200f39"))

func draw_man(p:Sim.Piece,b:Rect2,tint:Color,pt:Vector2) -> void:
	if gait.active(self):
		if gait.combat.draw(self,p,pt,tint): return
		if p.kind==WORKER and gait.labor.draw(self,p,pt,tint): return
		if p.kind>=GUARD and p.variant in [3,4,7,10]:
			if preload("res://mounts.gd").draw(self,p,pt,tint): return
		elif gait.stride(self,p)!=Vector2i.ZERO and preload("res://march.gd").walk(self,p,pt,tint): return
	if royal_style and p.kind>=GUARD and Actions.actor(self,p,pt,tint): return
	if royal_style and (p.kind==WORKER or p.variant or p.red!=g.rules.clan):
		Ranks.unit(self,p,pt,tint)
		return
	if p.kind>=GUARD and p.variant:
		Sim.Corps.draw(self,p,pt,tint)
		return
	if royal_style and p.red==g.rules.clan and p.kind>=GUARD:
		Royal.soldier(self,p,pt,tint)
		return
	if p.red==g.rules.clan and (enhanced or p.red):
		Painted.troop(self,p,pt,tint)
		return
	var phase:=g.tick+elapsed/Sim.STEP
	var moving:=p.at!=p.prev
	var strike:=p.animation>g.tick
	var left:=p.facing.x<=0
	var bob:=sin(phase*.53+p.id)*1.2
	if moving: bob=absf(sin(phase*PI))*3.0
	b.position.y-=bob
	if p.kind==GUARD and not g.rules.clan:
		var row:=4 if p.facing.y<0 else 0
		var index:=1
		if moving: index=[0,1,2,1][g.tick%4]
		elif strike:
			index=3
			b.position+=Vector2(p.facing).normalized()*3
		sprite(row+index,b,left==(row==4),tint)
	elif p.kind==WORKER and not p.red and not g.rules.clan:
		var frame:=8
		if p.cargo: frame=10 if p.cargo_kind==TREE else 11
		elif strike: frame=9
		b.size.x=42 if frame in [8,9] else 52
		b.position.x=pt.x-b.size.x*.5
		sprite(frame,b,not left,tint)
	else:
		var dir: String=["e","se","s","se","e","ne","n","ne"][posmod(roundi(Vector2(p.facing).angle()*4/PI),8)]
		var animation:SpriteFrames=PEON if p.kind==WORKER else ENEMY
		var state:="attack" if strike else ("walk" if moving else "idle")
		if p.kind==WORKER:
			if p.cargo>0: state="wood" if p.cargo_kind==TREE else "gold"
			elif strike and p.task=="build": state="build"
		var clip:=state+"_"+dir
		var i:=floori(phase*1.6)%animation.get_frame_count(clip)
		var tex:=animation.get_frame_texture(clip,i) as AtlasTexture
		var dim:=tex.region.size*(.265 if p.kind==WORKER else .36)
		var rect:=Rect2(pt-Vector2(dim.x*.5,dim.y),dim)
		if left:
			rect.size.x*=-1
		surface.draw_texture_rect_region(tex.atlas,rect,tex.region,tint)

func fire(b:Rect2,n:int) -> void:
	var t:=g.tick+elapsed/Sim.STEP
	for i in n:
		var f:=fposmod(.137*t+i*.618,1)
		var flame:=b.position+Vector2(.22+.56*(i%3)/2.0,.64)*b.size
		flame+=Vector2(8*sin(11*f+i),-58*f)
		var r:=11*(1-f)
		if enhanced:
			surface.draw_circle(flame+Vector2(3*sin(i+t),-24*f),1.7,Color(1,.72,.14,1.-f))
			surface.draw_circle(flame,2*r,Color(1,.31,.02,.08))
		surface.draw_circle(flame+Vector2(5,-32),r*1.7,Color(.16,.13,.11,.33*(1-f)))
		surface.draw_circle(flame,r,Color(1,.21,.01,.77))
		surface.draw_circle(flame+Vector2(0,3),r*.62,Color("ffdf60"))

func draw_entity(p:Sim.Piece,hot:bool,pt:Vector2,b:Rect2) -> void:
	var chosen:=not atlas and selected.has(p.id)
	var flash:=Color(1.22,.78,.7) if enhanced else Color(1.65,.64,.52)
	if action_preview and royal_style and p.kind>=GUARD and not p.variant and Actions.lateral(p): flash=Color(1.07,.91,.86)
	var tone:=Color(1.18,1.15,1.06) if hot else Color.WHITE
	if p.flash>g.tick:
		var fade:=smoothstep(.05,1.,elapsed/Sim.STEP) if (p.kind>=WORKER and gait.active(self)) or (p.kind<=BARRACKS and refined_art()) else 0.
		tone=flash.lerp(tone,fade)
	if p.kind>=WORKER and gait.active(self):
		gait.reactions.remember(p.id,g.tick,pt,[])
	var enemy:=p.red
	var natural:=p.kind in [TREE,MINE]
	var r:=Vector2(b.size.x*.42,b.size.y*(.145 if p.kind>=WORKER else .13))
	if p.flying():
		shadow(pt,Vector2(32,10))
		var lifted:=pt-Vector2(0,78+3*sin(2.6*(g.tick*.2+elapsed)+p.id))
		surface.draw_set_transform(display_origin,0,Vector2.ONE*zoom)
		Sim.Corps.draw(self,p,pt,tone)
		if chosen or hot:
			ellipse(lifted,Vector2(54,38),RED if enemy else MINT,2.)
		if chosen or hot or p.hp<p.total:
			var meter:=Rect2(lifted-Vector2(27,44),Vector2(54,5))
			surface.draw_rect(meter.grow(1.5),INK)
			meter.size.x*=float(p.hp)/p.total
			surface.draw_rect(meter,RED if enemy else MINT)
		return
	if royal_style:
		if p.kind<WORKER or not gait.active(self): Royal.ground(self,p,pt,b.size)
	else: shadow(pt-Vector2(0,r.y*.56),r)
	if p.shield_until>g.tick and not atlas:
		ellipse(pt-Vector2(0,5),r*1.22,Color("78f9ff"),2)
	if chosen or hot:
		var c:=RED if enemy else (GOLD if natural else (Color("a2ee76") if royal_style else MINT))
		if p.kind>=WORKER and gait.active(self):
			gait.ring(self,p,pt,c)
		else:
			ellipse(pt-Vector2(0,r.y*.34),r*1.09,Color("1e302caa"),4.3)
			ellipse(pt-Vector2(0,r.y*.34),r*1.09,c,1.5 if royal_style else 2.0)
	if p.kind>=WORKER:
		draw_man(p,b,tone,pt)
		if not atlas and p.kind>=GUARD:
			if refined_art(): fronts.fighters+=1
			if not gait.active(self):
				preload("res://weapons.gd").action(self,p,pt)
				if refined_art(): Frontier.action(self,p,pt)
	elif p.kind==TREE:
		var patch:=posmod(17*p.at.x+7*p.at.y+g.land.number,5)
		var hue:Color=[Color("e2efe9"),Color("fff3cc"),Color("d3ede8"),Color.WHITE,Color("ebe8ca")][patch]
		if g.rules.biome==3: hue*=Color(.84,1.,1.35)
		var scale_tree:=.84+patch*.076
		show_tree(p.variant,Rect2(pt-Vector2(.5,1)*b.size*scale_tree,b.size*scale_tree),tone*hue,p)
	elif p.kind==MINE and enhanced and not atlas:
		show_house(MINE,b,enemy,tone*Color(.95,.96,1.))
		nature.mine(self,p,b)
	elif refined_art() and not atlas and p.kind<=BARRACKS:
		structures.draw(self,p,b,tone)
		if p.progress<1:
			caption(Vector2(pt.x-65,b.position.y-21),"施工 %d%%"%floori(p.progress*100),13,CREAM,130)
	elif refined_art() and p.kind==FARM and p.variant in Frontier.SPECIAL:
		var stage:=Frontier.stage(p.progress,float(p.hp)/p.total)
		Frontier.site(self,p.variant,enemy!=g.rules.clan,stage,b,tone,p.progress<1 and fronts.builders.has(p.id))
		if not atlas and p.progress<1: caption(Vector2(pt.x-65,b.position.y-21),"施工 %d%%"%floori(p.progress*100),13,CREAM,130)
		if stage==3: Frontier.scorch(self,b,p.variant,enemy!=g.rules.clan,p.hp<p.total*.3)
	elif action_preview and royal_style and p.variant==0 and not natural and p.progress<1:
		Actions.worksite(self,p,b,tone)
		if not atlas: caption(Vector2(pt.x-65,pt.y-12),"施工 %d%%"%floori(p.progress*100),14,CREAM,130)
	elif p.progress<1 and royal_style and p.red==g.rules.clan and not (p.kind==FARM and p.variant):
		Royal.construction(self,p,b,tone)
		if not atlas: caption(Vector2(pt.x-65,pt.y-12),"施工 %d%%"%floori(p.progress*100),14,CREAM,130)
	elif p.progress<1 and royal_style:
		Ranks.rising(self,p,b,tone)
		if not atlas: caption(Vector2(pt.x-65,pt.y-12),"施工 %d%%"%floori(p.progress*100),14,CREAM,130)
	elif p.progress<1:
		var h:=b.size.x*.7
		var frame:=Rect2(b.position.x,b.end.y-h,b.size.x,h)
		if enemy!=g.rules.clan: surface.draw_texture_rect_region(FORT,frame,Rect2(629,946,307,290))
		else: house(4,frame)
		if p.progress>.3:
			var stage:=Color(1,1,1,(p.progress-.3)*1.4)
			if p.kind==FARM and p.variant: Sim.Industry.render(self,p.variant,b,stage)
			else: show_house(p.kind,b,enemy,stage)
		if not atlas: caption(Vector2(pt.x-65,pt.y-12),"施工 %d%%"%floori(p.progress*100),14,CREAM,130)
	else:
		if action_preview and royal_style and p.red==g.rules.clan and p.kind==FARM and p.variant==0 and p.hp<p.total*.72:
			Actions.cottage(self,4 if p.hp<p.total*.36 else 3,b,tone)
		elif action_preview and royal_style and not natural and p.variant==0 and p.hp<p.total*.6:
			Actions.Motion.site(self,p.kind,enemy!=g.rules.clan,3,b,tone)
		elif p.kind==FARM and p.variant and enemy: Sim.Industry.render(self,p.variant,b,tone,true)
		elif p.kind==FARM and p.variant: Sim.Industry.render(self,p.variant,b,tone)
		elif p.kind==HALL and p.variant: Sim.Industry.render(self,-p.variant,b,tone,p.red)
		else: show_house(p.kind,b,enemy,tone*(Color(.95,.96,1.) if not enemy else Color.WHITE))
		if enhanced and not atlas and not natural and not (royal_style and enemy==g.rules.clan and p.kind in [HALL,BARRACKS]) and p.hp>=p.total*.62 and (p.kind in [HALL,BARRACKS] or p.kind==FARM and p.variant in [1,4,9,10]):
			Painted.life(self,Vector2(b.get_center().x,b.position.y+b.size.y*.25),g.tick*Sim.STEP+elapsed,enemy!=g.rules.clan,p.kind)
		if not natural and p.hp < p.total*.62: fire(b,12 if p.hp<p.total*.3 else 6)
	if chosen and p.kind<=BARRACKS and p.progress>=1 and p.rally!=Sim.INVALID and not (p.kind==HALL and p.resource):
		surface.draw_dashed_line(pt,loc(p.rally),MINT,2,7)
		var flag:=loc(p.rally)
		surface.draw_circle(flag,5,MINT)
		surface.draw_line(flag,flag-Vector2(0,46),CREAM,3)
		surface.draw_colored_polygon(PackedVector2Array([flag-Vector2(0,45),flag+Vector2(26,-36),flag-Vector2(0,27)]),MINT)
	if p.banner:
		var flag:Color=Sim.Coalition.COLORS[p.banner]
		ellipse(pt-Vector2(0,4),r,flag,2)
		if not atlas and (hot or p.kind==FARM): caption(b.position-Vector2(0,18),Sim.Coalition.NAMES[p.banner],14,flag,b.size.x)
	if enemy and p.kind==RAIDER and not atlas and p.task in Sim.Opponent.FIELD and (not classic or hot):
		caption(Vector2(pt.x-28,b.position.y-13),Sim.Opponent.LABEL[p.task],14,Color("ffbc84"),56)
	# In a close formation, full bars would overlap the boots of the preceding row.
	var show_selected:=chosen and not natural and (not royal_style or selected.size()==1 or p.kind<WORKER)
	var researching:=g.research.busy(p)
	if not atlas and (researching or (p.hp<p.total and not natural) or show_selected or hot or p.queue or p.progress<1):
		var small:=enhanced and p.kind>=WORKER
		var w:=46 if small else (46 if p.kind>=WORKER else 86)
		var bar:=Rect2(pt.x-w*.5,maxf(world(FIELD.position).y+6,b.position.y-6),w,4 if small else 6)
		var f:=float(p.hp)/p.total
		if researching: f=g.research.fraction(g,p)
		elif p.queue:
			var delay:int=Sim.Corps.duration(g,p,p.first_role())
			f=float(p.trained)/(5*delay)
		elif p.progress<1: f=p.progress
		if refined_art() and p.kind>=WORKER:
			fronts.reserve(p.variant if p.kind>=GUARD else 11,pt,clampf(f,0,1),RED if enemy else Color("98e94a"),hot or show_selected)
			return
		if refined_art() and p.kind==FARM and p.variant in Frontier.SPECIAL: bar.position.y-=9
		surface.draw_rect(bar.grow(1.5),INK)
		bar.size.x*=clampf(f,0,1)
		surface.draw_rect(bar,GOLD if researching or p.progress<1 or p.queue or natural else (RED if enemy else Color("7edc40")))

func terrain(r:Rect2) -> void:
	surface.draw_texture_rect(ground_layer.get_texture(),r,false)

func highlands() -> void:
	for low:bool in [false,true]:
		var features:=g.land.cliffs if low else g.land.ridges
		var regions:=SCARPS if low else PEAKS
		for i in features.size():
			var rect:Rect2i=features[i]
			var width:=rect.size.x*CELL.x+10
			var h:=width*(.35 if low else .55)
			var point_base:=Vector2(rect.position.x+rect.size.x*.5,rect.end.y)*CELL
			shadow(point_base-Vector2(0,13),Vector2(width*.47,19 if low else 28))
			surface.draw_texture_rect_region(HIGHLANDS,Rect2(point_base-Vector2(width*.5,h-6),Vector2(width,h)),regions[i%2])
	if enhanced and not atlas:
		for rect:Rect2i in g.land.cliffs:
			var ledge:=rect.end.y
			for x in range(rect.position.x,rect.end.x):
				if not g.land.water.has(Vector2i(x,ledge)): continue
				var falls:=loc(Vector2i(x,ledge))
				for lane in 15:
					var phase:=fposmod((g.tick*Sim.STEP+elapsed)*1.6+lane*.37,1.)
					var spray:=falls+Vector2(lane*2-14,0)
					surface.draw_line(spray-Vector2(0,39),spray,Color(.25,.68,.8,.68),2.4,true)
					surface.draw_line(spray-Vector2(0,39-32*phase),spray-Vector2(0,32-32*phase),Color(.85,.96,1.,.84),2,true)
					surface.draw_circle(spray-Vector2(0,phase*4),phase*4,Color(.86,.97,1.,1.-phase))
				break
	for ruin in g.land.ruins:
		if ruin in g.claimed: continue
		var base:=loc(ruin)
		Ranks.site(self,false,15,Rect2(base-Vector2(27,42),Vector2(54,48)),Color.WHITE)
		surface.draw_circle(base-Vector2(0,32),4,GOLD)
	if g.land.bridge.has_area():
		var center:=loc(g.land.bridge.get_center())
		if g.bridge_job: caption(center-Vector2(75,56),"施工 %d%%"%[g.deck_progress*5],16,GOLD,150)
		if g.broken:
			for d in [-1,1]:
				Ranks.site(self,false,15,Rect2(center+Vector2(d*60-24,-22),Vector2(48,42)),Color("a9a4a1"))
			caption(center-Vector2(86,0),"斷橋　60 木",15,GOLD,172)
			return
		shadow(center+Vector2(0,25),Vector2(88,27))
		surface.draw_texture_rect_region(HIGHLANDS,Rect2(center-Vector2(96,42),Vector2(192,101)),DECKS[g.land.bridge_variant])

func scenery() -> void:
	var view:=Rect2(world(FIELD.position),FIELD.size/zoom).grow(100)
	var flow_time:=g.tick*Sim.STEP+elapsed
	var animate:=enhanced and not atlas and zoom>.49
	if animate: nature.meadow(self,view,flow_time)
	for pos in g.land.grass:
		if not atlas and not view.has_point(loc(pos)): continue
		var size:=Vector2(38,24) if pos.x%2==0 else Vector2(27,22)
		var bounds:=Rect2(loc(pos)-size*.5,size)
		if pos.y%3: surface.draw_texture_rect_region(DETAILS,bounds,Rect2(945,647,303,269))
		else: surface.draw_texture_rect_region(GROVE,bounds,Rect2(17,792,333,244))
		var flowers:=posmod(pos.x*13+pos.y*7,4)==0
		if animate:
			nature.tuft(self,loc(pos),pos.x*11+pos.y,flow_time,flowers)
			if flowers: Painted.wild(self,loc(pos),flow_time,pos.x*11+pos.y)
		elif not atlas and flowers:
			for i in 6:
				var bud:=loc(pos)+Vector2(sin(i*3.54+pos.y)*16,cos(i*2.7)*9)
				surface.draw_line(bud+Vector2(-2,4),bud,Color("597826"),1.6)
				surface.draw_circle(bud,1.7,Color("ffd57e") if i%2 else Color("fff6d2"))
	for pos in g.land.rocks:
		if not atlas and not view.has_point(loc(pos)): continue
		var size:=Vector2(63,44)*(.73+posmod(pos.x*7+pos.y,7)*.076)
		var r:=Rect2(loc(pos)-size*Vector2(.5,.8),size)
		if pos.y%4==0: surface.draw_texture_rect_region(GROVE,Rect2(r.position-Vector2(0,34),Vector2(78,84)),Rect2(20,371,323,341))
		elif pos.x%2: surface.draw_texture_rect_region(GROVE,r,Rect2(740,440,326,232))
		else: surface.draw_texture_rect_region(DETAILS,r,Rect2(634,640,292,270))
	for v:Vector2i in g.land.water:
		if not atlas and not view.has_point(loc(v)): continue
		if animate and not g.land.river.has(v) and (v.x*29+v.y*7)%19==0:
			var cycle:=fposmod(flow_time+v.x*.7+v.y*.29,5.)
			for j in 3:
				var age:=(cycle-j*.29)/1.86
				if age<=0. or age>=1.: continue
				var c:=loc(v)+Vector2(0,age*3.)
				var pts:=PackedVector2Array()
				for k in 17: pts.append(c+Vector2.from_angle(TAU*k/16.)*Vector2(13,6.5)*age)
				surface.draw_polyline(pts,Color(.74,.96,1.,.46*sin(PI*age)),1.1,true)
		if not atlas and (v.x+3*v.y)%4==0 and not g.land.water.has(v+Vector2i.DOWN) and not g.land.bridge.grow(1).has_point(v):
			nature.tuft(self,loc(v)+Vector2(0,10),v.x*11+v.y,flow_time if animate else 0.,false,true)
		if (v.x*31+v.y*23)%5==0 and (atlas or view.has_point(loc(v))) and not g.land.water.has(v+Vector2i.UP):
			surface.draw_texture_rect_region(DETAILS,Rect2(loc(v)-Vector2(19,28),Vector2(38,26)),Rect2(634,640,292,270))
	highlands()
	for red in [false,true]:
		if red and (g.conquered or not g.keep_found): continue
		var base:Sim.Map.Village=g.land.red if red else g.land.blue
		var at:=loc(base.center+Vector2i(5*base.side,1))
		var emblem:=Rect2(805,726,191,344) if red!=g.rules.clan else Rect2(456,727,164,343)
		surface.draw_texture_rect_region(GROVE,Rect2(at-Vector2(18,85),Vector2(43,86)),emblem)

func refresh_actors() -> void:
	var stamp:=Vector4i(g.tick,g.uid,g.things.size(),g.sight.revision*8+int(preview)*4+int(action_preview and royal_style)*2+int(gait.active(self)))
	if stamp==sorted_at: return
	sorted_at=stamp
	actors=[]
	for actor:Sim.Piece in g.things.values():
		if g.seen(actor) or (preview and not actor.red): actors.append(actor)
	if not preview:
		for memory:Sim.Piece in g.known.values():
			if not g.sight.sees(memory.area): actors.append(memory)
	actors.sort_custom(func(a,b):
		if a.flying()!=b.flying(): return b.flying()
		var ay:float=a.at.y+.5 if a.kind>=WORKER else a.area.end.y
		var by:float=b.at.y+.5 if b.kind>=WORKER else b.area.end.y
		if ay!=by: return ay<by
		# Godot sort_custom is unstable. Give overlapping crowns on the same
		# row a fixed order even when moving units or fog change the actor list.
		if a.at.x!=b.at.x: return a.at.x<b.at.x
		return a.id<b.id)

	# Only change the overlap with the object being worked on. Side workers
	# and the heads of their tools belong in front of fences and branches.
	if action_preview and royal_style:
		var articulated:=gait.active(self)
		for worker:Sim.Piece in g.forces.values():
			if worker.kind!=WORKER: continue
			var target:Sim.Piece
			if articulated and worker.task=="return" and worker.cargo:
				# Keep a fresh load clear of branches during the first stride.
				target=g.things.get(worker.resource)
				if not target or target.near(worker.prev)>2: continue
			elif worker.task=="gather" and worker.work:
				target=g.things.get(worker.resource)
			elif articulated and gait.labor.finishing.has(worker.id):
				target=g.things.get(gait.labor.finishing[worker.id])
			elif articulated and worker.task=="build" and worker.work:
				target=g.things.get(worker.target)
			if not target: continue
			if not articulated and (target.kind!=TREE or worker.red!=g.rules.clan): continue
			if worker.at.x>=target.at.x and worker.at.x<target.area.end.x: continue
			var order:=actors.find(worker)
			var cover:=actors.find(target)
			if order>=0 and cover>order:
				actors.remove_at(order)
				actors.insert(cover,worker)

func missiles() -> void:
	for shot:Array in g.shots:
		var age:float=g.tick+elapsed/Sim.STEP-shot[2]
		var launch:Vector3=gait.combat.flight(self,shot) if gait.active(self) else Vector3.ZERO
		if age<launch.z: continue
		var t:=clampf((age-launch.z)/(shot[3]-launch.z),0,1)
		var a:=loc(shot[0])-Vector2(0,74 if shot[7]==Sim.Corps.AIR else (53 if shot[7]==4 else 36))
		if launch.z>0.: a=loc(shot[0])+Vector2(launch.x,launch.y)
		var victim:Sim.Piece=g.forces.get(shot[5])
		var b:=loc(shot[1])-Vector2(0,75 if victim and victim.flying() else 25)
		var rise:=70. if shot[7]==4 else (7. if launch.z>0. else 18.)
		var pt:=a.lerp(b,t)-Vector2(0,4*rise*t*(1-t))
		if not g.sight.visible(tile(pt+Vector2(0,24))): continue
		var d:=(b-a-Vector2(0,4*rise*(1-2*t))).normalized()
		if shot[7] in [1,8,Sim.Corps.AIR]:
			surface.draw_line(pt-d*19,pt,INK,4,true)
			surface.draw_line(pt-d*18,pt,Color("ebd19b"),1.8,true)
			surface.draw_colored_polygon([pt+d*4,pt-d*5+d.orthogonal()*3,pt-d*5-d.orthogonal()*3],Color.WHITE)
		else:
			var color:=Color("ffaa42") if shot[7]==4 else Color("ff8244" if shot[4]!=g.rules.clan else "78deff")
			if not trails.has(color):
				var trail:=Ink.new()
				for i in 5: trail.disc(Vector2(-5*i,0),8-i,Color(color,.33-i*.05))
				trail.disc(Vector2.ZERO,6,INK if shot[7]==4 else Color.WHITE)
				trails[color]=trail
			if d==Vector2.ZERO:
				for i in 5: surface.draw_circle(pt,8-i,Color(color,.33-i*.05))
				surface.draw_circle(pt,6,INK if shot[7]==4 else Color.WHITE)
			else: trails[color].draw(surface,pt,d.angle())
			surface.draw_circle(pt-Vector2(1,2),3,color)

func draw_world() -> void:
	weapon_shapes.clear()
	surface=field
	surface.draw_set_transform(display_origin,0,Vector2.ONE*zoom)
	scenery()
	g.works.draw_roads(self)
	for cell:Vector2i in tiles.clearings:
		# Leave the middle clear so a column can be read between the stumps.
		if not g.sight.visible(cell) or g.graph.open(cell):
			var shift:=Vector2(-4 if (cell.x+cell.y)%3==0 else 17,6)
			sprite(15,Rect2(loc(cell)+shift-Vector2(10,8),Vector2(23,17)))
	if not atlas: CommandHud.patrol_flags(self)
	for e in g.effects:
		if e.style=="impact" or not g.sight.sees(e.area): continue
		var t:float=(g.tick+elapsed/Sim.STEP-e.age)/e.life
		if t>=1: continue
		var base:Vector2=Vector2(e.area.position.x+e.area.size.x*.5,e.area.end.y)*CELL
		var fade:=Color(1,1,1,minf(1,3*(1-t)))
		if e.style=="timber" and not atlas:
			var lean:=pow(t,2.)*1.52*(-1 if e.pos.x%2 else 1)
			surface.draw_set_transform(display_origin+base*zoom,lean,Vector2.ONE*zoom)
			show_tree(e.variant,Rect2(-53,-118,106,118),fade)
			surface.draw_set_transform(display_origin,0,Vector2.ONE*zoom)
		if e.style=="stump": sprite(15,Rect2(base-Vector2(24,32),Vector2(48,34)),false,fade)
		if e.style=="ruin":
			if e.kind==MINE and enhanced and not atlas:
				nature.exhausted(self,base,t*e.life*Sim.STEP)
				continue
			if refined_art() and not atlas and e.kind<=BARRACKS and e.has("site_id"):
				structures.ruin(self,e,base,t)
				continue
			if not atlas:
				for i in 10:
					var debris:=base+Vector2((i-5)*14,-42*sin(PI*t)*(1+.6*sin(i)))
					surface.draw_circle(debris,4*(1-t)+1,Color(.48,.37,.27,1-t))
			var w:float=e.area.size.x*32
			if refined_art() and e.kind==FARM and e.get("variant",0) in Frontier.SPECIAL:
				Frontier.site(self,e.variant,e.red!=g.rules.clan,4,Rect2(base-Vector2(74,132),Vector2(148,132)),fade)
			elif action_preview and royal_style and e.kind==FARM and e.red==g.rules.clan and not e.get("variant",0):
				Actions.cottage(self,5,Rect2(base-Vector2(74,132),Vector2(148,132)),fade)
			elif action_preview and royal_style and e.kind<=BARRACKS and not e.get("variant",0):
				Actions.Motion.site(self,e.kind,e.red!=g.rules.clan,4,Rect2(base-Vector2(w*.5,w*.78),Vector2(w,w*.78)),fade)
			elif royal_style: Ranks.site(self,e.red!=g.rules.clan,15,Rect2(base.x-w*.5,base.y-w*.68,w,w*.68),fade)
			else: house(5,Rect2(base.x-w*.5,base.y-w*.68,w,w*.68),fade)
		if e.style=="fall":
			if gait.active(self):
				gait.reactions.fall(self,e,t)
				continue
			if e.kind>=GUARD and e.get("variant",0)==Sim.Corps.AIR:
				var impact:=loc(e.pos)-Vector2(0,78*(1-t*t))
				var roll:=t*t*1.23*(-1 if e.red else 1)
				surface.draw_set_transform(display_origin+impact*zoom,roll,Vector2.ONE*zoom)
				Sim.Corps.airship(surface,e.red!=g.rules.clan,Rect2(-50,-32,100,65),fade)
				surface.draw_set_transform(display_origin,0,Vector2.ONE*zoom)
				continue
			if not gait.active(self): ellipse(base,Vector2(22,7),Color(.17,.1,.08,.5*(1-t)))
			if Actions.falling(self,e,loc(e.pos),t,fade): continue
			var body:=Rect2(base-Vector2(30,28),Vector2(60,32))
			if e.kind>=GUARD and e.get("variant",0):
				Sim.Corps.draw(self,e,base,fade,true)
			elif e.red!=g.rules.clan:
				var frames:SpriteFrames=PEON if e.kind==WORKER else ENEMY
				var tex:=frames.get_frame_texture("fall_se",mini(3,int(t*9))) as AtlasTexture
				surface.draw_texture_rect_region(tex.atlas,body,tex.region,fade)
			else: Painted.troop(self,e,base,fade,true)
	fronts.begin(g)
	marked.clear()
	precise_cut=single_cut(Input.is_key_pressed(KEY_SHIFT))
	hovered=pick(world(point),precise_cut,hall_selected()) if not atlas and place<0 and FIELD.has_point(point) else null
	var visible_world:=Rect2(Vector2.ZERO,WORLD) if atlas else Rect2(world(FIELD.position),FIELD.size/zoom)
	var bounds:=visible_world.grow(310.)
	# Canvas lights are culled per CanvasItem, not per draw command. In a
	# lit battle give each visible actor its own bounds, in painter order.
	var lit:=fx.visible and fx.lights.any(func(l):return l.enabled)
	var previous:=on_screen.size()
	on_screen.clear()
	for p:Sim.Piece in actors:
		if not bounds.has_point(loc(p.at)): continue
		var pt:=foot(p)
		var rect:=bounds_at(p,pt)
		if not visible_world.intersects(rect): continue
		if lit: on_screen.append([p,pt,rect])
		else: paint_actor(p,pt,rect)
	for i in range(on_screen.size(),previous): layers[i].hide()
	if on_screen.is_empty():
		finish_field()
		foreground.hide()
	else:
		for i in on_screen.size():
			if i==layers.size():
				var layer:=Node2D.new()
				layer.draw.connect(paint_layer.bind(i))
				layers.append(layer)
				field.add_child(layer)
			layers[i].show()
			layers[i].queue_redraw()
		foreground.show()
		foreground.queue_redraw()
	surface=self

var on_screen:=[]
var layers:Array[Node2D]=[]
var foreground:=Node2D.new()
var marked:={}
var hovered:Sim.Piece
var precise_cut:=false

func paint_layer(i:int) -> void:
	if i>=on_screen.size(): return
	surface=layers[i]
	surface.draw_set_transform(display_origin,0,Vector2.ONE*zoom)
	var entry:Array=on_screen[i]
	paint_actor(entry[0],entry[1],entry[2])
	surface=self

func paint_actor(p:Sim.Piece,pt:Vector2,rect:Rect2) -> void:
	var hot:=hovered
	draw_entity(p,p==hot,pt,rect)
	if atlas: return
	if p.kind>=WORKER and (p==hot or p.id in selected):
		marked[p]=rect.get_center()
	elif p.kind<WORKER:
		for unit in marked:
			if rect.has_point(marked[unit]):
				var c:Vector2=marked[unit]
				var ink:=RED if unit.red else MINT
				surface.draw_circle(c,10/zoom,INK)
				surface.draw_arc(c,9/zoom,0,TAU,18,ink,2/zoom,true)
				surface.draw_circle(c,4/zoom,ink)

func paint_foreground() -> void:
	surface=foreground
	surface.draw_set_transform(display_origin,0,Vector2.ONE*zoom)
	finish_field()

func finish_field() -> void:
	var hot:=hovered
	var precise:=precise_cut
	if precise and hot and hot.kind==TREE:
		var plot:=Rect2(Vector2(hot.area.position)*CELL,Vector2(hot.area.size)*CELL)
		surface.draw_rect(plot,Color(MINT,.16))
		surface.draw_rect(plot,MINT,false,1.5/zoom)
	missiles()
	if refined_art(): fronts.finish(self)
	for e in g.effects:
		if not g.sight.sees(e.area): continue
		if e.style!="value": continue
		var progress:float=(g.tick+elapsed/Sim.STEP-e.age)/e.life
		if progress<1:
			var origin:=loc(e.pos)
			if e.kind<=BARRACKS: origin=loc(e.area.get_center())
			var at:=origin-Vector2(50,42+30*progress)
			if enhanced and e.label.begins_with("−"):
				# Reserve a lane above the helmet and clear it before the next swing.
				if progress>.54 or atlas: continue
				var lane:int=posmod(e.pos.x+e.pos.y,2)
				at.y=origin.y-89-lane*14-progress*34
				if action_preview and royal_style and e.kind>=GUARD and absi(e.facing.x)>absi(e.facing.y):
					at.x-=signi(e.facing.x)*(64+progress*22)
					at.y=origin.y-58-progress*34
				if refined_art() and not fronts.number(at): continue
				var tint:=Color("ffe897") if e.red else Color("ffbaa0")
				tint.a=clampf((.54-progress)*5,0,1)
				caption(at,e.label,13,tint,100)
			elif refined_art() and e.kind>=GUARD and e.label.begins_with("＋"):
				if progress<.68 and not atlas:
					at.y=origin.y-91-24*progress
					caption(at,e.label,13,Color(e.tint,clampf((.68-progress)*4.,0,1)),100)
			else:
				caption(at,e.label,17,e.tint,100)
	surface=self

func draw_slots():
	if not show_guide or atlas or place>=0 or help or confirm!="" or pan or down or not FIELD.has_point(point): return
	if action not in ["move","attack","patrol"] and not (action=="" and Input.is_key_pressed(KEY_SHIFT)): return
	var goal:=tile(world(point))
	if action!="move" and pick(world(point))!=null: return
	var troops:Array[Sim.Piece]=[]
	for id in selected:
		var p:Sim.Piece=g.forces.get(id)
		if p and not p.banner and not p.red and (p.kind==GUARD or p.kind==WORKER and action in ["move",""]): troops.append(p)
	if not troops: return
	if g.sight.visible(goal) and not g.graph.open(goal):
		var x:=loc(goal)
		draw_line(x-Vector2(8,8),x+Vector2(8,8),RED,3,true)
		draw_line(x-Vector2(-8,8),x+Vector2(-8,8),RED,3,true)
		return
	var cells:=g.layout(troops,goal,true)
	for i in cells.size():
		if not g.land.bounds.has_point(cells[i]): continue
		var c:=loc(cells[i])
		var tint:=GOLD if Sim.Corps.REACH[troops[i].variant]>1 else MINT
		ellipse(c,Vector2(10,6),INK)
		ellipse(c,Vector2(9,5),tint,1.8)
		if action=="attack": draw_circle(c,2.8,RED)

func draw_overlay() -> void:
	draw_set_transform(display_origin,0,Vector2.ONE*zoom)
	if not preview: draw_texture_rect(mist.paint(g.sight),Rect2(Vector2.ZERO,WORLD),false)
	CommandHud.pulses(self,false)
	# Keep the collection marker above the canopy and the workers.
	for id in selected:
		var hall:Sim.Piece=g.forces.get(id)
		if not hall or hall.red or hall.banner or hall.kind!=HALL or not hall.resource: continue
		var job:=rally_job(hall)
		if not job: continue
		var flag:=loc(hall.rally)
		var tone:=GOLD if job=="採金" else MINT
		draw_dashed_line(foot(hall),flag,tone,2./zoom,7./zoom)
		draw_set_transform(display_origin+flag*zoom)
		draw_circle(Vector2.ZERO,15.,INK)
		draw_arc(Vector2.ZERO,14.,0.,TAU,32,tone,1.6,true)
		icon("gold" if job=="採金" else "wood",Vector2.ZERO)
		draw_set_transform(display_origin,0,Vector2.ONE*zoom)
	draw_slots()
	for id in selected:
		var p:Sim.Piece=g.forces.get(id)
		if not p or p.red or p.banner or p.goal==Sim.INVALID or p.waypoints.is_empty(): continue
		var leg:=0
		for d in [[p.goal,p.column,p.task]]+p.waypoints:
			leg+=1
			var to:=loc(d[0])
			var tone:=RED if d.size()==3 and d[2]=="advance" else (GOLD if d.size()==3 and d[2]=="aid" else MINT)
			if not atlas:
				draw_circle(to,10/zoom,INK)
				text(to+Vector2(-14,5)/zoom,str(leg),maxi(10,int(14/zoom)),tone,28/zoom)
			draw_arc(to,10/zoom,0,TAU,20,tone,1.5/zoom)
		break
	if not atlas and tag_time>0: ellipse(tag_pos,Vector2(24,13)*(1.2-tag_time),MINT,2)
	for i in g.plans.size():
		var job:Dictionary=g.plans[i]
		var area:=Rect2(Vector2(job.at)*CELL,Vector2(Sim.SIZE[job.kind])*CELL)
		draw_rect(area,Color("3485bc66"))
		draw_rect(area,Color("a9defd"),false,2)
		var pos:=area.get_center()+Vector2(-area.size.x*.5,6)
		draw_string_outline(FACE,pos,str(i+1)+"  "+g.plan_name(job),HORIZONTAL_ALIGNMENT_CENTER,area.size.x,17,5,INK)
		text(pos,str(i+1)+"  "+g.plan_name(job),17,CREAM,area.size.x)
	if not atlas and special==14 and place>=0:
		g.works.preview(self)
	elif not atlas and place>=0 and FIELD.has_point(point):
		var corner:=site()
		var queued:=plan_mode or Input.is_key_pressed(KEY_SHIFT)
		var reason:=Builder.problem(self,corner,queued)
		var tint:=MINT if reason.is_empty() else RED
		var area:=Rect2(Vector2(corner)*CELL,Vector2(Sim.SIZE[place])*CELL)
		if special in [2,15]:
			var radius:=9 if special==2 else (5 if g.rules.clan else 10)
			ellipse(area.get_center(),CELL*radius,Color(tint,.78),2/zoom)
		draw_rect(area,Color(tint,.48))
		for c in g.cells(Rect2i(corner,Sim.SIZE[place])):
			draw_rect(Rect2(Vector2(c)*CELL,CELL),Color(INK,.31),false)
		if special: Sim.Industry.render(self,special,avatar_bounds(Sim.Piece.new(0,place,corner,Sim.SIZE[place])),Color(tint,.74))
		else: show_house(place,avatar_bounds(Sim.Piece.new(0,place,corner,Sim.SIZE[place])),false,Color(tint,.74))
		draw_rect(area,tint,false,2.2/zoom)
		draw_set_transform(Vector2.ZERO)
		Builder.marker(self,area,reason,queued)
	draw_set_transform(Vector2.ZERO)
	if not atlas and down and place<0 and point.distance_to(start)>6:
		var box:=Rect2(start,point-start).abs()
		draw_rect(box,Color("92ffae39"))
		draw_rect(box,MINT,false,1.5)


func panel(rect:Rect2,bg:=INK,edge:=Color("b9945d"),rad:=6) -> void:
	var style:=StyleBoxFlat.new()
	style.bg_color=bg
	style.border_color=edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(rad)
	style.shadow_color=Color("0b0f1550")
	style.shadow_size=3
	style.shadow_offset=Vector2(0,2)
	draw_style_box(style,rect)

func text(pos:Vector2,s:String,size:int,c:=CREAM,w:=0.0) -> void:
	s=clan_text(s)
	if label_scale!=100 and size<=24:
		var adjusted:=maxi(10,roundi(size*label_scale*.01))
		while adjusted>size and w>0 and FACE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,adjusted).x>w: adjusted-=1
		size=adjusted
	draw_string(FACE,pos,s,HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,
		w if w>0 else -1.0,size,c)

func button(rect:Rect2,title:String,key:String,hint:="",active:=false,sz:=16) -> void:
	var hot:=rect.has_point(point)
	panel(rect,Color("835022") if active else (Color("30516a") if hot else Color("142637f8")),
			GOLD if hot or active else Color("997e55"))
	text(Vector2(rect.position.x,rect.get_center().y+sz*.38),title,sz,GOLD if hot else CREAM,rect.size.x)
	zones.append([rect,key])
	if hot: hover=hint

func icon(k:String,c:Vector2) -> void:
	var gold:=Color("ffdf91")
	var paths:=[]
	match k:
		"gold":
			for j in [Vector2(-5,4),Vector2(6,4),Vector2(.5,-3)]:
				draw_colored_polygon(PackedVector2Array([c+j+Vector2(-7,3),c+j+Vector2(-4,-4),c+j+Vector2(4,-4),c+j+Vector2(7,3)]),Color("eda928"))
				draw_line(c+j+Vector2(-4,-3),c+j+Vector2(4,-3),gold,3,true)
		"wood":
			for j in [Vector2(-5,-3),Vector2(3,3)]:
				draw_line(c+j+Vector2(-6,5),c+j+Vector2(8,-6),Color("b96e33"),9,true)
				draw_circle(c+j+Vector2(-6,5),5,Color("f7c884"))
				draw_circle(c+j+Vector2(-6,5),2,Color("a4602a"))
		"pop":
			for x in [-6,6]:
				draw_circle(c+Vector2(x,-5),4.5,gold)
				ellipse(c+Vector2(x,5),Vector2(5.6,5),gold)
		"move": paths=[[[-11,12],[10,-10]], [[-6,-10],[10,-10],[10,6]]]
		"attack":
			paths=[[[-12,12],[11,-11],[8,-4]],[[-12,3],[-3,12]],[[12,12],[-11,-11],[-8,-4]],[[3,12],[12,3]]]
		"hold": paths=[[[-11,-9],[0,-13],[11,-9],[9,5],[0,13],[-9,5],[-11,-9]],[[0,-7],[0,7]]]
		"stop": draw_rect(Rect2(c-Vector2(9,9),Vector2(18,18)),gold)
		"build":
			paths=[[[-10,12],[5,-5]],[[-3,-11],[11,1],[8,5],[-7,-7],[-2,-11]]]
		"work":
			paths=[[[-10,11],[6,-7]],[[-8,-12],[1,-11],[11,-2],[13,6]]]
		"star":
			var points:=PackedVector2Array()
			for i in 8:
				points.append(c+Vector2.from_angle(i*PI/4.0)*Vector2(13,16)*(1 if i%2==0 else .28))
			draw_colored_polygon(points,CREAM)
	for part in paths:
		var line:=PackedVector2Array()
		for pos in part: line.append(c+Vector2(pos[0],pos[1]))
		draw_polyline(line,gold,3,true)

func map_to_overview(p:Vector2) -> Vector2: return MAP.position+MAP.size*p/WORLD

var dots:=preload("res://map_dots.gd").new()
func hud_map() -> void:
	panel(MAP.grow(5))
	terrain(MAP)
	draw_rect(MAP,Color("19251a64"))
	for rect:Rect2i in g.land.ridges+g.land.cliffs:
		draw_rect(Rect2(map_to_overview(Vector2(rect.position)*CELL),MAP.size*Vector2(rect.size)/g.land.side),Color("908579"))
	if g.land.bridge.has_area() and not g.broken:
		draw_rect(Rect2(map_to_overview(loc(g.land.bridge.get_center()))-Vector2(5,2),Vector2(10,4)),GOLD)
	for cell:Vector2i in tiles.clearings:
		draw_rect(Rect2(map_to_overview(Vector2(cell)*CELL),MAP.size*CELL*2./WORLD),Color("b48a4c"))
	for a:Sim.Piece in actors:
		var pos:=map_to_overview(foot(a))
		if a.kind==TREE: dots.dot(self,pos,1.65 if g.land.side==Sim.Map.SIDE else 3,Color("23572d"))
		else:
			var color:Color=Sim.Coalition.COLORS[a.banner] if a.banner else Color("ff6543") if a.red else (Color("ffe465") if a.kind==MINE else Color("6dbfff"))
			dots.dot(self,pos,4 if a.kind<WORKER else 2.6,INK)
			dots.dot(self,pos,3 if a.kind<WORKER else 1.9,color)
	dots.flush(self)
	draw_texture_rect(mist.paint(g.sight),MAP,false)
	var ally=Sim.Coalition.wing(g)
	if ally and ally.get("directive",0) in [3,4,5]:
		var mark:=map_to_overview(loc(ally.point))
		draw_arc(mark,6+sin(g.tick*.6),0,TAU,20,MINT,2,true)
	for id in selected:
		var u:Sim.Piece=g.forces.get(id)
		if not u or u.red or u.banner or u.goal==Sim.INVALID or u.task not in ["advance","move","patrol","aid"]: continue
		for leg in [[u.goal,u.column,u.task]]+u.waypoints:
			var pos:=map_to_overview(loc(leg[0]))
			var tone:=RED if leg.size()>2 and leg[2]=="advance" else (GOLD if leg.size()>2 and leg[2]=="aid" else MINT)
			draw_circle(pos,2.6,tone)
		break
	if g.rules.mission:
		var objective:=map_to_overview(loc(g.chapter.point(g)))
		draw_arc(objective,6+sin(g.tick*.65),0,TAU,24,GOLD,2,true)
	draw_rect(Rect2(map_to_overview(world(FIELD.position)),MAP.size*FIELD.size/WORLD/zoom),CREAM,false,1.5)
	CommandHud.pulses(self,true)
	zones.append([MAP.grow(6),"map"])

func hud_selection() -> void:
	if builder_page:
		Builder.draw(self,true)
		return
	panel(Rect2(204,614,478,96),Color("0c1b2bf7"))
	if selected.is_empty():
		text(Vector2(224,652),"河谷守望",22,GOLD)
		text(Vector2(224,685),"農民 %d　　軍隊 %d　　探索 %d%%"%[g.count(WORKER),g.count(GUARD),g.sight.percent()],16,MUTED)
		button(Rect2(700,635,146,54),"選擇農民  F","workers")
		button(Rect2(854,635,146,54),"全體軍隊  U","guards")
		return
	var p:Sim.Piece=g.things[selected[0]]
	var k:=p.kind
	var work:=filtered(WORKER).size()
	var guard:=filtered(GUARD).size()
	var title:String=Sim.RED_NAMES[k] if p.red else Sim.NAMES[k]
	if k==FARM or (k==HALL and p.variant): title=Sim.Industry.building_name(g,p)
	if k>=GUARD: title=(Sim.Corps.RED if p.red!=g.rules.clan else Sim.Corps.BLUE)[p.variant]
	if selected.size()>1:
		title=("混合部隊" if work and guard else title)+" × %d"%selected.size()
	panel(Rect2(215,624,77,76),SLATE)
	var face_rect:=Rect2(219,628,69,68)
	if k==HALL and p.variant: Sim.Industry.render(self,-p.variant,face_rect,Color.WHITE,p.red)
	elif k==FARM and p.variant: Sim.Industry.render(self,p.variant,face_rect,Color.WHITE,p.red)
	elif k>=GUARD: Sim.Corps.icon(self,p.variant,p.red!=g.rules.clan,face_rect)
	elif k<=MINE: show_house(k,face_rect,p.red)
	elif p.red!=g.rules.clan and k!=TREE:
		var frames:SpriteFrames=PEON if k==WORKER else ENEMY
		var a:=frames.get_frame_texture("idle_se",0) as AtlasTexture
		draw_texture_rect_region(a.atlas,face_rect,a.region)
	elif k==TREE: show_tree(p.variant,face_rect)
	else: sprite(8 if k==WORKER else 1,face_rect)
	var hp:=0
	var total:=0
	for id in selected:
		hp+=g.things[id].hp
		total+=g.things[id].total
	text(Vector2(306,648),title,19,CREAM)
	draw_rect(Rect2(306,659,150,16),Color("080f1b"))
	draw_rect(Rect2(307,660,148.*hp/total,14),Color("289760") if not p.red else Color("b54a33"))
	caption(Vector2(306,672),"%d / %d"%[hp,total],12,CREAM,150)
	var desc: String={"idle":"待命","move":"移動","build":"施工或維修","return":"搬運資源",
		"gather":"採集","attack":"攻擊","hold":"駐守","scout":"沿路偵察","assault":"進攻主堡"}.get(p.task,"")
	if p.red:
		if k<=BARRACKS:
			desc=["敵方指揮中心","供應敵軍人口","訓練赤牙戰士"][k]
			if p.queue: desc="訓練中"
			if p.progress<1: desc="施工 %d%%"%floori(p.progress*100)
		if k==RAIDER:
			desc="進攻中" if p.task=="raid" else "駐防中"
			if p.task in Sim.Opponent.FIELD: desc="赤牙"+Sim.Opponent.LABEL[p.task]+"中"
		text(Vector2(306,696),desc,13,RED)
		text(Vector2(477,654),"赤牙氏族",17,RED)
		text(Vector2(477,685),"視野內戰士  × %d"%visible_count(RAIDER),15,MUTED)
		button(Rect2(702,632,215,62),"盾衛集火目標","focus","命令全軍進攻此目標")
		button(Rect2(932,632,196,62),"進攻主堡  X" if g.keep_found else "尋找敵營  X","assault","盾衛沿路迎敵")
		return
	if k<=BARRACKS and selected.size()==1 and g.research.busy(p):
		deck.research_progress(self,p,true)
		button(Rect2(703,632,182,62),"取消研發","cancel_research","取消並退回全部費用")
		button(Rect2(1094,632,159,62),"拆除建築","demolish")
		return
	if k<=BARRACKS:
		desc=g.works.state(g,p) if Sim.Industry.producer(g,p) else ("人口 +6" if not p.variant else title)
		if p.progress<1: desc="施工 %d%%"%floori(p.progress*100)
		elif p.queue: desc="訓練中 × %d"%p.queue if g.pop()<=g.cap() else "人口不足，訓練暫停"
		var job:=rally_job(p)
		if job: desc+="　集結 "+job
	elif k==MINE or k==TREE: desc="剩餘資源"
	elif selected.size()>1: desc="農民 %d  ·  盾衛 %d"%[work,guard]
	if k==GUARD and p.task in Sim.TACTICS:
		desc={"advance":"沿路迎敵","patrol":"來回巡邏","aid":"前往支援"}[p.task]
		if p.target: desc+="  ·  交戰中"
	text(Vector2(306,696),desc,13,MUTED)
	if k in [GUARD,WORKER]:
		for i in mini(8,selected.size()):
			var id:int=selected[i]
			var a:Sim.Piece=g.things[id]
			var r:=Rect2(475+47*(i%4),622+41*floori(i/4.0),42,39)
			button(r,"","unit%d"%id,Sim.NAMES[a.kind]+"  ·  單獨選取")
			sprite(8 if a.kind==WORKER else 1,r.grow(-3))
			draw_rect(Rect2(r.position.x+2,r.end.y-4,38.*a.hp/a.total,3),MINT)
	elif k<=BARRACKS:
		if p.progress<1:
			text(Vector2(479,648),"施工進度",15,MUTED)
			draw_rect(Rect2(479,660,170,12),SLATE)
			draw_rect(Rect2(479,660,170*p.progress,12),GOLD)
		elif p.queue and g.owns_producer(p):
			text(Vector2(479,649),"生產　%d / 5　%s"%[p.queue,g.works.state(g,p)],14,CREAM)
			Sim.Corps.queue_strip(self,p,Vector2(477,660),36)
	if work:
		var keys:=["build","work","repair","deliver","fell","plan_mode"]
		var labels:=["建造  B","採集  G","維修  R","交貨","單棵伐木","預排工地" if plan_mode else "立即施工"]
		for i in keys.size():
			button(Rect2(696+192*(i%3),621+45*floori(i/3.),184,39),labels[i],keys[i],"",plan_mode if keys[i]=="plan_mode" else action==keys[i])
	elif guard:
		panel(Rect2(699,618,202,90),Color("0c1b2be0"))
		text(Vector2(710,643),"隊形",15,GOLD)
		button(Rect2(752,620,142,31),g.field_orders.NAMES[g.formations]+" · 戰術 F4","tactics")
		for i in 3:
			var r:=Rect2(704+i*66,655,59,46)
			button(r,"","shape%d"%i,["方陣","橫隊","楔形"][i]+" · 下一次移動生效",i==g.formations)
			for j in 6:
				var delta:=Vector2((j%3-1)*12,(floori(j/3.0)-.5)*12)
				if i==1: delta=Vector2((j-2.5)*7.8,0)
				if i==2: delta=Vector2((j-2.5)*7.5,absf(j-2.5)*8-9)
				draw_circle(r.get_center()+delta,2.9,CREAM)
		button(Rect2(914,620,153,40),"沿路迎敵  A","attack","沿路迎敵或集火",action=="attack",16)
		button(Rect2(1078,620,179,40),"來回巡邏  P","patrol","來回巡邏",action=="patrol",16)
		button(Rect2(914,666,153,40),"回防主城  C","defend","讓選取的盾衛回主城前線",false,16)
		if not g.conquered:
			button(Rect2(1078,666,179,40),"進攻主堡  X" if g.keep_found else "尋找敵營  X","assault","盾衛前往敵營，沿路迎敵")
		else: button(Rect2(1078,666,179,40),"駐守  H","hold")
	elif k<=BARRACKS:
		if g.owns_producer(p):
			CommandHud.production(self,p)
			return
		var choices:=g.research.available_for_selection(self)
		if choices: deck.building_details(self,p,true)
		for i in choices.size():
			deck.research_cell(self,p,Rect2(700+i*105,626,96,75),choices[i],i)
		button(Rect2(1094,632,159,62),"拆除建築","demolish","拆除後回收部分資源")

func visible_count(kind:int) -> int:
	var n:=0
	for p:Sim.Piece in actors:
		if p.kind==kind: n+=1
	return n

func marching() -> Array:
	return g.things.values().filter(func(p):return p.kind==GUARD and p.task in ["scout","assault"])

func clock_text(ticks:int) -> String:
	var secs:=floori(ticks*Sim.STEP)
	return "%02d:%02d"%[floori(secs/60.),secs%60]

# Both layouts share the same factual status line. No background objectives or orders.
func battle_status() -> String:
	if hover!="": return hover
	if paused: return "已暫停"
	if place>=0:
		if special==14: return g.works.plan_hint(self)
		return build_hint()
	if action.begins_with("wing_"): return Sim.Coalition.CALLS[int(action.right(1))]
	if action!="": return {"escort":"護衛","retreat":"撤退","move":"移動","attack":"攻擊","work":"採集","repair":"維修","fell":"單棵伐木","patrol":"巡邏"}.get(action,"")
	return g.note if g.tick<g.note_time else ""

func hud() -> void:
	zones.clear()
	hover=""
	if classic:
		deck.draw(self)
		return
	panel(Rect2(-3,-4,1286,54),Color("091726"),GOLD,0)
	panel(Rect2(-3,558,1286,167),INK,Color("b9945d"),0)
	button(Rect2(14,565,72,35),"我方","home","Home · 王國城鎮")
	button(Rect2(94,565,72,35),"全圖","overview","V · 俯瞰地圖",zoom<=FULL)
	if g.keep_found:
		button(Rect2(174,565,72,35),"敵營","enemy_base","End · 赤牙營地")
	else:
		text(Vector2(170,588),"%d%%"%g.sight.percent(),15,MUTED,70)
	if g.land.bridge.has_area():
		button(Rect2(248,565,117,35),"只走陸路 J" if g.avoid_bridge else "允許過橋 J","detour","切換過橋或繞行，適用全體我軍",g.avoid_bridge,14)
	button(Rect2(910,565,91,35),"特效","effects","切換動態水面、燈光、骨骼與命中特效",enhanced,15)
	button(Rect2(1009,565,90,35),"左欄 F2","layout","切換左側指令欄",false,15)
	button(Rect2(1107,565,154,35),"隨機換圖  N","new_map","目前地圖 %05d　·　換圖會結束本局"%g.land.number)
	icon("star",Vector2(29,24))
	text(Vector2(53,33),"王國邊境",21,GOLD)
	text(Vector2(142,31),Sim.Opponent.LEVELS[g.ai.level],14,MUTED)
	CommandHud.resources(self)
	if g.conquered:
		text(Vector2(506,32),"赤牙主堡已陷落",18,MINT,271)
	else:
		text(Vector2(509,31),"自由練習" if g.rules.practice else ("河谷戰役" if g.rules.mission else Sim.Rules.MODE),17,CREAM,265)
	button(Rect2(798,7,75,36),"×%d"%int(speed),"speed","遊戲速度")
	button(Rect2(881,7,84,36),"繼續" if paused else "暫停","pause","Pause")
	button(Rect2(973,7,79,36),"靜音" if muted else "音效","sound","切換音效")
	button(Rect2(1060,7,90,36),"玩法  ?","help")
	button(Rect2(1158,7,107,36),"重新開始","restart")
	for i in 6:
		var key:String=["move","attack","hold","stop","build","work"][i]
		if key in ["work","build"] and not filtered(WORKER): continue
		var r:=Rect2(12,79+i*61,54,54)
		button(r,"",key,["移動 M","沿路迎敵或集火 A","原地防禦 H","停止 S","建造 B","採集 G"][i],action==key)
		icon(key,r.get_center())
	button(Rect2(12,455,55,41),"農民","workers","F · 全選農民",false,14)
	button(Rect2(12,504,55,41),"盾衛","guards","U · 全選部隊",false,14)
	hud_map()
	hud_selection()
	CommandHud.projects(self)
	CommandHud.workers(self)
	CommandHud.groups(self)
	var tip:=battle_status()
	if tip!="":
		var tw:=FACE.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+39
		panel(Rect2(640-tw*.5,563,tw,35),Color("0c1928e1"),Color("c49d60ca"))
		text(Vector2(640-tw*.5,587),tip,15,CREAM,tw)
	if help or confirm!="" or g.result!="": modal()

func modal() -> void:
	zones.clear()
	if confirm in ["history","history_focus"]:
		g.history.draw(self)
		return
	draw_rect(Rect2(Vector2.ZERO,VIEW),Color("071323a1"))
	if confirm=="allies":
		Sim.Coalition.menu(self)
		return
	if confirm=="tactics":
		g.field_orders.menu(self)
		return
	if confirm=="production":
		g.works.dashboard(self)
		return
	if confirm=="mines":
		dispatch.draw(self)
		return
	if confirm=="ledger":
		deck.ledger(self)
		return
	if confirm=="bindings":
		controls.draw(self)
		return
	if confirm=="options":
		deck.menu(self)
		return
	if confirm=="setup":
		setup.draw(self)
		return
	if g.result!="" or confirm=="report":
		BattleReport.draw(self)
		return
	var panel_rect:=Rect2(342,103,596,491) if help else Rect2(369,222,542,248)
	panel(panel_rect,INK,GOLD,11)
	if confirm=="resume":
		var saved:Sim=pending_save.simulation
		text(Vector2(369,279),"繼續上次的戰局？",27,GOLD,542)
		var summary:="地圖 %05d    ·    %s    ·    盾衛 %d 名    ·    %s"%[saved.land.number,clock_text(saved.tick),saved.count(GUARD),Sim.Opponent.LEVELS[saved.ai.level]]
		text(Vector2(369,318),summary,17,CREAM,542)
		var notice:="開始新局並進村後，會取代上次的本機存檔。"
		if saves.recovered: notice="已找回備份存檔"
		if pending_save.has("legacy"): notice="可接續 %s 的進度，新版會另存一份。"%pending_save.legacy
		if saved.land.side==Sim.Map.LEGACY_SIDE: notice="繼續沿用 64 × 64 舊地圖，開始新局改用 128 × 128。"
		text(Vector2(369,350),notice,15,MUTED,542)
		button(Rect2(419,377,190,52),"開始新局","fresh")
		button(Rect2(662,377,199,52),"繼續上次  ▶","resume","",true)
		return
	if help:
		text(Vector2(342,151),"河谷守望　·　"+Sim.Rules.MODE,24,GOLD,596)
		for i in controls.BASE.length():
			var left:=393+285*(i/6)
			var y:=201+41*(i%6)
			text(Vector2(left,y),controls.label(controls.BASE[i]),18,GOLD,40)
			text(Vector2(left+63,y),controls.LABEL[i],17,CREAM)
		text(Vector2(342,466),"B  建造　 Q／W  研發　 TASDE  訓練　 Tab  兵種　 F3  總覽　 F4  戰術　 F5  戰報",16,MUTED,596)
		text(Vector2(342,495),"Ctrl + 1～0  編隊　　Shift + 數字  加選　　空白鍵  受襲地點",15,CREAM,596)
		button(Rect2(535,516,210,45),"回到村莊","close","",true)
	else:
		var title:="重新開始？" if confirm=="restart" else "確定拆除這棟建築？"
		var sub:="本局進度將清除" if confirm=="restart" else "工地退回 75% 資源，完工建築退回 35%"
		if confirm=="new_map":
			title="換一張隨機地圖？"
			sub="本局進度會清除，雙方起始位置與地形將重新配置"
		text(Vector2(369,284),title,30,GOLD,542)
		text(Vector2(369,329),sub,17,CREAM,542)
		button(Rect2(420,377,191,52),"取消","close")
		button(Rect2(666,377,191,52),"確認","yes","",true)

func show_chart() -> void:
	if atlas: return
	previous_zoom=zoom
	previous_offset=offset
	atlas=true
	down=false
	pan=false
	minimap_drag=false
	zoom=ATLAS.size.x/WORLD.x
	offset=ATLAS.position

func leave_chart() -> void:
	if not atlas: return
	atlas=false
	preview=false
	started=true
	zoom=previous_zoom
	offset=previous_offset

func focus_base(center:Vector2i) -> void:
	zoom=.74 if classic else .92
	offset=FIELD.get_center()-loc(center)*zoom
	clamp_pan()

func compass(pos:Vector2i) -> String:
	var y:="北" if pos.y<g.land.side*3/8 else ("南" if pos.y>=g.land.side*5/8 else "")
	var x:="西" if pos.x<g.land.side*3/8 else ("東" if pos.x>=g.land.side*5/8 else "")
	return (x+y+"方") if x+y!="" else "中央"

func side_card(x:int, red:bool) -> void:
	var base:Sim.Map.Village=g.land.red if red else g.land.blue
	var accent:=Color("ff9a76") if red else Color("82c8ff")
	var tint:=Color("371d21") if red else Color("122d45")
	var r:=Rect2(x+10,84,188,318)
	panel(r,tint,Color(accent,.65),9)
	text(Vector2(x,118),"赤牙氏族" if red else "星鐵王國",22,accent,208)
	if red and not g.keep_found:
		text(Vector2(x,146),"敵軍   ·   位置未知",15,CREAM,208)
		show_house(HALL,Rect2(x+27,163,154,142),true,Color(.52,.55,.61))
		text(Vector2(x,334),"發現主堡後可定位",15,CREAM,208)
		text(Vector2(x,374),"X   派盾衛偵察",16,accent,208)
		return
	text(Vector2(x,146),("敵軍" if red else "我方")+"   ·   "+compass(base.center),15,CREAM,208)
	show_house(HALL,Rect2(x+27,163,154,142),red)
	var coords:="起始地  ( %d , %d )"%[base.center.x,base.center.y]
	text(Vector2(x,334),"赤牙已撤退" if red and g.conquered else coords,15,CREAM,208)
	button(Rect2(x+25,349,158,38),"查看敵營  End" if red else "前往主城  Home","enemy_base" if red else "home","",false,14)

func chart() -> void:
	zones.clear()
	hover=""
	draw_rect(Rect2(0,0,1280,64),INK)
	draw_rect(Rect2(0,64,208,656),INK)
	draw_rect(Rect2(1072,64,208,656),INK)
	draw_rect(Rect2(208,712,864,8),INK)
	draw_rect(ATLAS.grow(1),GOLD,false,2)
	icon("star",Vector2(30,31))
	text(Vector2(56,40),"王國邊境",23,GOLD)
	button(Rect2(173,10,88,43),"主選單","main_menu","返回主選單　F10",false,15)
	if not started:
		button(Rect2(269,12,182,40),"自訂遭遇戰  O","setup","",true,17)
		button(Rect2(459,12,171,40),"地圖種子  %05d"%g.land.number,"setup")
		button(Rect2(642,12,118,40),"查看迷霧" if preview else "地形預覽","survey")
	else:
		text(Vector2(259,39),g.rules.label(),15,GOLD,239)
		text(Vector2(508,39),"種子 %05d"%g.land.number,15,MUTED)
		text(Vector2(628,39),"探索  %d%%"%g.sight.percent(),16,MINT,140)
	button(Rect2(772,12,153,40),"隨機換圖  N","new_map")
	button(Rect2(940,12,211,40),"開始遊戲  ▶" if not started else "返回戰場  V","play","",true,17)
	button(Rect2(1166,12,97,40),"玩法  ?","help")
	side_card(0,false)
	side_card(1072,true)
	text(Vector2(24,454),("地形" if preview else "探索")+"  %d × %d"%[g.land.side,g.land.side],17,GOLD)
	draw_line(Vector2(24,468),Vector2(178,468),Color("60533e"),1)
	house(MINE,Rect2(23,482,44,39))
	text(Vector2(79,510),"金礦  × %d"%visible_count(MINE),15)
	show_tree(0,Rect2(26,536,37,40))
	text(Vector2(79,563),"樹木  × %d"%visible_count(TREE),15)
	draw_circle(Vector2(44,611),14,Color("278797"))
	draw_arc(Vector2(44,611),14,0,TAU,32,Color("7ae2df"),1.5,true)
	text(Vector2(79,617),"河流與湖泊",15)
	var crossing:String=["石橋","木橋"][g.land.bridge_variant] if g.land.bridge.has_area() else "無橋"
	text(Vector2(24,658),crossing+"   ·   兩條陸路",15,MINT)
	var mode:="J   只走陸路" if g.avoid_bridge else "J   允許過橋"
	text(Vector2(24,687),mode if g.land.bridge.has_area() else "無橋",15,GOLD if g.avoid_bridge else MUTED)
	text(Vector2(1093,439),"敵軍難度",18,GOLD)
	draw_line(Vector2(1094,452),Vector2(1256,452),Color("60533e"),1)
	if not started:
		for i in Sim.Opponent.LEVELS.size():
			var label:String=Sim.Opponent.LEVELS[i]+"    "+["單兵襲擾","雙路突襲","加強包抄","偵察反制","協同攻城"][i]
			button(Rect2(1088,459+i*32,175,30),label,"difficulty_"+str(i),"",i==g.ai.level,15)
		text(Vector2(1094,627),["較晚偵察","雙路突襲","偵察早，三人分攻","攻城與追擊後排","合圍與盟軍回防"][g.ai.level],15,MINT)
		text(Vector2(1094,661),"摧毀赤牙主堡獲勝",15,GOLD)
		text(Vector2(1094,688),"%s資源   ·   盾衛 %d 名"%[Sim.Rules.STOCKS[g.rules.stock],g.count(GUARD)],14,MUTED)
	else:
		text(Vector2(1094,489),Sim.Opponent.LEVELS[g.ai.level]+"   ·   本局已鎖定",16,MINT)
		text(Vector2(1094,530),"摧毀赤牙主堡獲勝",15)
		text(Vector2(1094,575),"C   回防主城",15,MUTED)
		text(Vector2(1094,608),"G   選全部盾衛",15,MUTED)
		text(Vector2(1094,640),"X   偵察進軍",15,MUTED)
		text(Vector2(1094,682),"V   切換全圖",15,MUTED)
	if help or confirm!="" or g.result!="": modal()

func _draw() -> void:
	surface=self
	if lobby.page!="":
		lobby.draw(self)
		return
	# Direct simulation advances (including post-battle reviews) may remove a selection.
	if selected.any(func(id):return not g.things.has(id)):
		selected=selected.filter(func(id):return g.things.has(id))
	if builder_page and not Builder.available(self): cancel()
	draw_overlay()
	if atlas: chart()
	else: hud()
	if g.rules.mission and not classic and not atlas and not help and confirm=="" and g.result=="":
		button(Rect2(365,55,545,38),g.chapter.goal(g)+"　◎ 定位","mission_focus")
	if audio.response_time>0 and not atlas and not muted and not help and confirm=="":
		panel(Rect2(547,55,260,33),Color("13231cee"),MINT)
		text(Vector2(547,78),audio.reply,16,CREAM,260)

	if not atlas and not help and confirm=="" and g.result=="" and FIELD.has_point(point) and not down and not pan and not minimap_drag and not hover:
		var symbol:=intent()
		if symbol and symbol!="移動":
			var at:Vector2=(point+Vector2(15,14)).min(VIEW-Vector2(77,33))
			var color:=RED if symbol=="攻擊" else GOLD if symbol in ["採金","伐木","單棵"] else MINT
			panel(Rect2(at,Vector2(72,28)),Color("111c21eb"),color,3)
			draw_set_transform(at+Vector2(15,14),0,Vector2.ONE*.67)
			icon({"採金":"gold","伐木":"wood","單棵":"wood","攻擊":"attack","建造":"build","施工":"build","維修":"build","護衛":"hold"}.get(symbol,"move"),Vector2.ZERO)
			draw_set_transform(Vector2.ZERO)
			text(at+Vector2(27,19),symbol,14,color,41)

func intent()->String:
	if place>=0: return ""
	if action.begins_with("wing_"): return Sim.Coalition.CALLS[int(action.right(1))]
	if action=="repair": return "維修"
	if action=="escort": return "護衛"
	if action=="retreat": return "撤退"
	if action=="patrol": return "巡邏"
	if action=="move": return "移動"
	if not selected: return ""
	var first:Sim.Piece=g.forces.get(selected[0])
	if not first or first.red or first.banner: return ""
	if hall_selected():
		var node:=pick(world(point),false,true)
		if node and node.kind in [MINE,TREE]: return "採金" if node.kind==MINE else "伐木"
	if Sim.Industry.producer(g,first): return "集結"
	if first.kind==FARM: return ""
	var precise:=single_cut(Input.is_key_pressed(KEY_SHIFT))
	var a:Sim.Piece=pick(world(point),precise)
	if action=="fell" or (precise and a and a.kind==TREE): return "單棵"
	if action=="attack" or (a and a.red): return "攻擊"
	if a and a.kind>=WORKER and not a.banner and not selected.has(a.id): return "跟隨"
	if a and filtered(WORKER):
		if a.kind==TREE: return "伐木"
		if a.kind==MINE: return "採金"
		if a.kind<=BARRACKS:
			if a.progress<1: return "施工"
			if a.hp<a.total: return "維修"
	return "移動"

# A cursor order ends independently of the worker's construction page.
func clear_target() -> void:
	action=""
	place=-1
	special=0
	down=false

func cancel() -> void:
	clear_target()
	builder_page=0
	plan_mode=false
	confirm=""
	help=false

func roll_map() -> void:
	restart(Sim.Map.random_seed(g.land.number))

# Use the same keys as the original keyboard groups, so existing saves work.
func members(key:int) -> Array:
	var team:Array=groups.get(key,[])
	return team.filter(func(id):return g.own_unit(id))

func squad(key:int,assign:bool,mouse:=false) -> void:
	var team:=members(key)
	if assign or (mouse and team.is_empty()):
		previous_group=-1
		var crew:=selected.filter(func(id):return g.own_unit(id))
		if crew.is_empty():
			if assign and selected.is_empty():
				groups.erase(key)
				g.alert("已清空編隊 %d"%(key-KEY_0))
			else: g.alert("未選取我方單位或建築")
		else:
			groups[key]=crew
			g.alert("已設定編隊 %d  ·  %d 個單位"%[key-KEY_0,crew.size()])
		save_delay=.4
		return
	if team.is_empty():
		g.alert("編隊空白")
		return
	cancel()
	var now:=Time.get_ticks_msec()
	var focus:=previous_group==key and now-group_time<=500 and selected==team
	previous_group=-1 if focus else key
	group_time=now
	selected=team
	if not focus: unit_reply("select")
	if focus:
		var center:=Vector2.ZERO
		for id in team: center+=loc(g.things[id].area.get_center())
		focus_at(center/team.size())
	save_delay=.4

func group_input(key:int,ctrl:bool,shift:bool,alt:bool,mouse:=false):
	if atlas: leave_chart()
	cancel()
	down=false
	by_role=true
	roster=0
	cycle_source=[]
	cycle_view=[]
	if alt or (ctrl and shift):
		previous_group=-1
		edit_group(key,alt)
	elif shift:
		previous_group=-1
		var team:=members(key)
		if team.is_empty(): return
		selected=selected.filter(func(id):return g.own_unit(id))
		for id in team:
			if id not in selected: selected.append(id)
		unit_reply("select")
		save_delay=.4
	else: squad(key,ctrl,mouse)

# Tab temporarily narrows a mixed selection. The last step restores the entire group.
func cycle_roles():
	if selected!=cycle_view:
		cycle_source=selected.duplicate()
		cycle_index=-1
	cycle_source=cycle_source.filter(func(id):return g.own_unit(id))
	var roles:={}
	for id in cycle_source:
		var p:Sim.Piece=g.forces[id]
		if p.kind<WORKER: continue
		var role:=p.variant if p.kind==GUARD else -1
		if not roles.has(role): roles[role]=[]
		roles[role].append(id)
	if roles.size()<2: return
	cycle_index=(cycle_index+1)%(roles.size()+1)
	cancel()
	selected=cycle_source.duplicate() if cycle_index==roles.size() else roles.values()[cycle_index].duplicate()
	unit_reply("select")
	cycle_view=selected.duplicate()
	roster=0
	by_role=true
	save_delay=.4

func give_order(crew:Array,cell:Vector2i,target:Sim.Piece=null,single_tree:=false) -> void:
	if g.order(crew,cell,target.id if target else 0,single_tree):
		unit_reply("attack" if target and target.red else "order")

func field_order(cell:Vector2i,mode:String,append:=false) -> void:
	var crew:=filtered(GUARD)
	if g.deploy(crew,cell,mode,append)>0:
		unit_reply("attack" if mode=="advance" else "order")
		tag_pos=loc(cell)
		tag_time=.88
		cancel()

func filter_role(role:int):
	selected=selected.filter(func(id):
		var p:Sim.Piece=g.forces.get(id)
		return p and (p.kind==WORKER if role<0 else p.kind==GUARD and p.variant==role))
	unit_reply("select")
	roster=0
	by_role=false

func activate(key:String) -> void:
	if key.begins_with("history") and (confirm in ["report","history","history_focus"] or g.result!=""):
		g.history.act(self,key)
		return
	if duel.active:
		if key=="next_map" and g.result!="":
			lobby.enter(self)
			lobby.page="duel"
			return
		if key=="rematch" or (key=="yes" and confirm=="restart"):
			duel.start(self)
			return
		if key in ["records","save"]:
			g.alert("AI 挑戰不存檔")
			return
	if key=="trend" and (confirm=="report" or g.result!=""):
		var to_journal:=show_income
		show_income=not show_income and not show_journal
		show_journal=to_journal
		return
	if g.rules.mission:
		if key=="mission_focus":
			focus_at(loc(g.chapter.point(g)))
			g.alert(g.chapter.goal(g))
			return
		if key=="records" or key=="new_map" or key=="story_map" or (key=="close" and g.result!=""):
			story.record(self)
			save_game()
			story.open(self)
			return
		if key=="story_next" or key=="rematch" or (key=="yes" and confirm=="restart"):
			story.record(self)
			story.start(self,g.rules.mission+int(key=="story_next"))
			return
	if key.begins_with("filter_"):
		filter_role(int(key.substr(7)))
		return
	if key=="by_role":
		by_role=not by_role
		roster=0
		return
	if confirm=="tactics" or (key=="regroup" and confirm==""):
		g.field_orders.control(self,key)
		return
	if key=="tactics" and confirm=="":
		if filtered(GUARD):
			cancel()
			confirm="tactics"
		else: g.alert("未選取部隊")
		return
	if key=="production" and confirm in ["","ledger"]:
		production_page=0
		confirm="production"
		return
	if confirm=="production":
		g.works.control(self,key)
		return
	if key=="power":
		g.command_power()
		return
	if key=="allies" and Sim.Coalition.wing(g):
		cancel()
		confirm="allies"
		return
	if confirm=="allies" and key.begins_with("wing_"):
		cancel()
		var mode:=int(key.right(1))
		if mode in [3,4,5]: action=key
		else: Sim.Coalition.request(g,mode,g.land.blue.gate,[])
		return
	if key in ["mind","aim"] and selected:
		var squad_ids:=filtered(GUARD)
		if not squad_ids: return
		var first:Sim.Piece=g.forces[squad_ids[0]]
		var stance:=(first.stance+1)%3
		var priority:=(first.priority+1)%4
		for id in squad_ids:
			var soldier:Sim.Piece=g.forces[id]
			if key=="mind":
				soldier.stance=stance
				if soldier.task in ["idle","hold"]: soldier.stop()
			else: soldier.priority=priority
		return
	if confirm=="mines":
		dispatch.act(self,key)
		return
	if key=="mines" and confirm=="ledger":
		dispatch.open(self)
		return
	if key=="ledger" and confirm=="":
		confirm="ledger"
		return
	if confirm=="ledger":
		if key=="auto_transfer":
			g.auto_transfer=not g.auto_transfer
			return
		if key in ["idle_gold","idle_wood"]:
			g.assign_idle(MINE if key=="idle_gold" else TREE)
			return
		if key=="repair_auto":
			g.maintenance=not g.maintenance
			return
		if key.begins_with("more_") or key.begins_with("less_"):
			g.change_job(MINE if key.ends_with("gold") else TREE,key.begins_with("more"))
			return
		confirm=""
		if key=="transfer":
			g.relocate_miners()
			return
		if key=="next_hall":
			var halls:=ids(HALL).filter(func(id):return g.things[id].progress>=1)
			if halls:
				var idx:=halls.find(selected[0]) if selected else -1
				selected=[halls[(idx+1)%halls.size()]]
				focus_at(loc(g.things[selected[0]].area.get_center()))
			return
	if key=="bindings":
		controls.target=-1
		confirm="bindings"
		return
	if confirm=="bindings":
		if key=="bind_reset":
			controls.keys=controls.BASE
			controls.target=0
			controls.bind(controls.BASE[0])
		elif key.begins_with("bind_"): controls.target=int(key.trim_prefix("bind_"))
		elif key=="close": confirm="options"
		return
	if key=="roster":
		roster=(roster+1)%maxi(1,ceili(selected.size()/6.0))
		return
	if key=="portrait":
		if selected and g.things.has(selected[0]): focus_at(loc(g.things[selected[0]].area.get_center()))
		return
	if key=="main_menu":
		lobby.enter(self)
		return
	if key=="records":
		lobby.records(self,"battle")
		return
	if confirm=="options":
		if key=="info": return
		confirm=""
	if key in ["guards","workers","idle"] or key.begins_with("squad_"):
		roster=0
		by_role=true
	if key in ["guards","workers","idle","train","select_gold","select_wood"] or key.begins_with("unit"):
		g.cue("select")
	if confirm=="setup":
		setup.act(self,key)
		return
	if confirm=="resume":
		if key=="fresh":
			pending_save={}
			cancel()
		elif key in ["resume","close"]: resume_game()
		return
	if g.result!="" and key in ["rematch","next_map"]:
		if key=="rematch":
			restart(g.land.number,Sim.new(g.land.number,g.ai.level,g.rules,g.land.side))
			leave_chart()
		else: roll_map()
		return
	if started and key!="info": save_delay=.4
	var primary:Sim.Piece=g.things.get(selected[0]) if not selected.is_empty() else null
	if key.begins_with("research_") or key=="cancel_research":
		if not started or atlas or help or confirm!="" or g.result!="" or selected.size()!=1: return
		if key=="cancel_research": g.research.cancel(g,primary)
		else:
			var token:=key.trim_prefix("research_")
			if token.is_valid_int(): g.research.start(g,primary,int(token))
		return
	if confirm=="" and key.begins_with("role_"):
		var role:=key.trim_prefix("role_")
		if role.is_valid_int() and role.to_int()>=0: g.works.schedule(g,selected,"train",role.to_int())
		return
	if confirm=="" and key.begins_with("cancel_job_"):
		var slot:=int(key.trim_prefix("cancel_job_"))
		if Input.is_key_pressed(KEY_SHIFT): g.promote_recruit(primary,slot)
		else: g.cancel_recruit(primary,slot)
		return
	if key=="yes":
		if confirm=="demolish" and primary and g.result=="":
			g.destroy(primary,true)
			selected=[]
		elif confirm=="new_map": roll_map()
		else: restart(g.land.number)
		cancel()
		return
	if key=="close":
		if g.result=="won": g.result=""
		cancel()
		return
	if help or confirm!="" or g.result!="": return
	if key=="setup":
		if atlas and not started:
			setup.open(g)
			confirm="setup"
		return
	if key=="report":
		if started and not atlas: confirm="report"
		return
	if key in ["music","ambience","speech"]:
		if key=="speech" and muted:
			g.alert("全部靜音中")
			return
		if key=="speech" and audio.levels[2]==0:
			audio.levels[2]=80
			audio.speech=true
		else:
			audio.set(key,not audio.get(key))
		if key=="speech" and not audio.speech: audio.silence()
		if show_title: lobby.prefs(self,true)
		g.alert({"music":"配樂","ambience":"環境音","speech":"角色回應"}[key]+("開啟" if audio.get(key) else "關閉"))
		return
	if key=="effects":
		enhanced=not enhanced
		if show_title: lobby.prefs(self,true)
		fx.clear()
		g.alert("動態光影、骨骼與命中特效已開啟" if enhanced else "原版畫面")
		return
	if key=="layout":
		if atlas: return
		var center:=world(FIELD.get_center())
		layout(not classic)
		if show_title: lobby.prefs(self,true)
		offset=FIELD.get_center()-center*zoom
		clamp_pan()
		down=false
		minimap_drag=false
		return
	if key=="menu":
		if builder_page: cancel()
		confirm="options"
		return
	if key=="new_map":
		if atlas and not started: roll_map()
		else: confirm="new_map"
		return
	if key.begins_with("difficulty_"):
		if atlas and not started: g.ai.configure(int(key.right(1)))
		return
	if key=="survey" and atlas and not started:
		preview=not preview
		return
	if key=="detour":
		if g.land.bridge.has_area():
			g.avoid_bridge=not g.avoid_bridge
			g.alert("我軍避開橋梁，沿陸路繞行" if g.avoid_bridge else "我軍可通過橋梁")
		else: g.alert("這張地圖沒有橋梁")
		return
	if key=="enemy_base" and not g.keep_found:
		g.alert("尚未發現敵營")
		return
	if key=="overview":
		if builder_page: cancel()
		if atlas: leave_chart()
		else: show_chart()
		return
	if key=="help":
		if builder_page: cancel()
		help=true
		return
	if atlas: leave_chart()
	if key in ["play","info"]: return
	if key in ["build","build_next","build_back","plan_mode"] or Builder.PURPOSE.has(key):
		Builder.act(self,key)
		return
	if key.begins_with("drop_"):
		g.cancel_plan(int(key.right(1)))
		return
	if key.begins_with("locate_"):
		var i:=int(key.right(1))
		if i<g.plans.size():
			var job:Dictionary=g.plans[i]
			following=false
			focus_at((Vector2(job.at)+Vector2(Sim.SIZE[job.kind])*.5)*CELL)
		return
	if key.begins_with("squad_"):
		group_input(KEY_0+int(key.right(1)),false,false,false,true)
		return
	if key.begins_with("aid_"):
		var index:=int(key.right(1))
		if index<g.incidents.size(): field_order(g.incidents[index].pos,"aid")
		return
	if key.begins_with("alert_"):
		var i:=int(key.right(1))
		if i<g.incidents.size():
			if atlas and started: leave_chart()
			tag_pos=loc(g.incidents[i].pos)
			tag_time=.9
			focus_at(tag_pos)
		return
	if key in ["map","enemy_base","home"]:
		following=false
		if key=="map":
			if action in ["move","attack","patrol"]:
				map_order(Input.is_key_pressed(KEY_SHIFT))
				return
			minimap_drag=true
			look_map()
		else:
			focus_base(g.land.blue.center if key=="home" else g.land.red.center)
		return
	if key in ["move","stop","hold"]: clear_target()
	else: cancel()
	match key:
		"restart": confirm="restart"
		"follow": following=true
		"pause":
			paused=not paused
			if paused: save_game()
		"save":
			if g.rules.practice:
				g.alert("練習不寫入正式存檔")
				return
			save_game()
			g.alert("儲存失敗" if saves.problem else "已儲存目前戰局")
		"speed": speed=2 if speed==1 else 1
		"sound":
			muted=not muted
			if show_title: lobby.prefs(self,true)
			if muted: audio.stop_all()
		"guards":
			selected=ids(GUARD)
			unit_reply("select")
		"fold": workers_open=not workers_open
		"idle":
			var idle:Array=g.jobs().idle
			if idle.is_empty(): g.alert("目前沒有閒置農民")
			else:
				var current:=idle.find(primary.id) if primary and selected.size()==1 else -1
				var id:int=idle[(current+1)%idle.size()]
				selected=[id]
				unit_reply("select")
				focus_at(loc(g.things[id].at))
				g.alert("已選閒置農民")
		"more_gold","more_wood","less_gold","less_wood":
			g.change_job(MINE if key.ends_with("gold") else TREE,key.begins_with("more"))
		"select_gold","select_wood":
			var crew:Array=g.jobs()[MINE if key.ends_with("gold") else TREE]
			if crew.is_empty(): g.alert("無人工作")
			else:
				selected=crew
				unit_reply("select")
				focus_at(loc(g.things[crew[0]].at))
		"workers":
			selected=ids(WORKER)
			unit_reply("select")
		"deliver":
			for id in filtered(WORKER):
				var carrier:Sim.Piece=g.forces[id]
				if carrier.cargo>0:
					carrier.stop()
					carrier.task="return"
		"patrol":
			if filtered(GUARD).is_empty(): g.alert("未選取盾衛")
			else: action=key
		"fell":
			if filtered(WORKER): action=key
		"work","repair":
			if filtered(WORKER): action=key
		"move","attack":
			if filtered(GUARD) or filtered(WORKER): action=key
		"hold","stop":
			for id in selected:
				var p:Sim.Piece=g.things[id]
				if not p.red and not p.banner and p.kind in [GUARD,WORKER]:
					p.stop()
					if key=="hold": p.task="hold"
			g.alert("原地防禦" if key=="hold" else "已停止")
		"train","refund": g.works.schedule(g,selected,key)
		"demolish":
			if primary and not primary.red and not primary.banner and primary.kind<=BARRACKS: confirm="demolish"
		"defend":
			if filtered(GUARD).is_empty(): selected=ids(GUARD)
			give_order(filtered(GUARD),g.defense_point())
			g.alert("盾衛在主城前方集結")
		"assault","focus":
			if filtered(GUARD).is_empty(): selected=ids(GUARD)
			if filtered(GUARD).is_empty(): g.alert("沒有盾衛")
			elif key=="focus" and primary and primary.red: give_order(filtered(GUARD),primary.at,primary)
			else:
				g.assault(filtered(GUARD))
				unit_reply("attack")
		_:
			if key.begins_with("shape"):
				g.formations=int(key.right(1))
			if key.begins_with("unit"):
				var who:=int(key.substr(4))
				if g.forces.has(who):
					selected=[who]
					unit_reply("select")
					focus_at(loc(g.things[who].at))

func clamp_pan() -> void:
	var lower:=FIELD.end-WORLD*zoom
	offset=offset.clamp(lower.min(FIELD.position),FIELD.position)

func focus_at(where:Vector2) -> void:
	following=false
	if not classic: zoom=maxf(zoom,1.0)
	offset=FIELD.get_center()-where*zoom
	clamp_pan()

func undo_leg():
	var count:=0
	for id in selected:
		var p:Sim.Piece=g.forces.get(id)
		if p and not p.red and not p.banner and p.waypoints:
			p.waypoints.pop_back()
			count+=1
	if count: g.alert("已撤回最後一段路線","order")

func map_order(append:bool):
	var dest:=tile((point-MAP.position).clamp(Vector2.ZERO,MAP.size-Vector2.ONE*.01)/MAP.size*WORLD)
	if action in ["attack","patrol"]:
		field_order(dest,"patrol" if action=="patrol" else "advance",append)
	else:
		if g.march(selected,dest,append): unit_reply("order")
		clear_target()

func look_map() -> void:
	focus_at((point-MAP.position)/MAP.size*WORLD)

func signal_ally(cell:Vector2i):
	Sim.Coalition.request(g,int(action.right(1)),cell,filtered(GUARD))
	cancel()

func command(append:=false) -> void:
	var p:=world(point)
	if action.begins_with("wing_"):
		signal_ally(tile(p))
		return
	var precise:=single_cut(append)
	var target:=pick(p,precise,hall_selected())
	if action=="fell" or (precise and target and target.kind==TREE):
		if not target or target.kind!=TREE:
			g.alert("目標不是樹木")
			return
		give_order(filtered(WORKER),target.at,target,true)
		save_delay=.4
		tag_pos=p
		tag_time=.76
		clear_target()
		return
	if action in ["work","repair"]:
		if action=="work" and (not target or target.kind not in [TREE,MINE]):
			g.alert("無法採集")
			return
		if action=="repair" and (not target or not g.own_unit(target.id) or target.kind>BARRACKS or (target.progress>=1 and target.hp>=target.total)):
			g.alert("無法維修")
			return
		give_order(filtered(WORKER),target.at,target)
		tag_pos=p
		tag_time=.76
		clear_target()
		return
	if action=="" and target and target.kind>=WORKER and g.own_unit(target.id) and (filtered(WORKER) or filtered(GUARD)):
		var count:=g.field_orders.protect(g,selected,target,true)
		if count:
			unit_reply("order")
			tag_pos=p
			tag_time=.76
			clear_target()
		return
	if action=="escort":
		if g.field_orders.protect(g,filtered(GUARD),target):
			unit_reply("order")
			clear_target()
			g.alert("開始護衛","order")
		else: g.alert("護衛目標無效")
		return
	if g.land.bridge.has_point(tile(p)) and (action=="attack" or g.broken and action=="" and filtered(WORKER)):
		g.bridge_order(selected)
		clear_target()
		return
	if action=="retreat":
		give_order(filtered(GUARD),tile(p))
		clear_target()
		g.alert("撤退並重新集結","order")
		return
	if action=="move": target=null
	if append and not target and action in ["","move"]:
		if g.march(selected,tile(p),true): unit_reply("order")
		tag_pos=p
		tag_time=.76
		clear_target()
		return
	if action=="patrol" or (action=="attack" and (not target or not target.red)):
		field_order(tile(p),"patrol" if action=="patrol" else "advance",append)
		return
	give_order(selected,tile(p),target)
	tag_pos=p
	tag_time=0. if hall_selected() and target and target.kind in [MINE,TREE] else .76
	clear_target()

func edit_group(key:int,remove:bool):
	var team:=members(key)
	for id in selected:
		var p:Sim.Piece=g.forces.get(id)
		if not p or p.red or p.banner: continue
		if remove: team.erase(id)
		elif not team.has(id): team.append(id)
	if team: groups[key]=team
	else: groups.erase(key)
	g.alert("編隊 %d　·　%d 個成員"%[key-KEY_0,team.size()])
	save_delay=.4

func box_select(area:Rect2,append:bool,include_workers:bool):
	if builder_page: cancel()
	cycle_view=[]
	previous_group=-1
	var army:=[]
	var workers:=[]
	for p:Sim.Piece in g.forces.values():
		if p.red or p.banner or p.kind not in [GUARD,WORKER]: continue
		var box:=avatar_bounds(p)
		if area.intersection(box).get_area()>=box.get_area()*.3 or area.has_point(box.get_center()) or area.has_point(foot(p)):
			if p.kind==GUARD: army.append(p.id)
			else: workers.append(p.id)
	selected=selected_troops() if append else []
	if include_workers or not army: army.append_array(workers)
	for id in army:
		if id not in selected: selected.append(id)
	if army: unit_reply("select")
	roster=0
	by_role=true

func matching(a:Sim.Piece)->Array:
	return ids(a.kind).filter(func(id):
		var b:Sim.Piece=g.things[id]
		return (a.kind in [HALL,BARRACKS] or b.variant==a.variant) and FIELD.has_point(avatar_bounds(b).get_center()*zoom+offset))

func click(additive:bool,twice:bool) -> void:
	var p:=world(point)
	if place>=0:
		if special==14:
			if g.works.plan(self): cancel()
		elif plan_mode or additive:
			if g.enqueue(place,site(),selected,special,additive) and (not additive or g.plans.size()>=Sim.PLAN_LIMIT): cancel()
		elif g.build(place,site(),selected,special): cancel()
		return
	if action!="":
		command(additive)
		return
	cycle_view=[]
	previous_group=-1
	if builder_page: cancel()
	var a:=pick(p)
	if a and a.banner and not a.red:
		g.alert("翠羽盟軍由電腦指揮")
		return
	roster=0
	by_role=true
	if a and not a.red and a.kind not in [TREE,MINE] and (twice or additive):
		var batch:=matching(a) if twice else [a.id]
		if not additive: selected=batch
		else:
			if a.kind in [GUARD,WORKER]: selected=selected_troops()
			else: selected=filtered(a.kind)
			for id in batch:
				if selected.has(id): selected.erase(id)
				else: selected.append(id)
	elif a: selected=[a.id]
	elif not additive: selected.clear()
	if a:
		g.cue("select")
		unit_reply("select")

var double_press:=false
func _input(e:InputEvent) -> void:
	if not g: return
	if lobby.page!="":
		lobby.input(self,e)
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F10:
		if confirm=="options": cancel()
		elif not started or atlas or g.result!="": lobby.enter(self)
		elif not help and confirm=="": activate("menu")
		return
	var locked:=help or confirm!="" or g.result!=""
	if e is InputEventKey and e.pressed and not e.echo:
		if confirm in ["history","history_focus"]:
			if e.keycode in [KEY_F5,KEY_ESCAPE]: confirm="report"
			return
		if confirm=="bindings" and e.keycode!=KEY_ESCAPE:
			if e.keycode in range(KEY_A,KEY_Z+1): controls.bind(String.chr(e.keycode))
			return
		if confirm=="setup":
			setup.key(self,e)
			return
		if not locked and not atlas and e.keycode==KEY_F8 and e.ctrl_pressed:
			gait.enabled=not gait.enabled
			royal_style=true
			action_preview=true
			refined=true
			refresh_display(0.,[])
			return
		if not locked and not atlas and e.keycode==KEY_F9 and e.ctrl_pressed:
			refined=not refined
			action_preview=true
			royal_style=true
			refresh_display(0.,[])
			return
		if not locked and not atlas and e.keycode==KEY_F9 and e.shift_pressed:
			action_preview=not action_preview
			royal_style=true
			refresh_display(0.,[])
			return
		if not locked and not atlas and e.keycode==KEY_F9:
			royal_style=not royal_style
			refresh_display(0.,[])
			return
		if not locked and not atlas and e.shift_pressed and e.keycode==KEY_I:
			activate("ledger")
			return
		if not locked and not atlas and e.keycode==KEY_F4:
			activate("tactics")
			return
		if not locked and not atlas and e.keycode==KEY_F3:
			activate("production")
			return
		if e.keycode==KEY_F5:
			if confirm=="report": activate("close")
			elif not locked: activate("report")
			return
		if e.keycode==KEY_TAB:
			if not locked and started and not atlas: cycle_roles()
			return
		if e.keycode==KEY_ESCAPE:
			if locked: activate("close")
			elif atlas and not started and show_title:
				lobby.home("games")
			elif atlas: leave_chart()
			elif place>=0: cancel()
			elif action!="": clear_target()
			elif builder_page: Builder.act(self,"build_back")
			else: selected=[]
			return
		if locked:
			if confirm=="resume" and e.keycode==KEY_ENTER: resume_game()
			return
		if e.keycode==KEY_BACKSPACE:
			undo_leg()
			return
		if e.keycode>=KEY_0 and e.keycode<=KEY_9:
			if started: group_input(e.keycode,e.ctrl_pressed,e.shift_pressed,e.alt_pressed)
			return
		var keys:={KEY_F1:"help",KEY_F2:"layout",KEY_F6:"music",KEY_F7:"ambience",KEY_F8:"speech",
			KEY_O:"setup",KEY_I:"idle",KEY_L:"alert_0",
			KEY_J:"detour",KEY_N:"new_map",KEY_ENTER:"play",KEY_V:"overview",KEY_HOME:"home",KEY_END:"enemy_base",
			KEY_X:"assault",KEY_SPACE:"alert_0",KEY_PAUSE:"pause",KEY_F:"workers",KEY_U:"guards",
			KEY_C:"defend",KEY_S:"stop",KEY_H:"hold",KEY_A:"attack",KEY_P:"patrol",KEY_G:"work",
			KEY_R:"repair",KEY_M:"move",KEY_B:"build",KEY_DELETE:"demolish"}
		var mapped:=controls.remap(e.keycode) if started else int(e.keycode)
		if builder_page and Builder.available(self):
			var build_key:=Builder.shortcut(builder_page,mapped)
			if build_key!="":
				if not (e.ctrl_pressed or e.alt_pressed or e.meta_pressed):
					activate(build_key)
				return
		if started and not atlas and not builder_page and mapped in [KEY_Q,KEY_W] and not (e.ctrl_pressed or e.alt_pressed or e.meta_pressed):
			var options:=g.research.available_for_selection(self)
			var slot:=g.research.KEYS.find(String.chr(mapped))
			if slot>=0 and slot<options.size(): activate("research_"+str(options[slot]))
			return
		if started and not atlas and not builder_page and selected and mapped in range(KEY_A,KEY_Z+1):
			var producer:Sim.Piece=g.forces.get(selected[0])
			if g.owns_producer(producer):
				if mapped==KEY_K:
					activate("portrait")
					return
				# Never buy a unit while issuing attack/stop to a mixed control group.
				var slot:=Sim.Corps.TRAIN_KEYS.find(String.chr(mapped))
				if slot>=0 and not filtered(GUARD) and not filtered(WORKER):
					var roles:=Sim.Industry.roles(g,producer)
					if slot<roles.size() and not (e.ctrl_pressed or e.alt_pressed or e.meta_pressed):
						activate("role_"+str(roles[slot]))
					return
		if keys.has(mapped): activate(keys[mapped])
	if e is InputEventMouseMotion:
		cursor_in_window=true
		point=e.position
		if pan:
			offset+=e.relative*drag_speed*.01
			clamp_pan()
		if minimap_drag: look_map()
	if not e is InputEventMouseButton: return
	if started and e.pressed: save_delay=.4
	point=e.position
	if atlas:
		if not e.pressed: return
		if e.button_index==MOUSE_BUTTON_LEFT:
			for zone in zones:
				if zone[0].has_point(point):
					activate(zone[1])
					return
		if not locked and ATLAS.has_point(point) and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_WHEEL_UP]:
			var pos:=world(point)
			leave_chart()
			focus_at(pos)
		return
	if e.button_index==MOUSE_BUTTON_MIDDLE:
		pan=e.pressed
		following=false
		return
	if e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
		minimap_drag=false
		if not down: return
		down=false
		if locked: return
		if not FIELD.has_point(point) and (action!="" or place>=0): return
		if start.distance_to(point)<7 or action!="" or place>=0:
			down_line=true
			click(e.shift_pressed,double_press or e.ctrl_pressed)
			down_line=false
		else:
			var area:=Rect2(world(start),world(point)-world(start)).abs()
			box_select(area.intersection(Rect2(world(FIELD.position),FIELD.size/zoom)),e.shift_pressed,e.alt_pressed)
		return
	if not e.pressed: return
	if e.button_index==MOUSE_BUTTON_LEFT:
		for zone in zones:
			if zone[0].has_point(point):
				var code:String=zone[1]
				if not locked and code=="map" and action.begins_with("wing_"): signal_ally(tile((point-MAP.position)/MAP.size*WORLD))
				elif not locked and code=="map" and action in ["move","attack","patrol"]: map_order(e.shift_pressed)
				elif not locked and code.begins_with("squad_"):
					group_input(KEY_0+int(code.right(1)),e.ctrl_pressed,e.shift_pressed,e.alt_pressed,true)
				elif not locked and code.begins_with("unit") and (e.shift_pressed or e.ctrl_pressed):
					var member:Sim.Piece=g.forces.get(int(code.substr(4)))
					if member:
						if e.shift_pressed: selected.erase(member.id)
						else: filter_role(member.variant if member.kind==GUARD else -1)
				else: activate(code)
				return
		if not locked and FIELD.has_point(point):
			down=true
			start=point
			double_press=e.double_click
	elif not locked:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			for zone in zones:
				if zone[0].has_point(point) and zone[1].begins_with("squad_"):
					group_input(KEY_0+int(zone[1].right(1)),true,false,false)
					return
			if place>=0: cancel()
			elif action!="": clear_target()
			elif MAP.has_point(point): map_order(e.shift_pressed)
			elif FIELD.has_point(point):
				for zone in zones:
					if zone[0].has_point(point): return
				command(e.shift_pressed)
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if not FIELD.has_point(point) and not MAP.has_point(point): return
			following=false
			var old:=world(point)
			zoom=clampf(zoom+(.18 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -.18)*wheel_speed*.01,FULL,2.3)
			if MAP.has_point(point): look_map()
			else: offset=point-old*zoom
			clamp_pan()
