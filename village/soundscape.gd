extends Node
## Real time limits stay constant at double game speed. Combat and work sounds
## share the visible field, while orders, horns and the end cadence have their own voices.
const S=preload("res://settlement.gd")
var pans:Array[AudioEffectPanner]=[]
const FIGHT=["arcane","bolt","debris","stone","blade","block","siege","arrow","shield","pierce","ward","spell","draw","timber"]
const CLIPS:={
	"arcane":[3,-13,.32],"bolt":[3,-11,.19],"debris":[3,-11,.38],"stone":[3,-10,.32],
	"shield":[3,-11,.24],"pierce":[3,-12,.21],"draw":[3,-15,.3],
	"spell":[3,-14,.35],"ward":[3,-16,.56],"timber":[3,-12,.43],
	"arrow":[3,-12,.18],"hooves":[3,-16,.40],
	"blade":[4,-9,.18], "block":[4,-12,.22], "siege":[4,-9,.24],
	"axe":[3,-15,.42], "pick":[3,-16,.41], "mallet":[3,-14,.38],
	"logs":[3,-16,.60], "coins":[3,-15,.65], "march":[3,-21,.42],
	"order":[3,-11,.11], "select":[1,-14,.13], "ready":[1,-10,.8],
	"build":[1,-10,.18], "done":[1,-9,.7], "crash":[1,-8,.45],
	"flag":[1,-11,1.], "supply":[1,-11,1.], "warning":[1,-6,1.8],
	"won":[1,-5,0.], "lost":[1,-5,0.]
}
var samples:={}
var channels:Array[AudioStreamPlayer]=[]
var cooldown:={}
var cursor:={}
var levels:=[80,75,80,85]
var combat_time:=0.
const Voices=preload("res://voice_bank.gd")
const NOTICES={
	"build":["開始準備。"], "done":["工程完成。"], "ready":["部隊就緒！"],
	"warning":["我方遭到攻擊！"], "hurt":["需要支援！","有人受傷了！","掩護我！"]
}
var dialogue:=AudioStreamPlayer.new()
var voice_clips:={}
var next_line:={}
var speaking_group:=""

func gain(index:int)->float:
	return linear_to_db(maxf(.0001,levels[index]*.01))
var music:=true
var ambience:=true
var speech:=true
var reply:=""
var response_time:=0.
var tracks:Array[AudioStreamPlayer]=[]

# Unit replies originate at the input boundary. Automatic orders and movement
# ticks share sound effects with player orders, but must never request dialogue.
func respond(key:String,role:String) -> void:
	var bank:Dictionary=Voices.ROLES.get(role,{})
	if bank.has(key): speak(bank.id,key,bank[key])

func speak(id:String,key:String,captions:Array) -> void:
	if not speech or levels[2]==0: return
	var group:=id+"_"+key
	# Repeated clicks still update the destination without restarting the line.
	if key=="order" and group==speaking_group and dialogue.playing: return
	var index:int=next_line.get(group,0)
	var clip:=group+str(index)
	if not voice_clips.has(clip):
		voice_clips[clip]=load("res://art/voices/"+clip+".ogg")
	var stream:AudioStreamOggVorbis=voice_clips[clip]
	if not stream: return
	next_line[group]=(index+1)%captions.size()
	# A move immediately after selection takes precedence. Never queue a backlog.
	dialogue.stop()
	dialogue.stream=stream
	speaking_group=group
	dialogue.volume_db=gain(2)
	dialogue.play()
	reply=captions[index]
	response_time=maxf(1.25,stream.get_length()+.15)

func silence():
	dialogue.stop()
	speaking_group=""
	response_time=0.
	reply=""

func layers(dt:float,quiet:bool):
	if (quiet or not speech or levels[2]==0) and (response_time>0 or dialogue.playing): silence()
	response_time=maxf(0,response_time-dt)
	combat_time=maxf(0,combat_time-dt)
	for i in tracks.size():
		var ch:=tracks[i]
		var active:bool=not quiet and (ambience if i==1 else music) and levels[1 if i==1 else 0]>0
		if active and not ch.playing: ch.play()
		ch.stream_paused=not active
		var target:float=(-23. if i==1 else -18.)+gain(1 if i==1 else 0)-(6. if response_time>0 else 0.)
		if i!=1 and (i==0)==(combat_time>0): target=-60.
		ch.volume_db=move_toward(ch.volume_db,target,dt*20)


