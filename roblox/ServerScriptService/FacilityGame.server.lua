-- Place this Script in ServerScriptService.
-- Generates the obby, configures the sci-fi lighting, and owns checkpoints,
-- laser traps, speed pads, leaderstats, and the secure stage-skip remote.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local STAGE_COUNT = 5
local STAGE_LENGTH = 180
local BASE_Y = 8
local DATASTORE_NAME = "NullProtocolStage_v1"
local stageStore = DataStoreService:GetDataStore(DATASTORE_NAME)
local checkpoints = {}
local skipUsed = {}
local hazardDebounce = {}
local speedDebounce = {}

-- Dark sci-fi atmosphere. The path lights are generated with the facility below.
Lighting.ClockTime = 0
Lighting.Brightness = 1
Lighting.Ambient = Color3.fromRGB(17, 26, 42)
Lighting.OutdoorAmbient = Color3.fromRGB(5, 9, 18)
Lighting.FogColor = Color3.fromRGB(8, 16, 26)
Lighting.FogStart = 120
Lighting.FogEnd = 520
Lighting.EnvironmentDiffuseScale = 0.15
Lighting.EnvironmentSpecularScale = 0.2
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Density = 0.32
atmosphere.Offset = -0.15
atmosphere.Color = Color3.fromRGB(105, 160, 181)
atmosphere.Decay = Color3.fromRGB(13, 24, 41)
atmosphere.Glare = 0.15
atmosphere.Haze = 1.4
atmosphere.Parent = Lighting
local colorCorrection = Lighting:FindFirstChild("FacilityColor") or Instance.new("ColorCorrectionEffect")
colorCorrection.Name = "FacilityColor"
colorCorrection.Brightness = -0.04
colorCorrection.Contrast = 0.16
colorCorrection.Saturation = -0.18
colorCorrection.TintColor = Color3.fromRGB(174, 220, 236)
colorCorrection.Parent = Lighting

local oldWorld = workspace:FindFirstChild("NullProtocolFacility")
if oldWorld then oldWorld:Destroy() end
local world = Instance.new("Folder")
world.Name = "NullProtocolFacility"
world.Parent = workspace
local remote = ReplicatedStorage:FindFirstChild("SkipFacilityStage") or Instance.new("RemoteEvent")
remote.Name = "SkipFacilityStage"
remote.Parent = ReplicatedStorage
local escapedRemote = ReplicatedStorage:FindFirstChild("FacilityEscaped") or Instance.new("RemoteEvent")
escapedRemote.Name = "FacilityEscaped"
escapedRemote.Parent = ReplicatedStorage

local function part(name, size, cframe, color, material, parent)
	local object = Instance.new("Part")
	object.Name = name
	object.Size = size
	object.CFrame = cframe
	object.Anchored = true
	object.TopSurface = Enum.SurfaceType.Smooth
	object.BottomSurface = Enum.SurfaceType.Smooth
	object.Color = color
	object.Material = material or Enum.Material.Metal
	object.Parent = parent or world
	return object
end

local stageNames = {"INTAKE", "REACTOR", "CORE ACCESS", "SECURITY", "EXTRACTION"}
local stageColors = {
	Color3.fromRGB(68, 237, 224), Color3.fromRGB(101, 173, 255),
	Color3.fromRGB(205, 101, 255), Color3.fromRGB(255, 79, 103),
	Color3.fromRGB(116, 255, 185),
}
local safePads = {}

