-- BLACKWOOD FPS Feel: presentation only; ACS remains the shot/ammo authority.
local RunService = game:GetService("RunService")
local Feel = {}
Feel.__index = Feel

function Feel.Alpha(rate, dt)
	return 1 - math.exp(-rate * math.max(0, dt))
end

function Feel.NominalDirection(muzzle, data)
	-- Exact ACS zeroing expression, shared by the projectile and the reticle.
	return muzzle.LookVector + muzzle.UpVector * (((data.BulletDrop * data.CurrentZero / 4) / data.MuzzleVelocity) / 2)
end

function Feel.SpreadRadians(data, modifiers, spread, speed, ads)
	local divisor = 10 * ((ads and data.Bullets <= 1) and data.AimSpreadReduction or 1)
	return math.rad((spread + speed * data.WalkMult * modifiers.WalkMult) / math.max(.001, divisor))
end

function Feel.Active(player, camera)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return camera and camera.CameraType == Enum.CameraType.Custom
		and player:GetAttribute("InArena") == true and humanoid and humanoid.Health > 0
		and player:GetAttribute("BW_SettingsOpen") ~= true
		and player:GetAttribute("Downed") ~= true
		and player:GetAttribute("HobgoblinShopOpen") ~= true
		and player:GetAttribute("BW_BossCinematicActive") ~= true
		and player:GetAttribute("AwaitingRespawn") ~= true
end

local function amount(player, key)
	local value = player:GetAttribute(key)
	return typeof(value) == "number" and math.clamp(value, 0, 1) or 1
end

function Feel.new(player)
	local self = setmetatable({}, Feel)
	self.player = player
	self.phase, self.moveBlend, self.runBlend = 0, 0, 0
	self.landKick, self.verticalLast = 0, 0
	self.radiusX, self.radiusY, self.opacity = 4, 4, 0
	self.rayClock, self.diagnosticClock, self.distance = 1, 0, 500
	self.rayParams = RaycastParams.new()
	self.rayParams.FilterType = Enum.RaycastFilterType.Exclude
	self.rayParams.IgnoreWater = true
	local gui = Instance.new("ScreenGui")
	gui.Name = "BLACKWOOD_DynamicCrosshair"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = true
	gui.DisplayOrder = 32
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.Parent = player:WaitForChild("PlayerGui")
	self.gui = gui
	local center = Instance.new("Frame")
	center.Name = "NominalAim"
	center.Size = UDim2.fromOffset(0, 0)
	center.BackgroundTransparency = 1
	center.Visible = false
	center.Parent = gui
	self.center = center
	self.lines = {}
	for index, name in {"Left", "Right", "Up", "Down"} do
		local line = Instance.new("Frame")
		line.Name = name
		line.AnchorPoint = Vector2.new(.5, .5)
		line.Size = index <= 2 and UDim2.fromOffset(5, 1) or UDim2.fromOffset(1, 5)
		line.BackgroundColor3 = Color3.fromRGB(230, 226, 215)
		line.BorderSizePixel = 0
		line.Parent = center
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(12, 10, 10)
		stroke.Thickness = 1
		stroke.Transparency = .35
		stroke.Parent = line
		self.lines[index] = line
	end
	self.impactOffset = CFrame.identity
	return self
end

function Feel:Motion(camera, humanoid, root, dt, ads)
	if not Feel.Active(self.player, camera) or not root then
		self.moveBlend, self.runBlend, self.landKick = 0, 0, 0
		return CFrame.identity
	end
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	local velocity = root.AssemblyLinearVelocity
	if grounded and self.verticalLast < -9 then
		self.landKick = math.clamp(-self.verticalLast / 70, 0, .3)
	end
	self.verticalLast = grounded and 0 or velocity.Y
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local moving = grounded and humanoid.MoveDirection.Magnitude > .05 and speed > 1
	local sprint = moving and self.player:GetAttribute("BW_Sprinting") == true
	self.moveBlend += ((moving and math.clamp(speed / 16, 0, 1) or 0) - self.moveBlend) * Feel.Alpha(10, dt)
	self.runBlend += ((sprint and 1 or 0) - self.runBlend) * Feel.Alpha(8, dt)
	self.phase += dt * (moving and math.clamp(speed * .51, 3, 15) or 1.5)
	self.landKick *= math.exp(-12 * dt)
	local scale = amount(self.player, "BW_HeadBob") * (ads and .08 or 1)
	local side = math.sin(self.phase) * (.009 + self.runBlend * .009) * self.moveBlend
	local rise = math.cos(self.phase * 2) * (.007 + self.runBlend * .009) * self.moveBlend - self.landKick * .10
	local localVelocity = root.CFrame:VectorToObjectSpace(velocity)
	local roll = math.sin(self.phase) * (.18 + self.runBlend * .32) * self.moveBlend
		+ math.clamp(-localVelocity.X / 28, -1, 1) * self.runBlend * .35
	return CFrame.new(side * scale, rise * scale, 0)
		* CFrame.Angles(math.rad(-self.landKick * 2 * scale), 0, math.rad(roll * scale))
