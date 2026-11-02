local Workspace=game:GetService("Workspace")

local StimulusService={}

local stimuli={}
local lastEmission=setmetatable({},{__mode="k"})
local MAX_STIMULI=96
local MAX_AGE=8

local function now()
 return Workspace:GetServerTimeNow()
end

local function prune(current)
 for index=#stimuli,1,-1 do
  if current-stimuli[index].createdAt>MAX_AGE then
   table.remove(stimuli,index)
  end
 end
 while #stimuli>MAX_STIMULI do table.remove(stimuli,1) end
end

function StimulusService.Emit(position,radius,kind,source)
 if typeof(position)~="Vector3" or typeof(radius)~="number" then return false end
 if radius~=radius or radius<1 or radius>260 then return false end
 local current=now()
 prune(current)
 table.insert(stimuli,{
  position=position,
  radius=radius,
  kind=tostring(kind or "Noise"),
  source=source,
  createdAt=current,
 })
 return true
end

function StimulusService.EmitShot(player,suppressed)
 if not player or not player:IsA("Player") then return false end
 if player:GetAttribute("InArena")~=true or player:GetAttribute("Downed")==true then return false end
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if not root or not humanoid or humanoid.Health<=0 then return false end
 local current=now()
 if current-(lastEmission[player] or -math.huge)<.07 then return false end
 lastEmission[player]=current
 return StimulusService.Emit(root.Position,suppressed and 48 or 128,suppressed and "SuppressedShot" or "Gunshot",player)
end

function StimulusService.Query(position,maxAge)
 if typeof(position)~="Vector3" then return nil end
 local current=now()
 prune(current)
 local ageLimit=math.clamp(tonumber(maxAge) or 4,.1,MAX_AGE)
 local best,bestScore
 for index=#stimuli,1,-1 do
  local stimulus=stimuli[index]
  local age=current-stimulus.createdAt
  if age<=ageLimit then
   local distance=(stimulus.position-position).Magnitude
   if distance<=stimulus.radius then
    local score=(1-distance/math.max(stimulus.radius,1))*(1-age/ageLimit)
    if not bestScore or score>bestScore then
     best=stimulus
     bestScore=score
    end
   end
  end
 end
 return best,bestScore
end

function StimulusService.Clear()
 table.clear(stimuli)
end

return StimulusService
