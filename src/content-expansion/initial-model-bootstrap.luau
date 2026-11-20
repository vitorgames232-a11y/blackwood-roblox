-- HISTORICAL INITIAL BOOTSTRAP ONLY. See live/ and docs/17-content-expansion.md.
-- Later geometry, emitter, animation and integration fixes are not reproduced here.
local SS=game.ServerStorage
local RS=game.ReplicatedStorage
local E=require(RS.BLACKWOOD_ContentExpansion)
local imports=SS.BLACKWOOD_Expansion_Imports_20261108
local models=RS.ACS_Engine.GunModels
local templates=SS.WeaponTemplates
local results={}
local function clean(root)
 for _,v in root:GetDescendants() do
  if v:IsA("LuaSourceContainer") or v:IsA("RemoteEvent") or v:IsA("RemoteFunction") or v:IsA("BindableEvent") or v:IsA("BindableFunction") or v:IsA("ClickDetector") or v:IsA("ProximityPrompt") then v:Destroy()
  elseif v:IsA("BasePart") then v.Anchored=false;v.CanCollide=false;v.CanTouch=false;v.Massless=true
  elseif v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then v.Enabled=false
  end
 end
end
local function patch(source,lines)
 return (source:gsub("return self%s*$",lines.."\nreturn self"))
