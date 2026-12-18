extends RefCounted
## Stable IDs match Battle.Soldier.sprite and the portrait resources.
const Actor = preload("res://guard/guard.gd")
const SHIELD = preload("res://guard/guard.tscn")
const IDS := [
	"blue_guard","blue_ranger","blue_rider","blue_elite","blue_hero","blue_cleric",
	"blue_worker","blue_catapult","blue_flier","blue_warship","blue_tanker",
	"red_raider","red_spear","red_cyclops","red_elite","red_hero","red_shaman",
	"red_worker","red_catapult","red_flier","red_warship","red_tanker"
]
const LARGE := ["red_cyclops","red_elite"]
const MOUNTED := ["blue_rider","blue_elite"]
const MELEE := ["待命","行軍","劈砍","橫掃","防守","受擊","倒地"]
const SHIPS := ["停泊","航行","左舷","右舷","轉帆","受擊","沉沒"]
const CARGO := ["停泊","航行","裝載","卸貨","轉帆","受擊","沉沒"]
const SIEGE := ["待命","推進","拋射","高拋","蓄力","受擊","傾覆"]
const SPELL := ["待命","行軍","施法","祈咒","防守","受擊","倒地"]
const BOW := ["待命","行軍","放箭","側射","防守","受擊","倒地"]
const LABELS := {
	"blue_guard":["待命","行軍","斬擊","突刺","架盾","受擊","倒地"],
	"blue_rider":["待命","奔馳","槍刺","劈擊","架盾","受擊","倒地"],
	"blue_elite":["待命","奔馳","重擊","橫掃","架盾","受擊","倒地"],
	"blue_hero":["待命","行軍","斬擊","突刺","架盾","受擊","倒地"],
	"blue_cleric":SPELL,"red_shaman":SPELL,
	"blue_ranger":BOW,"red_spear":["待命","行軍","投矛","側投","防守","受擊","倒地"],
	"blue_catapult":SIEGE,"red_catapult":SIEGE,
	"blue_flier":["盤旋","飛行","俯擊","側擊","展翼","受擊","墜落"],
	"red_flier":["盤旋","飛行","吐息","掃射","展翼","受擊","墜落"],
	"blue_warship":SHIPS,"red_warship":SHIPS,"blue_tanker":CARGO,"red_tanker":CARGO,
}

static func create(id: String, battle := false) -> Actor:
	var actor: Actor
	if id == "blue_guard":
		actor = SHIELD.instantiate()
	else:
		actor = Actor.new()
		var mesh: PackedScene = load("res://army/"+id+".glb")
		var model := mesh.instantiate()
		model.name = "Model"
		actor.add_child(model)
	actor.unit_id = id
	if battle:
		var size := Actor.BATTLE_SCALE
		if id in MOUNTED: size = 0.54
		elif id in LARGE: size = 0.84
		elif id.ends_with("catapult"): size = 0.61
		elif id.ends_with("worker"): size = 0.66
		actor.get_node("Model").scale = Vector3.ONE * size
	return actor

static func contact(id: String) -> float:
	return 0.50 if id in LARGE else 0.35
