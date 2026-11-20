-- Optional rollback. Run manually in Studio Command Bar, Edit mode.
-- Review later changes and save a copy first. This utility has NOT been executed.
assert(not game:GetService("RunService"):IsRunning(), "Stop Play before restoring")
local checkpoint = game.ServerStorage:FindFirstChild("BLACKWOOD_FPSFeel_Checkpoint_20261107_185318")
assert(checkpoint, "Checkpoint not found")
local HttpService = game:GetService("HttpService")
local index = {}
for i, object in game:GetDescendants() do
 local path = object:GetFullName()
 index[path] = index[path] or {}
 table.insert(index[path], object)
 if i % 1000 == 0 then task.wait() end
end
local function unique(path)
 local matches = index[path]
 assert(matches and #matches == 1, "Missing or ambiguous path: "..path)
 return matches[1]
end
local scripts, sounds = {}, {}
for _, saved in checkpoint:GetChildren() do
 if saved:IsA("ModuleScript") then
  local target = unique(saved:GetAttribute("OriginalPath"))
  assert(target.ClassName == saved:GetAttribute("OriginalClass"), "Class changed: "..target.Name)
  table.insert(scripts, {target=target, source=saved.Source, enabled=saved:GetAttribute("OriginalEnabled")})
 end
end
for _, saved in checkpoint.AudioProperties:GetChildren() do
 local original = HttpService:JSONDecode(saved.Value)
 local target = unique(original.path)
 assert(target:IsA("Sound"), original.path)
 table.insert(sounds, {target=target, original=original})
end
-- Preflight completed; all original objects must exist before any write.
game:GetService("ChangeHistoryService"):SetWaypoint("Before BLACKWOOD FPS Feel rollback")
for _, item in scripts do
 item.target.Source = item.source
 if item.target:IsA("BaseScript") then item.target.Enabled = item.enabled end
end
for _, item in sounds do
 local s, original = item.target, item.original
 s:Stop()
 s.SoundId=original.SoundId; s.Volume=original.Volume; s.Looped=original.Looped
 s.Playing=original.Playing
end
local newNames = {
 "BLACKWOOD_CharacterSounds", "BLACKWOOD_AudioMixClient", "BLACKWOOD_FeelSettingsClient",
 "BLACKWOOD_ContextAudioClient", "BLACKWOOD_CreatureAudioClient", "BLACKWOOD_CueAudioClient",
}
for _, name in newNames do
 local object=game.StarterPlayer.StarterPlayerScripts:FindFirstChild(name)
 if object then object:Destroy() end
end
for _, name in {"BLACKWOOD_FPSFeel","BLACKWOOD_AudioLibrary"} do
 local object=game.ReplicatedStorage:FindFirstChild(name)
 if object then object:Destroy() end
end
game:GetService("ChangeHistoryService"):SetWaypoint("BLACKWOOD FPS Feel restored")
print("FPS Feel rollback complete. Checkpoint retained. Review and save the place.")