-- Build a five-sector corridor with short jumps, checkpoint arches, cyan lights,
-- moving red laser bars, and blue speed boosts.
for stage = 1, STAGE_COUNT do
	local startX = (stage - 1) * STAGE_LENGTH
	local accent = stageColors[stage]
	local sector = Instance.new("Folder")
	sector.Name = string.format("Sector%02d_%s", stage, stageNames[stage]:gsub(" ", ""))
	sector.Parent = world

	-- Floor plates have small gaps and gentle height changes, sized for Roblox jumps.
	for platformIndex = 0, 4 do
		local x = startX + platformIndex * 36
		local y = BASE_Y + ((platformIndex == 2 or platformIndex == 4) and 2 or 0)
		local deck = part("Walkway", Vector3.new(33, 2, 24), CFrame.new(x + 16.5, y, 0), Color3.fromRGB(37, 52, 68), Enum.Material.Metal, sector)
		local trim = part("CyanEdge", Vector3.new(33, 0.18, 0.35), CFrame.new(x + 16.5, y + 1.08, -11.7), accent, Enum.Material.Neon, sector)
		trim.CanCollide = false
		if platformIndex == 0 then
			local pad = part("CheckpointPad", Vector3.new(9, 0.35, 9), CFrame.new(x + 7, y + 1.18, 0), Color3.fromRGB(67, 255, 166), Enum.Material.Neon, sector)
			pad.CanCollide = false
			safePads[stage] = {part = pad, cframe = CFrame.new(x + 7, y + 5, 0)}
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(61, 255, 170)
			light.Brightness = 1.5
			light.Range = 18
			light.Parent = pad
		elseif platformIndex == 1 then
			local boost = part("SpeedBoostPad", Vector3.new(9, 0.35, 9), CFrame.new(x + 14, y + 1.18, 0), Color3.fromRGB(48, 153, 255), Enum.Material.Neon, sector)
			boost.CanCollide = false
			local light = Instance.new("PointLight")
			light.Color = boost.Color
			light.Brightness = 1.3
			light.Range = 16
			light.Parent = boost
			boost.Touched:Connect(function(hit)
				local character = hit:FindFirstAncestorOfClass("Model")
				local player = character and Players:GetPlayerFromCharacter(character)
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if not player or not humanoid or humanoid.Health <= 0 or speedDebounce[player] then return end
				speedDebounce[player] = true
				local original = humanoid.WalkSpeed
				humanoid.WalkSpeed = math.max(original, 16) * 2
				task.delay(4, function()
					if humanoid.Parent and humanoid.Health > 0 then humanoid.WalkSpeed = original end
					speedDebounce[player] = nil
				end)
			end)
		end

		-- A raised, lateral laser sweeps vertically so it can be jumped over.
		if platformIndex < 4 then
			local laserX = x + 31
			local laserY = y + 5.2
			local laser = part("MovingLaser", Vector3.new(0.8, 0.65, 21), CFrame.new(laserX, laserY, 0), Color3.fromRGB(255, 40, 58), Enum.Material.Neon, sector)
			laser.CanCollide = false
			laser.CanTouch = true
			local glow = Instance.new("PointLight")
			glow.Color = laser.Color
			glow.Brightness = 2
			glow.Range = 13
			glow.Parent = laser
			local tween = TweenService:Create(laser, TweenInfo.new(1.15 + stage * 0.07, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Position = laser.Position + Vector3.new(0, 2, 0)})
			tween:Play()
			laser.Touched:Connect(function(hit)
				local character = hit:FindFirstAncestorOfClass("Model")
				local player = character and Players:GetPlayerFromCharacter(character)
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if not player or not humanoid or humanoid.Health <= 0 or hazardDebounce[player] then return end
				hazardDebounce[player] = true
				humanoid.Health = 0 -- Instant reset; CharacterAdded restores the saved checkpoint.
				task.delay(1, function() hazardDebounce[player] = nil end)
			end)
		end

		-- Industrial side bulkheads and repeating ceiling lights make the route legible.
		for side = -1, 1, 2 do
			local wall = part("Bulkhead", Vector3.new(33, 18, 1), CFrame.new(x + 16.5, y + 9, side * 14), Color3.fromRGB(18, 30, 44), Enum.Material.Metal, sector)
			wall.Transparency = 0.18
			local strip = part("WallLight", Vector3.new(12, 0.22, 0.18), CFrame.new(x + 16.5, y + 14.5, side * 13.42), accent, Enum.Material.Neon, sector)
			strip.CanCollide = false
			local pointLight = Instance.new("PointLight")
			pointLight.Color = accent
			pointLight.Brightness = 0.55
			pointLight.Range = 26
			pointLight.Parent = strip
		end
	end

	local sign = part("SectorSign", Vector3.new(0.25, 7, 14), CFrame.new(startX + 2, BASE_Y + 8, -12.8), accent, Enum.Material.Neon, sector)
	sign.CanCollide = false
	local signGui = Instance.new("BillboardGui")
	signGui.Size = UDim2.fromOffset(190, 48)
	signGui.StudsOffset = Vector3.new(0, 5, 0)
	signGui.AlwaysOnTop = true
	signGui.Parent = sign
	local signText = Instance.new("TextLabel")
	signText.Size = UDim2.fromScale(1, 1)
	signText.BackgroundTransparency = 1
	signText.Text = string.format("SECTOR 0%d  //  %s", stage, stageNames[stage])
	signText.TextColor3 = accent
	signText.TextStrokeTransparency = 0.55
	signText.Font = Enum.Font.Code
	signText.TextScaled = true
	signText.Parent = signGui
