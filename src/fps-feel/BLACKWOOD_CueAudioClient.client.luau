-- UI cues subscribe to existing results; no purchases, rewards or wave state are created here.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local SoundService=game:GetService("SoundService")
local player=Players.LocalPlayer
local remotes=RS:WaitForChild("CreatureGameRemotes")
local models=RS:WaitForChild("ACS_Engine"):WaitForChild("GunModels")
local mp5=models:WaitForChild("MP5"):WaitForChild("Handle")
local sounds={}
local last={}
local function add(name,source,volume,pitch,category)
	if not source or not source:IsA("Sound") then return end
	local sound=source:Clone()
	sound.Name="BLACKWOOD_Cue_"..name
	sound.Volume=volume
	sound.PlaybackSpeed=pitch
	sound.Looped=false
	sound:SetAttribute("BW_AudioCategory",category or "Interface")
	sound.Parent=SoundService
	sounds[name]=sound
end
add("Open",mp5:FindFirstChild("MagOut"),.12,.85)
add("Close",mp5:FindFirstChild("MagIn"),.08,.85)
add("Category",mp5:FindFirstChild("SafetyClick"),.055,1.1)
add("Purchase",mp5:FindFirstChild("MagIn"),.17,1.08)
add("Denied",mp5:FindFirstChild("Click"),.10,.75)
local seal=RS:WaitForChild("BLACKWOOD_AudioLibrary"):WaitForChild("SealChime")
add("Magic",seal,.16,1,"Supernatural")
add("Wave",seal,.12,1.25,"Supernatural")
add("Victory",seal,.16,.8,"Supernatural")
add("FinalHunt",mp5:FindFirstChild("SafetyClick"),.08,.8)
local function cue(name,cooldown)
	local sound=sounds[name]
	if not sound or os.clock()-(last[name] or -100)<(cooldown or .2) then return end
	last[name]=os.clock()
	sound:Play()
end
remotes:WaitForChild("HobgoblinOpen").OnClientEvent:Connect(function() cue("Open") end)
remotes:WaitForChild("HobgoblinClose").OnClientEvent:Connect(function() cue("Close") end)
remotes:WaitForChild("HobgoblinResult").OnClientEvent:Connect(function(result)
	if type(result)~="table" then return end
	cue((result.success==true or result.ok==true) and "Purchase" or "Denied")
end)
remotes:WaitForChild("HobgoblinFX").OnClientEvent:Connect(function(kind)
	if kind=="Revelation" or kind=="SoulExplosion" or kind=="Enchant" or kind=="Relic" then cue("Magic",2) end
end)
local hooked=setmetatable({}, {__mode="k"})
local function hook(object)
	if object:IsA("GuiButton") and object.Parent and object.Parent.Name=="Tabs"
		and object:FindFirstAncestor("BLACKWOOD_HobgoblinShop") and not hooked[object] then
		hooked[object]=true
		object.Activated:Connect(function() cue("Category") end)
	end
end
player.PlayerGui.DescendantAdded:Connect(hook)
for _,object in player.PlayerGui:GetDescendants() do hook(object) end
local previousRemaining=tonumber(workspace:GetAttribute("ZombieRemaining")) or 0
workspace:GetAttributeChangedSignal("ZombieWave"):Connect(function()
	if player:GetAttribute("InArena")==true then cue("Wave",3) end
end)
workspace:GetAttributeChangedSignal("ZombieRemaining"):Connect(function()
	local remaining=tonumber(workspace:GetAttribute("ZombieRemaining")) or 0
	if player:GetAttribute("InArena")==true then
		if previousRemaining>5 and remaining>0 and remaining<=5 then cue("FinalHunt",4) end
		if previousRemaining>0 and remaining==0 then cue("Victory",4) end
	end
	previousRemaining=remaining
end)
local cinematic=RS:WaitForChild("BLACKWOOD_BossCinematic")
cinematic.OnClientEvent:Connect(function(action)
	if action=="Defeated" and player:GetAttribute("InArena")==true then cue("Victory",4) end
end)