func _ready() -> void:
	add_child(dialogue)
	for name in ["valley","woodlands","battle"]:
		var layer:=AudioStreamPlayer.new()
		var loop:AudioStreamOggVorbis=load("res://art/sound/"+name+".ogg")
		loop.loop=true
		layer.stream=loop
		layer.volume_db=-60 if name=="battle" else -35
		add_child(layer)
		tracks.append(layer)
	for key in CLIPS:
		samples[key]=[]
		var count:int=CLIPS[key][0]
		for i in count:
			var suffix:=str(i) if count>1 else ""
			samples[key].append(load("res://art/sound/%s%s.ogg"%[key,suffix]))
	for i in 12:
		var ch:=AudioStreamPlayer.new()
		add_child(ch)
		channels.append(ch)
		if i<7:
			var pan:=AudioEffectPanner.new()
			pans.append(pan)
			var bus:=AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(bus,"Field%d_%d"%[get_instance_id(),i])
			AudioServer.add_bus_effect(bus,pan)
			ch.bus=AudioServer.get_bus_name(bus)
			ch.playback_type=AudioServer.PLAYBACK_TYPE_STREAM

func _exit_tree():
	for i in pans.size():
		var bus:=AudioServer.get_bus_index("Field%d_%d"%[get_instance_id(),i])
		if bus>0: AudioServer.remove_bus(bus)
	pans.clear()

func stop_all() -> void:
	silence()
	combat_time=0.
	for layer in tracks: layer.stop()
	for ch in channels: ch.stop()
	cooldown.clear()

func play(key:String,distance:=0.,balance:=0.) -> void:
	# Battle reports are lower priority than a direct response.
	if NOTICES.has(key) and response_time<=0 and not dialogue.playing:
		speak("notice",key,NOTICES[key])
	if not CLIPS.has(key): return
	if key in FIGHT: combat_time=7.
	if levels[3]==0 or cooldown.get(key,0.)>0: return
	var voice:=0
	match key:
		"won","lost":
			stop_all()
			voice=11
		"warning": voice=10
		"select","order": voice=9
		"ready","build","done","crash","flag","supply": voice=8 if channels[7].playing else 7
		_:
			var combat:=key in FIGHT
			voice=0 if combat else 4
			while voice<(4 if combat else 7) and channels[voice].playing: voice+=1
			if voice==(4 if combat else 7): return
	var ch:=channels[voice]
	if voice<pans.size(): pans[voice].pan=clampf(balance,-.78,.78)
	var index:int=cursor.get(key,0)
	var count:int=CLIPS[key][0]
	ch.stream=samples[key][index]
	ch.volume_db=CLIPS[key][1]+gain(3)-clampf(distance,0.,1.)*10.
	ch.pitch_scale=1.+(index-1)*.024-clampf(distance,0.,1.)*.055 if count>1 else 1.
	if response_time>0:
		if key in FIGHT: ch.volume_db-=3.
		elif key in ["select","order"]: ch.volume_db-=7.
	ch.play()
	cursor[key]=(index+1)%count
	cooldown[key]=CLIPS[key][2]

func mix(g:S,view:Rect2,dt:float,muted:bool) -> void:
	layers(dt,muted or g.result!="")
	for key in cooldown: cooldown[key]=maxf(0.,cooldown[key]-dt)
	if not muted:
		for key in g.cues:
			if g.result!="" and key!=g.result: continue
			var best:=INF
			var balance:=0.
			for at:Vector2i in g.cues[key]:
				if at==S.INVALID:
					best=0.
					balance=0.
					break
				var pos:=(Vector2(at)+Vector2(.5,.5))*Vector2(32,24)
				if not view.has_point(pos) or not g.sight.visible(at): continue
				var offset:=pos-view.get_center()
				var distance:=offset.length()/maxf(1.,view.size.length()*.5)
				if distance<best:
					best=distance
					balance=offset.x/maxf(1.,view.size.x*.5)
			if best<INF: play(key,best,balance)
	g.cues.clear()