end

-- Extraction platform and portal marker.
local finishX = STAGE_COUNT * STAGE_LENGTH
part("ExtractionDeck", Vector3.new(52, 2, 30), CFrame.new(finishX + 20, BASE_Y, 0), Color3.fromRGB(33, 57, 69), Enum.Material.Metal)
local exit = part("ExtractionPortal", Vector3.new(1.5, 15, 12), CFrame.new(finishX + 26, BASE_Y + 9, 0), Color3.fromRGB(104, 255, 232), Enum.Material.Neon)
exit.CanCollide = false
local exitLight = Instance.new("PointLight")
exitLight.Color = exit.Color
exitLight.Brightness = 4
exitLight.Range = 32
exitLight.Parent = exit
local escaped = {}
exit.Touched:Connect(function(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	local stats = player and player:FindFirstChild("leaderstats")
	local stageValue = stats and stats:FindFirstChild("Stage")
	if player and stageValue and stageValue.Value >= STAGE_COUNT and not escaped[player] then
		escaped[player] = true
		escapedRemote:FireClient(player)
	end
end)

local function saveStage(player, value)
	local key = "player_" .. player.UserId
	task.spawn(function()
		local ok, err = pcall(function() stageStore:SetAsync(key, value) end)
		if not ok then warn("NullProtocol: unable to save stage for " .. player.Name .. ": " .. tostring(err)) end
	end)
end

local function setStage(player, value)
	value = math.clamp(math.floor(value), 1, STAGE_COUNT)
	local stats = player:FindFirstChild("leaderstats")
	local stageValue = stats and stats:FindFirstChild("Stage")
	if not stageValue or value < stageValue.Value then return end
	if value == stageValue.Value then return end
	stageValue.Value = value
	checkpoints[player] = value
	saveStage(player, value)
end

for stage = 1, STAGE_COUNT do
	local checkpointPad = safePads[stage].part
	checkpointPad.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if player then setStage(player, stage) end
	end)
end

remote.OnServerEvent:Connect(function(player)
	local stats = player:FindFirstChild("leaderstats")	
	local stageValue = stats and stats:FindFirstChild("Stage")
	if not stageValue or skipUsed[player] then return end
	if stageValue.Value >= STAGE_COUNT then return end
	skipUsed[player] = true
	setStage(player, stageValue.Value + 1)
	local target = safePads[stageValue.Value]
	if player.Character and target then player.Character:PivotTo(target.cframe) end
end)

local function onPlayerAdded(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = player
	local stageValue = Instance.new("IntValue")
	stageValue.Name = "Stage"
	stageValue.Value = 1
	stageValue.Parent = stats
	local ok, saved = pcall(function() return stageStore:GetAsync("player_" .. player.UserId) end)
	if ok and typeof(saved) == "number" then stageValue.Value = math.clamp(math.floor(saved), 1, STAGE_COUNT) end
	checkpoints[player] = stageValue.Value
	stageValue.Changed:Connect(function(value) checkpoints[player] = value end)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if humanoid then humanoid.WalkSpeed = 16 end
		if root then
			task.wait(0.1)
			local target = safePads[checkpoints[player] or 1]
			if target then character:PivotTo(target.cframe) end
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	local stats = player:FindFirstChild("leaderstats")
	local stageValue = stats and stats:FindFirstChild("Stage")
	if stageValue then saveStage(player, stageValue.Value) end
	checkpoints[player], skipUsed[player], hazardDebounce[player], speedDebounce[player] = nil, nil, nil, nil
end)
for _, player in Players:GetPlayers() do task.spawn(onPlayerAdded, player) end
