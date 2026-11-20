-- MANUAL recovery for the 2026-11-08/09 content expansion. NOT executed automatically.
-- Review later edits before use: this restores whole Sources from the dated checkpoint.
assert(not game:GetService("RunService"):IsRunning(), "Stop Play before restoring")
local SS=game:GetService("ServerStorage")
local checkpoint=assert(SS:FindFirstChild("BLACKWOOD_Expansion_Checkpoint_20261108"), "Missing checkpoint")
local function resolve(path)
 local target=game
 for _,name in string.split(path,".") do
  target=target:FindFirstChild(name)
  if not target then return nil end
 end
 return target
end
local sources={}
for _,copy in checkpoint:GetChildren() do
 local path=copy:GetAttribute("OriginalPath")
 local target=path and resolve(path)
 assert(target and target:IsA("LuaSourceContainer"), "Missing source target: "..tostring(path))
 table.insert(sources,{target=target,copy=copy})
end
game:GetService("ChangeHistoryService"):SetWaypoint("Before content expansion rollback")
local retired=Instance.new("Folder")
retired.Name="BLACKWOOD_Expansion_RolledBack_"..os.date("%Y%m%d_%H%M%S")
retired.Parent=SS
local current=Instance.new("Folder") current.Name="SourcesBeforeRollback" current.Parent=retired
for _,entry in sources do
 local copy=Instance.new("ModuleScript")
 copy.Name=entry.target.Name copy.Source=entry.target.Source
 copy:SetAttribute("OriginalPath",entry.target:GetFullName()) copy.Parent=current
 entry.target.Source=entry.copy.Source
end
local ids={"MP7A2","STG44","MCX","HK417","MG42","M1911","Beretta92","Glock18C","Model36","DesertEagle","Crowbar","BaseballBat","Machete","FireAxe","Sledgehammer"}
for _,path in {"ServerStorage.WeaponTemplates","ReplicatedStorage.ACS_Engine.GunModels","ReplicatedStorage.WeaponPreviewModels"} do
 local parent=resolve(path)
 local archive=Instance.new("Folder") archive.Name=path archive.Parent=retired
 if parent then for _,id in ids do local item=parent:FindFirstChild(id) if item then item.Parent=archive end end end
end
for _,path in {"ReplicatedStorage.BLACKWOOD_ContentExpansion","ReplicatedStorage.BLACKWOOD_ExpansionVFX","ReplicatedStorage.CreatureGameRemotes.ExpansionFX","ServerScriptService.BLACKWOOD_AI.ExpansionEnemies","StarterPlayer.StarterPlayerScripts.BLACKWOOD_ExpansionVFXClient"} do
 local item=resolve(path)
 if item then
  if item:IsA("BaseScript") then item.Disabled=true end
  item:SetAttribute("PreRollbackPath",path)
  item.Parent=retired
 end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Content expansion sources restored")
print("Checkpoint restored; removed expansion assets retained in "..retired:GetFullName())

