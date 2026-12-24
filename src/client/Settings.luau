-- Current settings by id. Read them directly, for example Settings.shake.
local Options = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Options"))
local Settings = {} :: { [string]: number }
for _, o in Options do
	Settings[o.id] = o.default
end
return Settings
