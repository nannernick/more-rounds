-- Paste your uploaded audio ids here, as numbers. 0 means not uploaded yet: effects fall back to Roblox's
-- built-in sounds and songs stay silent. The files are in audio/; upload them at create.roblox.com > Creations > Audio.
return {
	effects = 70699716446715, -- audio/effects.ogg
	effects2 = 0, -- audio/effects2.ogg (until then older sounds stand in for the ones in it)

	menu = 96552560719186, -- audio/menu.ogg
	shop = 121278775111454, -- audio/shop.ogg
	boss = 101736444467322, -- audio/boss.ogg
	foundry = 108032370148503, -- audio/foundry.ogg
	cold = 135259302444894, -- audio/cold.ogg
	neon = 110243892919304, -- audio/neon.ogg
	sewer = 130800947669510, -- audio/sewer.ogg
	casino = 123299658587820, -- audio/casino.ogg
	greenhouse = 76868070977865, -- audio/greenhouse.ogg
	desert = 0, -- audio/desert.ogg (until then the foundry song plays there)
	station = 90131595779725, -- audio/station.ogg
} :: { [string]: number }
