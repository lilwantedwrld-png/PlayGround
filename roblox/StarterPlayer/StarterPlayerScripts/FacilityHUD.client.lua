-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
-- Creates the replicated stage HUD and asks the server to perform a validated skip.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local skipRemote = ReplicatedStorage:WaitForChild("SkipFacilityStage")
local escapedRemote = ReplicatedStorage:WaitForChild("FacilityEscaped")
local stageNames = {"INTAKE", "REACTOR", "CORE ACCESS", "SECURITY", "EXTRACTION"}
local cyan = Color3.fromRGB(113, 245, 238)
local background = Color3.fromRGB(8, 16, 28)

local gui = Instance.new("ScreenGui")
gui.Name = "FacilityHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 10
gui.Parent = player:WaitForChild("PlayerGui")

local function addCorner(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end
local function addStroke(object, color, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Transparency = transparency or 0
	stroke.Thickness = 1
	stroke.Parent = object
end

local card = Instance.new("Frame")
card.Name = "StageCard"
card.Position = UDim2.new(0, 24, 0, 24)
card.Size = UDim2.fromOffset(244, 94)
card.BackgroundColor3 = background
card.BackgroundTransparency = 0.15
card.Parent = gui
addCorner(card, 8)
addStroke(card, Color3.fromRGB(90, 133, 153), 0.55)

local header = Instance.new("TextLabel")
header.BackgroundTransparency = 1
header.Position = UDim2.fromOffset(16, 11)
header.Size = UDim2.new(1, -32, 0, 15)
header.Font = Enum.Font.Code
header.Text = "●  YOUR PROGRESS"
header.TextColor3 = Color3.fromRGB(140, 165, 184)
header.TextSize = 11
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = card

local stageText = Instance.new("TextLabel")
stageText.Name = "StageText"
stageText.BackgroundTransparency = 1
stageText.Position = UDim2.fromOffset(14, 27)
stageText.Size = UDim2.new(1, -28, 0, 46)
stageText.Font = Enum.Font.GothamBlack
stageText.Text = "01 / 05"
stageText.TextColor3 = Color3.fromRGB(241, 250, 255)
stageText.TextSize = 28
stageText.TextXAlignment = Enum.TextXAlignment.Left
stageText.Parent = card

local sectorText = Instance.new("TextLabel")
sectorText.BackgroundTransparency = 1
sectorText.AnchorPoint = Vector2.new(1, 0)
sectorText.Position = UDim2.new(1, -14, 0, 45)
sectorText.Size = UDim2.fromOffset(110, 20)
sectorText.Font = Enum.Font.Code
sectorText.Text = "INTAKE"
sectorText.TextColor3 = cyan
sectorText.TextSize = 11
sectorText.TextXAlignment = Enum.TextXAlignment.Right
sectorText.Parent = card

local track = Instance.new("Frame")
track.Position = UDim2.new(0, 15, 1, -10)
track.Size = UDim2.new(1, -30, 0, 2)
track.BackgroundColor3 = Color3.fromRGB(40, 57, 72)
track.BorderSizePixel = 0
track.Parent = card
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.new(0.2, 0, 1, 0)
fill.BackgroundColor3 = cyan
fill.BorderSizePixel = 0
fill.Parent = track

local skip = Instance.new("TextButton")
skip.Name = "SkipStage"
skip.AnchorPoint = Vector2.new(1, 0)
skip.Position = UDim2.new(1, -24, 0, 24)
skip.Size = UDim2.fromOffset(154, 48)
skip.BackgroundColor3 = Color3.fromRGB(11, 27, 39)
skip.BackgroundTransparency = 0.08
skip.AutoButtonColor = true
skip.Font = Enum.Font.Code
skip.Text = "SKIP STAGE   →"
skip.TextColor3 = Color3.fromRGB(202, 255, 251)
skip.TextSize = 13
skip.Parent = gui
addCorner(skip, 6)
addStroke(skip, Color3.fromRGB(77, 192, 190), 0.35)

local hint = Instance.new("TextLabel")
hint.AnchorPoint = Vector2.new(1, 0)
hint.Position = UDim2.new(1, -24, 0, 76)
hint.Size = UDim2.fromOffset(154, 17)
hint.BackgroundTransparency = 1
hint.Font = Enum.Font.Code
hint.Text = "ONE-TIME OVERRIDE"
hint.TextColor3 = Color3.fromRGB(109, 133, 151)
hint.TextSize = 9
hint.Parent = gui

local message = Instance.new("TextLabel")
message.AnchorPoint = Vector2.new(0.5, 0)
message.Position = UDim2.new(0.5, 0, 0, 30)
message.Size = UDim2.fromOffset(330, 34)
message.BackgroundColor3 = background
message.BackgroundTransparency = 0.18
message.Font = Enum.Font.Code
message.Text = ""
message.TextColor3 = cyan
message.TextSize = 14
message.Visible = false
message.Parent = gui
addCorner(message, 6)
addStroke(message, cyan, 0.65)

local leaderstats = player:WaitForChild("leaderstats")
local stageValue = leaderstats:WaitForChild("Stage")
local skipPending = false
local function refresh()
	local value = math.clamp(stageValue.Value, 1, 5)
	stageText.Text = string.format("%02d / 05", value)
	sectorText.Text = stageNames[value]
	TweenService:Create(fill, TweenInfo.new(0.25), {Size = UDim2.new(value / 5, 0, 1, 0)}):Play()
	if value >= 5 then
		hint.Text = "EXTRACTION ROUTE OPEN"
		skip.Text = "FINAL SECTOR"
		skip.Active = false
		skip.AutoButtonColor = false
		skip.BackgroundTransparency = 0.55
	elseif skipPending then
		skip.Text = "OVERRIDE SENT"
		hint.Text = "ROUTE RE-CALIBRATING"
	else
		skip.Text = "SKIP STAGE   →"
		hint.Text = "ONE-TIME OVERRIDE"
		skip.Active = true
		skip.AutoButtonColor = true
		skip.BackgroundTransparency = 0.08
	end
end
stageValue.Changed:Connect(refresh)
refresh()
skip.Activated:Connect(function()
	if skipPending or stageValue.Value >= 5 then return end
	skipPending = true
	refresh()
	skipRemote:FireServer()
	task.delay(2.5, function()
		skipPending = false
		refresh()
	end)
end)

-- Full-screen extraction overlay.
local victory = Instance.new("Frame")
victory.Name = "VictoryOverlay"
victory.Position = UDim2.fromScale(0, 0)
victory.Size = UDim2.fromScale(1, 1)
victory.BackgroundColor3 = Color3.fromRGB(5, 10, 18)
victory.BackgroundTransparency = 0.08
victory.Visible = false
victory.ZIndex = 50
victory.Parent = gui

local vignette = Instance.new("Frame")
vignette.Position = UDim2.fromScale(0, 0)
vignette.Size = UDim2.fromScale(1, 1)
vignette.BackgroundColor3 = Color3.fromRGB(62, 210, 201)
vignette.BackgroundTransparency = 0.94
vignette.ZIndex = 51
vignette.Parent = victory

local victoryCard = Instance.new("Frame")
victoryCard.AnchorPoint = Vector2.new(0.5, 0.5)
victoryCard.Position = UDim2.fromScale(0.5, 0.5)
victoryCard.Size = UDim2.fromOffset(430, 280)
victoryCard.BackgroundColor3 = background
victoryCard.BackgroundTransparency = 0.08
victoryCard.ZIndex = 52
victoryCard.Parent = victory
addCorner(victoryCard, 10)
addStroke(victoryCard, cyan, 0.35)

local victoryMark = Instance.new("TextLabel")
victoryMark.Position = UDim2.fromOffset(0, 24)
victoryMark.Size = UDim2.new(1, 0, 0, 54)
victoryMark.BackgroundTransparency = 1
victoryMark.Font = Enum.Font.GothamBlack
victoryMark.Text = "✓"
victoryMark.TextColor3 = cyan
victoryMark.TextSize = 48
victoryMark.ZIndex = 53
victoryMark.Parent = victoryCard

local victoryKicker = Instance.new("TextLabel")
victoryKicker.Position = UDim2.fromOffset(20, 88)
victoryKicker.Size = UDim2.new(1, -40, 0, 18)
victoryKicker.BackgroundTransparency = 1
victoryKicker.Font = Enum.Font.Code
victoryKicker.Text = "TRANSMISSION RESTORED"
victoryKicker.TextColor3 = Color3.fromRGB(140, 165, 184)
victoryKicker.TextSize = 10
victoryKicker.ZIndex = 53
victoryKicker.Parent = victoryCard

local victoryTitle = Instance.new("TextLabel")
victoryTitle.Position = UDim2.fromOffset(20, 112)
victoryTitle.Size = UDim2.new(1, -40, 0, 70)
victoryTitle.BackgroundTransparency = 1
victoryTitle.Font = Enum.Font.GothamBlack
victoryTitle.Text = "YOU MADE IT\nOUT ALIVE"
victoryTitle.TextColor3 = Color3.fromRGB(241, 250, 255)
victoryTitle.TextSize = 34
victoryTitle.ZIndex = 53
victoryTitle.Parent = victoryCard

local closeVictory = Instance.new("TextButton")
closeVictory.AnchorPoint = Vector2.new(0.5, 0)
closeVictory.Position = UDim2.new(0.5, 0, 1, -48)
closeVictory.Size = UDim2.fromOffset(170, 38)
closeVictory.BackgroundColor3 = Color3.fromRGB(54, 183, 178)
closeVictory.BackgroundTransparency = 0.12
closeVictory.Font = Enum.Font.Code
closeVictory.Text = "CONTINUE  ↗"
closeVictory.TextColor3 = Color3.fromRGB(6, 18, 26)
closeVictory.TextSize = 12
closeVictory.ZIndex = 53
closeVictory.Parent = victoryCard
addCorner(closeVictory, 5)

closeVictory.Activated:Connect(function()
	TweenService:Create(victory, TweenInfo.new(0.28), {BackgroundTransparency = 1}):Play()
	victory.Visible = false
end)

escapedRemote.OnClientEvent:Connect(function()
	victory.Visible = true
	victory.BackgroundTransparency = 1
	victoryCard.Position = UDim2.new(0.5, 0, 0.56, 0)
	victoryCard.Size = UDim2.fromOffset(430, 280)
	TweenService:Create(victory, TweenInfo.new(0.35), {BackgroundTransparency = 0.08}):Play()
	TweenService:Create(victoryCard, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0.5, 0)
	}):Play()
end)
