-- BLACKWOOD client mix. Existing Sound assets and gameplay cues remain the source of truth.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local player = Players.LocalPlayer
local categories = {"Weapons", "Movement", "Creatures", "Ambient", "Interface", "Music", "Supernatural"}
local groups = {}
for _, name in categories do
	local group = SoundService:FindFirstChild("BLACKWOOD_" .. name)
	if not group then
		group = Instance.new("SoundGroup")
		group.Name = "BLACKWOOD_" .. name
		group.Parent = SoundService
	end
	groups[name] = group
	local function refresh()
		local value = player:GetAttribute("BW_Volume_" .. name)
		group.Volume = typeof(value) == "number" and math.clamp(value, 0, 1) or 1
	end
	refresh()
	player:GetAttributeChangedSignal("BW_Volume_" .. name):Connect(refresh)
end

local movementNames = {Running=true, Climbing=true, Landing=true, Jumping=true, Splash=true, Swimming=true, GettingUp=true, FreeFalling=true}
local weaponNames = {Fire=true, Fire2=true, Supressor=true, Slide=true, SlidePull=true, SlideRelease=true,
	MagIn=true, MagOut=true, ShellInsert=true, Click=true, SafetyClick=true, AimUp=true, AimDown=true}
local voices = {}
local registered = setmetatable({}, {__mode="k"})

local function position(sound)
	local parent = sound.Parent
	if parent and parent:IsA("Attachment") then return parent.WorldPosition end
	if parent and parent:IsA("BasePart") then return parent.Position end
end

local function importance(sound)
	local camera = workspace.CurrentCamera
	local p = position(sound)
	local distance = p and camera and (p-camera.CFrame.Position).Magnitude or 150
	local name = sound.Name:lower()
	local urgent = name:find("attack") or name:find("roar") or name:find("bite") or name:find("hit")
	return distance - (urgent and 35 or 0)
end

local function creatureVoice(sound)
	voices[sound] = true
	local active = {}
	for s in voices do
		if not s.Parent or not s.IsPlaying then voices[s] = nil
		else table.insert(active, s) end
	end
	table.sort(active, function(a,b) return importance(a)<importance(b) end)
	for i=7,#active do
		voices[active[i]]=nil
		active[i]:Stop()
	end
end

local function classify(sound)
	local category = sound:GetAttribute("BW_AudioCategory")
	if groups[category] then return category end
	if movementNames[sound.Name] then return "Movement" end
	if weaponNames[sound.Name] or sound:FindFirstAncestor("ACS_Engine") then return "Weapons" end
	local full = sound:GetFullName():lower()
	if full:find("boss") or full:find("seal") or full:find("rune") or full:find("relic") then return "Supernatural" end
	if full:find("zombie") or full:find("infect") or full:find("creature") then
		if not sound.Looped or full:find("humanoid") or full:find("enemy") then return "Creatures" end
	end
	if sound:IsDescendantOf(player.PlayerGui) then return "Interface" end
	if full:find("music") or full:find("theme") then return "Music" end
	if sound:IsDescendantOf(workspace) then return "Ambient" end
	return "Interface"
end

local function register(sound)
	if not sound:IsA("Sound") or registered[sound] then return end
	registered[sound] = true
	-- Preserve unrelated third-party sound groups.
	if sound.SoundGroup and not sound.SoundGroup.Name:find("^BLACKWOOD_") and sound.SoundGroup.Name~="Footsteps" then return end
	local category = classify(sound)
	sound.SoundGroup = groups[category]
	if category == "Creatures" then
		if position(sound) then
			sound.RollOffMinDistance = 6
			sound.RollOffMaxDistance = math.min(sound.RollOffMaxDistance, 100)
			sound.RollOffMode = Enum.RollOffMode.InverseTapered
		end
		sound.Played:Connect(function() creatureVoice(sound) end)
		sound.Ended:Connect(function() voices[sound]=nil end)
		sound.Stopped:Connect(function() voices[sound]=nil end)
		if sound.IsPlaying then creatureVoice(sound) end
	end
end

for _, root in {workspace, player:WaitForChild("PlayerGui"), SoundService} do
	root.DescendantAdded:Connect(register)
	local descendants = root:GetDescendants()
	for index, object in descendants do
		register(object)
		if index % 1000 == 0 then task.wait() end
	end
end

