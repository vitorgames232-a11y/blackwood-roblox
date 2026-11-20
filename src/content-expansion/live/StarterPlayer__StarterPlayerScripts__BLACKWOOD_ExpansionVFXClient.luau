-- Client cosmetics only. Hard distance/rate limits; all instances self-clean.
local RS=game:GetService("ReplicatedStorage")
local Debris=game:GetService("Debris")
local Tween=game:GetService("TweenService")
local library=RS:WaitForChild("BLACKWOOD_ExpansionVFX")
local remote=RS:WaitForChild("CreatureGameRemotes"):WaitForChild("ExpansionFX")
local active=0
remote.OnClientEvent:Connect(function(kind,position,radius)
 local cam=workspace.CurrentCamera
 if typeof(position)~="Vector3" or not cam or (cam.CFrame.Position-position).Magnitude>160 or active>=12 then return end
 active+=1
 local anchor=Instance.new("Part");anchor.Name="BW_ExpansionFX";anchor.Size=Vector3.one*.1;anchor.Transparency=1;anchor.Anchored=true;anchor.CanCollide=false;anchor.CanTouch=false;anchor.CanQuery=false;anchor.Position=position;anchor.Parent=workspace
 local attachment=Instance.new("Attachment");attachment.Parent=anchor
 local duration=kind=="ScreamWarning" and 1.2 or .65
 local color=kind=="MeleeHit" and Color3.fromRGB(175,145,110) or Color3.fromRGB(190,34,50)
 local template=library:FindFirstChild(kind=="ScreamWarning" and "Wind" or kind=="MeleeHit" and "Specs" or "Shockwave")
 if template then
  local p=template:Clone();p.Color=ColorSequence.new(color);p.Rate=0;p.Enabled=false;p.Lifetime=NumberRange.new(.2,duration);p.Speed=kind=="MeleeHit" and NumberRange.new(3,7) or NumberRange.new(0)
  p.Size=NumberSequence.new(kind=="MeleeHit" and .2 or math.clamp(tonumber(radius) or 6,1,12)*1.7)
  p.LightEmission=.55;p.Parent=attachment;p:Emit(kind=="MeleeHit" and 7 or 2)
 end
 if kind=="ScreamWarning" or kind=="ScreamPulse" then
  local ring=Instance.new("Part");ring.Name="ScreamDanger";ring.Shape=Enum.PartType.Cylinder;ring.Size=Vector3.new(.08,1,1);ring.Anchored=true;ring.CanCollide=false;ring.CanQuery=false;ring.CanTouch=false;ring.CastShadow=false;ring.Material=Enum.Material.Neon;ring.Color=color;ring.Transparency=.85
  local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.FilterDescendantsInstances={anchor}
  local hit=workspace:Raycast(position,Vector3.new(0,-15,0),ray)
  ring.CFrame=CFrame.new(hit and hit.Position+Vector3.new(0,.1,0) or position-Vector3.new(0,2.5,0))*CFrame.Angles(0,0,math.pi/2)
  ring.Parent=anchor
  Tween:Create(ring,TweenInfo.new(duration),{Size=Vector3.new(.08,20,20),Transparency=kind=="ScreamPulse" and 1 or .78}):Play()
 end
 Debris:AddItem(anchor,duration+.15)
 task.delay(duration+.2,function() active=math.max(0,active-1) end)
end)

