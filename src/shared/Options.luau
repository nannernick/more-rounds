-- Player settings, in the order the menu shows them. The server only stores values that fit these ranges.
return {
	{ id = "sound", name = "SOUND EFFECTS", kind = "slider", min = 0, max = 100, step = 10, default = 80 },
	{ id = "music", name = "MUSIC", kind = "slider", min = 0, max = 100, step = 10, default = 60 },
	{ id = "shake", name = "SCREEN SHAKE", kind = "slider", min = 0, max = 100, step = 10, default = 100 },
	{ id = "flash", name = "BRIGHT FLASHES", kind = "toggle", min = 0, max = 1, step = 1, default = 1 },
	{ id = "fancy", name = "LIGHTING AND EFFECTS", kind = "toggle", min = 0, max = 1, step = 1, default = 1 },
	{ id = "numbers", name = "DAMAGE NUMBERS", kind = "toggle", min = 0, max = 1, step = 1, default = 1 },
	{ id = "ammoBar", name = "AMMO UNDER CROSSHAIR", kind = "toggle", min = 0, max = 1, step = 1, default = 1 },
	{ id = "cross", name = "CROSSHAIR SIZE", kind = "slider", min = 1, max = 3, step = 1, default = 1 },
}