end

function Feel:UpdateFov(camera, dt, adsFov)
	if not Feel.Active(self.player, camera) then return end
	local target = adsFov or (70 + (self.player:GetAttribute("BW_Sprinting") == true and 10 or 0)
		* amount(self.player, "BW_SprintFOV"))
	camera.FieldOfView += (target - camera.FieldOfView) * Feel.Alpha(adsFov and 14 or 8, dt)
end

-- Weapon inertia is composed inside ACS, never a competing PivotTo/render loop.
function Feel:CameraSwayImpulse(camera, dt)
	local previous = self.weaponLook
	self.weaponLook = camera.CFrame
	if not previous or dt > .15 then return Vector3.zero end
	local pitch, yaw = previous:ToObjectSpace(camera.CFrame):ToOrientation()
	local limit = math.max(dt, 1/240) * 8
	return Vector3.new(-math.clamp(yaw,-limit,limit)*6, -math.clamp(pitch,-limit,limit)*6, 0)
end

function Feel:WeaponMotion(camera, root, dt, ads, busy)
	local velocity = camera.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local previous = self.weaponVelocity or velocity
	self.weaponVelocity = velocity
	local acceleration = (velocity-previous)/math.max(dt,1/240)
	local targetInertia = Vector3.new(
		-math.clamp(acceleration.X/150,-1,1)*.035,
		-math.clamp(math.abs(acceleration.Z)/160,0,1)*.022,
		math.clamp(acceleration.Z/160,-1,1)*.045)
	self.weaponInertia = (self.weaponInertia or Vector3.zero):Lerp(targetInertia,Feel.Alpha(9,dt))
	self.weaponADS = (self.weaponADS or 0) + ((ads and 1 or 0)-(self.weaponADS or 0))*Feel.Alpha(20,dt)
	local scale = amount(self.player,"BW_WeaponSway")*(1-.96*self.weaponADS)*(busy and .3 or 1)
	local gait = self.moveBlend
	local run = self.runBlend
	local phase = self.phase
	local breathing = math.sin(os.clock()*1.65)*.005*(1-gait)
	local horizontal = math.sin(phase)*(.035+.035*run)*gait
	local vertical = math.cos(phase*2)*(.045+.045*run)*gait + breathing - self.landKick*.16
	local depth = math.sin(phase*2)*(.012+.025*run)*gait
		- math.clamp(velocity.Y/55,-1,1)*.025
	local strafe = math.clamp(velocity.X/16,-1,1)
	local pitch = math.sin(phase*2)*(.55+.65*run)*gait-self.landKick*4
	local yaw = math.cos(phase)*.35*gait
	local roll = math.sin(phase)*(.65+.60*run)*gait-strafe*.9
	return CFrame.new((Vector3.new(horizontal,vertical,depth)+self.weaponInertia)*scale)
		*CFrame.Angles(math.rad(pitch*scale),math.rad(yaw*scale),math.rad(roll*scale))
end

function Feel:WeaponSwayScale(ads)
	return amount(self.player, "BW_WeaponSway") * (ads and .15 or 1)
end

function Feel:Hide()
	self.weaponLook, self.weaponVelocity = nil, nil
	self.center.Visible = false
	self.opacity = 0
	self.weapon = nil
end

