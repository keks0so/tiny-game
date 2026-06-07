class_name Card
extends Resource
## A draftable card. Content asset — authored as .tres later. For the skeleton
## we generate "blank" cards in code (CardFactory). Effects are deferred until
## the first real card pack (DESIGN.md §5.1).

@export var id: StringName = &""
@export var display_name: String = ""
@export var weight: int = 1
@export var type: int = Enums.CardType.MISC
@export var tags: Array = []      ## Array[String]; untyped to avoid literal-assignment coupling
@export var effects: Array = []   ## Array[CardEffect]; untyped to avoid load-order coupling
