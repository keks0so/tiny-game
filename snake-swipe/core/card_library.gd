class_name CardLibrary
extends RefCounted
## All implemented cards built in code. Weights are the proposed (non-linear)
## starting values from CARDS §3 — easy to retune here, later move to .tres.
## Laying & Snack are deferred (need multi-unit combat, Tier 2).

static func pool() -> Array:
	return [
		shed_skin(), poison_glands(), boot(), warming(), awp(), fang(),
		mecha_paws(), chained_sock(), black_glasses(), tasty_spring(),
		blood_spit(), miss(),
	]


# ---- cards ----
static func shed_skin() -> Card:
	var c := _card(&"shed_skin", "Shed Skin", 5, Enums.CardType.ABILITY, ["snake"])
	c.effects = [ShedSkinEffect.new()]
	return c


static func poison_glands() -> Card:
	var c := _card(&"poison_glands", "Poison Glands", 4, Enums.CardType.ABILITY, ["snake", "poison"])
	var p := PoisonOnHitEffect.new(); p.magnitude = 1; p.turns = 3
	c.effects = [p]
	return c


static func boot() -> Card:
	# Downside card: self-damage + reposition to center.
	var c := _card(&"boot", "Boot", 2, Enums.CardType.CURSE, ["gear"])
	var d := SelfDamageEffect.new(); d.amount = 2
	c.effects = [d, PlacementEffect.new()]
	return c


static func warming() -> Card:
	var c := _card(&"warming", "Warming", 2, Enums.CardType.STYLE, ["reptile"])
	var w := ReptileSpeedBuffEffect.new(); w.amount = 0.5
	c.effects = [w]
	return c


static func awp() -> Card:
	var c := _card(&"awp", "AWP", 8, Enums.CardType.EQUIPMENT, ["gear"])
	var a := OnStartDamageEnemyEffect.new(); a.amount = 7
	c.effects = [a]
	return c


static func fang() -> Card:
	var c := _card(&"fang", "+ Fang", 7, Enums.CardType.EQUIPMENT, ["snake", "fang"])
	c.effects = [_stat(&"extra_actions", 1.0)]
	return c


static func mecha_paws() -> Card:
	var c := _card(&"mecha_paws", "Mecha-Paws", 3, Enums.CardType.STYLE, ["gear"])
	c.effects = [MovementStyleEffect.new()]
	return c


static func chained_sock() -> Card:
	var c := _card(&"chained_sock", "Chained Sock", 3, Enums.CardType.EQUIPMENT, ["gear"])
	var b := BlockGrantEffect.new(); b.charges = 1
	c.effects = [b]
	return c


static func black_glasses() -> Card:
	var c := _card(&"black_glasses", "Black Glasses", 5, Enums.CardType.EQUIPMENT, ["gear"])
	c.effects = [_stat(&"coolness", 10.0)]
	return c


static func tasty_spring() -> Card:
	var c := _card(&"tasty_spring", "Tasty Spring", 4, Enums.CardType.ABILITY, ["snake"])
	c.effects = [HealLeapActiveEffect.new()]
	return c


static func blood_spit() -> Card:
	var c := _card(&"blood_spit", "Blood Spit", 4, Enums.CardType.ABILITY, ["snake"])
	c.effects = [BloodSpitActiveEffect.new()]
	return c


static func miss() -> Card:
	var c := _card(&"miss", "Miss", 5, Enums.CardType.CURSE, ["curse"])
	c.effects = [MissCurseEffect.new()]
	return c


# ---- helpers ----
static func _card(id: StringName, name: String, weight: int, type: int, tags: Array) -> Card:
	var c := Card.new()
	c.id = id
	c.display_name = name
	c.weight = weight
	c.type = type
	c.tags = tags
	return c


static func _stat(stat: StringName, value: float, mult: bool = false) -> StatModEffect:
	var e := StatModEffect.new()
	e.stat = stat
	e.op = StatModEffect.Op.MULT if mult else StatModEffect.Op.ADD
	e.value = value
	return e
