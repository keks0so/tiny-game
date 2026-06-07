class_name BattleCardInstance
extends RefCounted
## Runtime hand card wrapper. Card definitions can stay shared; ownership and
## carryover state belong here.

var card: Card = null
var owner_team: int = Enums.Team.PLAYER
var carried: bool = false
var played: bool = false


static func from_card(source: Card, team: int, is_carried: bool = false):
	var inst = load("res://data/battle_card_instance.gd").new()
	inst.card = source
	inst.owner_team = team
	inst.carried = is_carried
	return inst


func weight() -> int:
	return card.weight if card != null else 0


func clone():
	var inst = get_script().new()
	inst.card = card
	inst.owner_team = owner_team
	inst.carried = carried
	inst.played = played
	return inst
