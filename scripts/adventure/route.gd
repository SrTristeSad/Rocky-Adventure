extends RefCounted
# Coordinates are in 16 px tiles. Each area has continuous ground, a purpose
# and deliberately placed habitat art. No legacy level JSON is used.
const AREAS: Array[Dictionary] = [
	{
		"name":"Trilha da floresta", "hint":"Siga pela trilha até o povoado.",
		"width":86,"height":23,"spawn":[3,15],"goal":[84,15],
		"ground":[[0,15,17,8],[17,14,15,9],[32,15,13,8],[45,16,13,7],[58,15,13,8],[71,15,15,8]],
		"decor":[[5,15,0,140],[10,15,2,154],[14,15,3,54],[20,14,0,136],[27,14,2,158],[30,14,4,40],[35,15,3,56],[40,15,0,150],[48,16,2,140],[54,16,3,56],[60,15,0,150],[67,15,2,144],[73,15,0,144],[79,15,3,48]],
		"enemies":[[24,14,20,30,"boar"],[49,16,46,55,"snail"]],
		"shelters":[],"hives":[],"rest":[10,15]
	},
	{
		"name":"Povoado na floresta","hint":"Descanse no abrigo ou siga para o bosque.",
		"width":48,"height":23,"spawn":[3,15],"goal":[46,15],
		"ground":[[0,15,48,8]],
		"decor":[[4,15,0,142],[8,15,3,52],[37,15,2,150],[43,15,0,148]],
		"enemies":[],"shelters":[[16,15],[29,15]],"hives":[],"rest":[16,15]
	},
	{
		"name":"Bosque profundo","hint":"Encontre a entrada da masmorra.",
		"width":80,"height":23,"spawn":[3,15],"goal":[77,15],
		"ground":[[0,15,14,8],[14,14,12,9],[26,15,13,8],[39,16,15,7],[54,15,26,8]],
		"decor":[[6,15,0,155],[12,15,3,48],[19,14,2,160],[25,14,0,145],[32,15,2,160],[37,15,4,36],[44,16,0,152],[50,16,3,48],[58,15,2,155],[64,15,0,150],[69,15,3,52],[77,15,5,112]],
		"enemies":[[19,11,15,24,"bee"],[46,16,41,52,"snail"],[62,15,57,68,"boar"]],
		"shelters":[],"hives":[[19,10]],"rest":[3,15],"dungeon_entrance":true
	},
	{
		"name":"Masmorra — antigas celas","hint":"Procure a chave da passagem de pedra.",
		"theme":"dungeon","width":76,"height":23,"spawn":[3,15],"goal":[73,15],
		"ground":[[0,15,20,8],[20,16,16,7],[36,15,40,8]],
		"ceiling":[0,4,76,4],
		"decor":[],"shelters":[],"hives":[],"rest":[3,15],
		"enemies":[[26,16,22,33,"skeleton"],[48,15,43,53,"skeleton"]],
		"columns":[10,20,36,55,66],
		"cells":[14,17,29,32],
		"torches":[7,24,39,53,69],
		"chest":[41,15],
		"gate":[59,8,1,7]
	},
	{
		"name":"Galeria subterrânea","hint":"Atravesse o corredor ou suba pela galeria.",
		"theme":"dungeon","width":92,"height":25,"spawn":[3,18],"goal":[89,18],
		"ground":[[0,18,92,7]],
		"ceiling":[0,4,92,4],
		"gallery":[[9,16,5,1],[14,14,5,1],[19,12,50,1],[69,14,5,1],[74,16,5,1]],
		"supports":[[10,17],[16,15],[23,13],[35,13],[48,13],[61,13],[71,15],[76,17]],
		"decor":[],"shelters":[],"hives":[],"rest":[47,12],"rest_enabled":true,
		"enemies":[[28,18,25,36,"skeleton"],[54,18,43,64,"skeleton_guard"]],
		"columns":[5,84],
		"cells":[],
		"torches":[6,83],
		"wall_torches":[[15,12],[29,10],[47,10],[62,10],[25,15],[48,15],[67,15]],
		"lower_exit":true
	}
]

static func area_data(index: int) -> Dictionary:
	var result: Dictionary = AREAS[index].duplicate(true)
	result.merge({"theme":"forest","region":1,"stage":index+1,"adventure":true,"objective":result["hint"]})
	return result
