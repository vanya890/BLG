extends RefCounted
class_name CharacterCatalog

const CHARACTERS := [
	{"id":"mechanic","name":"Механик","description":"Сбалансирован. Начинает с усиленным пистолетом.","hp":100.0,"speed":260.0,"damage":1.0,"armor":0.0,"ability":"Каждые 5 волн чинит 12% здоровья.","color":"#d6b36f"},
	{"id":"idol","name":"Айдол-заражённая","description":"Быстрая и хрупкая. Волна звука оглушает ближних врагов.","hp":82.0,"speed":292.0,"damage":0.9,"armor":0.0,"ability":"Звуковой импульс раз в 12 секунд.","color":"#d58db9"},
	{"id":"guardian","name":"Страж","description":"Медленная броня. Получает меньше контактного урона.","hp":145.0,"speed":225.0,"damage":1.1,"armor":0.18,"ability":"Раз в 18 секунд получает временный щит.","color":"#83aaa1"}
]

static func get_character(id: String) -> Dictionary:
	for character in CHARACTERS:
		if character.id == id:
			return character.duplicate(true)
	return CHARACTERS[0].duplicate(true)
