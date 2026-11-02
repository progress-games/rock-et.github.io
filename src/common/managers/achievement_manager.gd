extends Node

const APP_ID := '4214860'

var active := false

func _init() -> void:
	OS.set_environment("SteamAppID", APP_ID)
	OS.set_environment("SteamGameID", APP_ID)

func _ready() -> void:
	Steam.steamInit()
	active = Steam.isSteamRunning()
	
	if !active:
		return

func bird_killed() -> void:
	Steam.setAchievement("WHY?")