function Feel:Reticle(camera, muzzle, data, modifiers, spread, speed, ads, blocked, ignore, weapon, dt)
	if not Feel.Active(self.player, camera) or not muzzle or not data or data.Type ~= "Gun" then
		self:Hide()
		return
	end
	local origin = muzzle.WorldPosition
	local direction = Feel.NominalDirection(muzzle.WorldCFrame, data)
	local unit = direction.Unit
	self.rayClock += dt
	-- Occlusion depth is sampled at 30 Hz; projection follows the current muzzle every render.
	if self.rayClock >= 1 / 30 or self.weapon ~= weapon then
		self.rayClock = 0
		self.weapon = weapon
		local filter = table.clone(ignore)
		table.insert(filter, camera)
		self.distance = 500
		for _ = 1, 6 do
			self.rayParams.FilterDescendantsInstances = filter
			local hit = workspace:Raycast(origin, unit * 500, self.rayParams)
			if not hit then break end
			local part = hit.Instance
			local model = part:FindFirstAncestorOfClass("Model")
			local humanoid = model and model:FindFirstChildOfClass("Humanoid")
			if part:IsA("BasePart") and not humanoid and (part.Transparency >= 1 or not part.CanCollide)
				and part.Name ~= "Armor" and part.Name ~= "EShield" then
				table.insert(filter, part)
			else
				self.distance = hit.Distance
				break
			end
		end
	end
	local endpoint = origin + unit * self.distance
	local point, onScreen = camera:WorldToViewportPoint(endpoint)
	local angle = Feel.SpreadRadians(data, modifiers, spread or 0, speed or 0, false)
	local rx, ry = 0, 0
	-- ACS rotates in world XYZ; project the eight corners of that angular distribution.
	for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
		local sampled = CFrame.Angles(angle*x, angle*y, angle*z) * direction
		local projected = camera:WorldToViewportPoint(origin + sampled.Unit * self.distance)
		if projected.Z > 0 then
			rx = math.max(rx, math.abs(projected.X - point.X))
			ry = math.max(ry, math.abs(projected.Y - point.Y))
		end
	end end end
	-- Open immediately to avoid understating spread; recover smoothly.
	self.radiusX = rx > self.radiusX and rx or self.radiusX + (rx - self.radiusX) * Feel.Alpha(18, dt)
	self.radiusY = ry > self.radiusY and ry or self.radiusY + (ry - self.radiusY) * Feel.Alpha(18, dt)
	self.opacity += ((ads and 0 or (blocked and .38 or 1)) - self.opacity) * Feel.Alpha(32, dt)
	self.center.Visible = onScreen and point.Z > 0 and self.opacity > .015
	self.center.Position = UDim2.fromOffset(point.X, point.Y)
	local gapX, gapY = math.max(4, self.radiusX), math.max(4, self.radiusY)
	self.lines[1].Position = UDim2.fromOffset(-gapX - 2.5, 0)
	self.lines[2].Position = UDim2.fromOffset(gapX + 2.5, 0)
	self.lines[3].Position = UDim2.fromOffset(0, -gapY - 2.5)
	self.lines[4].Position = UDim2.fromOffset(0, gapY + 2.5)
	for _, line in self.lines do
		line.BackgroundTransparency = 1 - self.opacity
		line.BackgroundColor3 = blocked and Color3.fromRGB(161, 45, 47) or Color3.fromRGB(230, 226, 215)
		line.UIStroke.Transparency = 1 - self.opacity * .65
	end
	self.diagnosticClock += dt
	if RunService:IsStudio() and self.diagnosticClock >= .1 then
		self.diagnosticClock = 0
		self.gui:SetAttribute("SpreadDegrees", math.deg(angle))
		self.gui:SetAttribute("RadiusPixels", Vector2.new(rx, ry))
		self.gui:SetAttribute("NominalPoint", endpoint)
		self.gui:SetAttribute("ProjectedPoint", Vector2.new(point.X, point.Y))
		self.gui:SetAttribute("ADS", ads)
		self.gui:SetAttribute("Blocked", blocked)
		self.gui:SetAttribute("RayDistance", self.distance)
	end
end

function Feel:Destroy()
	if self.gui then self.gui:Destroy() end
end

return Feel

