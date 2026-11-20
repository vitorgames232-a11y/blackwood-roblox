local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local SoundService=game:GetService("SoundService")
local ContentProvider=game:GetService("ContentProvider")
local library=game:GetService("ReplicatedStorage"):WaitForChild("BLACKWOOD_AudioLibrary")
local player=Players.LocalPlayer
local breath=library:WaitForChild("BreathExhale"):Clone()
breath.Name="BLACKWOOD_ContextBreath"
breath:SetAttribute("BW_AudioCategory","Movement")
breath.Volume=0
breath.Parent=SoundService
local ambient=library:WaitForChild("FarmlandEvening"):Clone()
ambient.Name="BLACKWOOD_FarmlandAmbience"
ambient:SetAttribute("BW_AudioCategory","Ambient")
ambient.Volume=0
ambient.Looped=true
ambient.Parent=SoundService
local ready=false
task.spawn(function()
	pcall(function() ContentProvider:PreloadAsync({breath,ambient}) end)
	ready=true
end)
local timer,lastBreath=0,-10
local mixTween
local function active()
	local character=player.Character
	local humanoid=character and character:FindFirstChildOfClass("Humanoid")
	return player:GetAttribute("InArena")==true and humanoid and humanoid.Health>0
		and player:GetAttribute("Downed")~=true and player:GetAttribute("BW_BossCinematicActive")~=true
end
local function refreshAmbient()
	if mixTween then mixTween:Cancel() end
	local enable=active()
	if enable and ready and ambient.IsLoaded and not ambient.IsPlaying then ambient:Play() end
	mixTween=TweenService:Create(ambient,TweenInfo.new(2.5),{Volume=enable and .075 or 0})
	mixTween:Play()
	if not enable then
		task.delay(2.6,function() if not active() then ambient:Stop() end end)
	end
end
for _,name in {"InArena","Downed","BW_BossCinematicActive"} do
	player:GetAttributeChangedSignal(name):Connect(refreshAmbient)
end
player.CharacterAdded:Connect(function() breath:Stop(); lastBreath=-10 end)
RunService.Heartbeat:Connect(function(dt)
	timer+=dt
	if timer<.2 then return end
	timer=0
	if not ready then return end
	if not active() then breath:Stop(); return end
	if ambient.IsLoaded and not ambient.IsPlaying then refreshAmbient() end
	local stamina=tonumber(player:GetAttribute("BW_Stamina")) or 100
	if stamina<30 and os.clock()-lastBreath>3.4 and breath.IsLoaded and not breath.IsPlaying then
		lastBreath=os.clock()
		breath.Volume=.04+(1-stamina/30)*.09
		breath.PlaybackSpeed=.96
		breath:Play()
	elseif stamina>55 and breath.IsPlaying then
		TweenService:Create(breath,TweenInfo.new(.3),{Volume=0}):Play()
	end
end)