end
for _,id in E.Order do
 assert(not templates:FindFirstChild(id),"Already installed: "..id)
 local d=E.Weapons[id]
 local base=templates[d.base]
 local model
 if d.slot<3 then
  for _,v in imports[d.source]:GetDescendants() do
   if v:IsA("Model") and v.Name==d.model and v:FindFirstChild("Handle") then model=v:Clone();break end
  end
  assert(model,"Missing geometry "..id)
  clean(model)
  model.PrimaryPart=model.Handle
  model:PivotTo(CFrame.identity)
  for _,partName in {"Handle","Bolt"} do
   local original=models[d.base]:FindFirstChild(partName)
   local target=model:FindFirstChild(partName)
   if original and target then
    for _,sound in original:GetChildren() do
     if sound:IsA("Sound") and not target:FindFirstChild(sound.Name) then sound:Clone().Parent=target end
    end
   end
  end
  -- Keep the source geometry and ACS attachment positions, use the project's tested animations.
 else
  model=Instance.new("Model")
  local handle=models.Knife.Handle:Clone()
  for _,v in handle:GetDescendants() do
   if not v:IsA("Sound") then v:Destroy() end
  end
  handle.CFrame=CFrame.identity;handle.Transparency=1;handle.Size=Vector3.new(.1,.1,.1)
  handle.Parent=model;model.PrimaryPart=handle
  local mesh
  for _,v in imports[d.source]:GetDescendants() do if v:IsA("BasePart") then mesh=v:Clone();break end end
  assert(mesh,"Missing melee geometry "..id)
  for _,v in mesh:GetDescendants() do if not (v:IsA("DataModelMesh") or v:IsA("SurfaceAppearance") or v:IsA("Decal") or v:IsA("Texture")) then v:Destroy() end end
  local size=mesh.Size
  local length=math.max(size.X,size.Y,size.Z)
  mesh.Size=size*(d.length/length)
  local special=mesh:FindFirstChildOfClass("SpecialMesh")
  if special then special.Scale*=d.length/length end
  local rotation=CFrame.identity
  if size.Z==length then rotation=CFrame.Angles(math.rad(-90),0,0)
  elseif size.X==length then rotation=CFrame.Angles(0,0,math.rad(90)) end
  mesh.CFrame=CFrame.new(0,d.length*.28,0)*rotation
  mesh.Name="Blade";mesh.Parent=model
  clean(model)
  local a=Instance.new("Attachment");a.Name="SwingBase";a.Position=Vector3.new(0,.15,0);a.Parent=handle
  local b=Instance.new("Attachment");b.Name="SwingTip";b.Position=Vector3.new(0,d.length*.75,0);b.Parent=handle
  local trail=Instance.new("Trail");trail.Name="BW_MeleeTrail";trail.Attachment0=a;trail.Attachment1=b;trail.Lifetime=.12;trail.MinLength=.08
  trail.Color=ColorSequence.new(Color3.fromRGB(170,155,132));trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.72),NumberSequenceKeypoint.new(1,1)});trail.LightEmission=.15;trail.Enabled=false;trail.Parent=handle
 end
 model.Name=id;model:SetAttribute("BW_Expansion",true);model:SetAttribute("BW_Source",d.source)
 model.Parent=models
 local tool=Instance.new("Tool");tool.Name=id;tool.RequiresHandle=false;tool.CanBeDropped=false;tool:SetAttribute("BW_Expansion",true);tool:SetAttribute("WeaponId",id)
 local settings=base.ACS_Settings:Clone()
 settings.Name="ACS_Settings"
 local lines=string.format("\n-- BLACKWOOD expansion: authoritative values, no imported code.\nself.gunName=script.Parent.Name\nself.Ammo=%d\nself.AmmoInGun=%d\nself.StoredAmmo=%d\nself.MaxStoredAmmo=%d\nself.TorsoDamage={%d,%d}\nself.LimbDamage={%d,%d}\nself.HeadDamage={%d,%d}\nself.SightAtt=''\nself.BarrelAtt=''\nself.UnderBarrelAtt=''\nself.OtherAtt=''\nself.CanBreak=false",d.mag,d.mag,d.reserve,d.reserve*2,d.damage,d.damage,math.floor(d.damage*.8),math.floor(d.damage*.8),math.floor(d.damage*1.8),math.floor(d.damage*1.8))
 if d.slot<3 then
  lines..=string.format("\nself.ShootRate=%d\nself.ShootType=%d\nself.BulletType=%q\nself.Zoom=%d\nself.Zoom2=%d\nself.FireModes={ChangeFiremode=%s,Semi=true,Burst=false,Auto=%s}\nself.IncludeChamberedBullet=false\nself.SlideLock=%s\nself.TracerEveryXShots=4\nself.TracerColor=Color3.fromRGB(255,192,110)",d.rpm,d.semi and 1 or 3,d.caliber,d.slot==2 and 62 or 60,d.slot==2 and 62 or 60,tostring(not d.semi),tostring(not d.semi),tostring(id~="Model36"))
  lines..=string.format("\nfor _,range in pairs(self.camRecoil) do for i,v in ipairs(range) do range[i]=v*%s end end\nfor _,range in pairs(self.gunRecoil) do for i,v in ipairs(range) do range[i]=v*%s end end",d.recoil,d.recoil)
 else
  lines..=string.format("\nself.BladeRange=%s\nself.BW_MeleeCooldown=%s",d.range,d.cooldown)
 end
 settings.Source=patch(settings.Source,lines);settings.Parent=tool
 local anim=base.ACS_Animations:Clone();anim.Name="ACS_Animations"
 if d.slot==3 then
  local swing=string.format([=[
self.meleeAttack=function(objs)
 local t=%s
 local trail=objs[4].Handle:FindFirstChild("BW_MeleeTrail")
 TS:Create(objs[1],TweenInfo.new(t*.24,Enum.EasingStyle.Sine),{C1=(CFrame.new(.55,-.45,.25)*CFrame.Angles(math.rad(155),math.rad(10),math.rad(-55))):Inverse()}):Play()
 task.wait(t*.24)
 if trail then trail.Enabled=true end
 objs[4].Handle.Swing:Play()
 TS:Create(objs[1],TweenInfo.new(t*.32,Enum.EasingStyle.Quad),{C1=(CFrame.new(-.65,-.9,-.5)*CFrame.Angles(math.rad(105),math.rad(-55),math.rad(40))):Inverse()}):Play()
 task.wait(t*.32)
 if trail then trail.Enabled=false end
 TS:Create(objs[1],TweenInfo.new(t*.44,Enum.EasingStyle.Sine),{C1=self.RArmCFrame:Inverse()}):Play()
 TS:Create(objs[2],TweenInfo.new(t*.44,Enum.EasingStyle.Sine),{C1=self.LArmCFrame:Inverse()}):Play()
 task.wait(t*.44)
end
]=],d.cooldown)
  anim.Source=patch(anim.Source,swing)
 elseif id=="Model36" or id=="MG42" then
  -- Dedicated reload motion: open cylinder / feed cover rather than a pistol magazine.
  local reload=string.format([=[
self.ReloadAnim=function(objs)
 local t=%s
 local gun=objs[4]
 TS:Create(objs[1],TweenInfo.new(t*.2,Enum.EasingStyle.Sine),{C1=(self.RArmCFrame*CFrame.Angles(0,0,math.rad(-28))):Inverse()}):Play()
 TS:Create(objs[2],TweenInfo.new(t*.25,Enum.EasingStyle.Sine),{C1=(self.LArmCFrame*CFrame.new(.15,-.12,.2)):Inverse()}):Play()
 if gun.Handle:FindFirstChild("MagOut") then gun.Handle.MagOut:Play() end
 task.wait(t*.3)
 local motor=gun.Handle:FindFirstChild("Lid") or gun.Handle:FindFirstChild("Mag")
 local initial=motor and motor:IsA("Motor6D") and motor.C0
 if initial then TS:Create(motor,TweenInfo.new(t*.15),{C0=initial*CFrame.Angles(0,0,math.rad(65))}):Play() end
 task.wait(t*.4)
 if initial and motor.Parent then TS:Create(motor,TweenInfo.new(t*.15),{C0=initial}):Play() end
 if gun.Handle:FindFirstChild("MagIn") then gun.Handle.MagIn:Play() end
 TS:Create(objs[1],TweenInfo.new(t*.3),{C1=self.RArmCFrame:Inverse()}):Play()
 TS:Create(objs[2],TweenInfo.new(t*.3),{C1=self.LArmCFrame:Inverse()}):Play()
 task.wait(t*.3)
end
self.TacticalReloadAnim=self.ReloadAnim
]=],d.reload)
  anim.Source=patch(anim.Source,reload)
 end
 anim.Parent=tool;tool.Parent=templates
 table.insert(results,id)
end
game:GetService("ChangeHistoryService"):SetWaypoint("BLACKWOOD 15 new weapon assets")
return game.HttpService:JSONEncode(results)
