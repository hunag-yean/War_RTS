extends RefCounted
## Immutable in a running match. The menu edits an independent draft.
const SAVED:=["stock","army","beacons"]
const STOCKS:=["有限","標準","富足"]
const ARMIES:=["小隊","標準"]
const MODES:=["主堡戰","烽火戰"]
const RESOURCES:=[Vector2i(180,130),Vector2i(280,210),Vector2i(500,360)]
const GUARDS:=[3,6]
const HOLD_SECONDS:=60
var stock:=1
var army:=1
var beacons:=false
const SIDES=["標準單挑","王國聯軍","孤軍迎敵","雙方聯軍"]
const STARTS=["隨機","西北","東北","西南","東南"]
const STYLES=["平衡","經濟","快攻","防守","科技","襲擾"]
var practice:=false
var clan:=false
var style:=0
var teams:=0
const BIOMES=["河谷","黑松林","赤岩高地","霜雪荒原","開闊平原"]
var mission:=0
var biome:=0
var spawn:=0

# Only read a small set of match parameters. A link never starts play or replaces a save.
static func parameters(query:String) -> Dictionary:
	var settings:={}
	for item in query.trim_prefix("?").split("&",false):
		var parts:=item.split("=",true,1)
		if parts.size()==2 and parts[0] in ["seed","mode","level","army","stock"]:
			settings[parts[0]]=parts[1]
	return settings

func valid() -> bool:
	return biome>=0 and biome<BIOMES.size() and style>=0 and style<STYLES.size() and teams in [0,1,2,3] and spawn in [0,1,2,3,4] and stock>=0 and stock<STOCKS.size() and army>=0 and army<ARMIES.size()

func copy():
	var other=get_script().new()
	other.stock=stock
	other.army=army
	other.beacons=beacons
	other.practice=practice
	other.clan=clan
	other.style=style
	other.teams=teams
	other.spawn=spawn
	other.biome=biome
	other.mission=mission
	return other

func label() -> String:
	return "%s   ·   %s資源   ·   %s兵力"%[MODES[int(beacons)],STOCKS[stock],ARMIES[army]]
