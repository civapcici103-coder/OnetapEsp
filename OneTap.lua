-- OneTap.lua
-- Mobile player ESP toolkit for Roblox executors.
-- Features: player highlights, name/distance/health labels, team filter,
-- max-distance slider buttons, draggable menu, minimize/close.
-- Note: works only where other players' character models replicate to the client.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    ESP = true,
    Highlight = true,
    Names = true,
    Distance = true,
    Health = true,
    TeamCheck = false,
    MaxDistance = 1500,
}

local old
pcall(function()
    old = (gethui and gethui():FindFirstChild("OneTapESP")) or nil
end)
if old then old:Destroy() end

local function getParent()
    local ok, hui = pcall(function()
        if gethui then return gethui() end
    end)
    if ok and hui then return hui end
    local ok2, core = pcall(function()
        return game:GetService("CoreGui")
    end)
    if ok2 and core then return core end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "OneTapESP"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.Parent = getParent()

local function make(className, props, parent)
    local obj = Instance.new(className)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local panel = make("Frame", {
    Name = "Panel",
    Size = UDim2.fromOffset(245, 330),
    Position = UDim2.new(0, 18, 0.28, 0),
    BackgroundColor3 = Color3.fromRGB(20, 23, 32),
    BorderSizePixel = 0,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)
make("UIStroke", {Color = Color3.fromRGB(65, 145, 235), Thickness = 1.5}, panel)

local header = make("TextButton", {
    Size = UDim2.new(1, 0, 0, 42),
    BackgroundColor3 = Color3.fromRGB(34, 43, 62),
    BorderSizePixel = 0,
    Text = "  ONETAP ESP       [—]",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 15,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, header)

local body = make("Frame", {
    Position = UDim2.fromOffset(10, 52),
    Size = UDim2.new(1, -20, 1, -62),
    BackgroundTransparency = 1,
}, panel)
make("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, body)

local collapsed = false
header.Activated:Connect(function()
    collapsed = not collapsed
    body.Visible = not collapsed
    panel.Size = collapsed and UDim2.fromOffset(245, 42) or UDim2.fromOffset(245, 330)
    header.Text = collapsed and "  ONETAP ESP       [+]" or "  ONETAP ESP       [—]"
end)

-- Dragging, including touch.
local dragging, dragInput, dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = panel.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

local rows = {}
local function addToggle(label, key)
    local button = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 31),
        BackgroundColor3 = Color3.fromRGB(43, 51, 69),
        BorderSizePixel = 0,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
    }, body)
    make("UICorner", {CornerRadius = UDim.new(0, 7)}, button)

    local function refresh()
        button.Text = label .. ": " .. (CONFIG[key] and "ON" or "OFF")
        button.BackgroundColor3 = CONFIG[key]
            and Color3.fromRGB(31, 112, 78)
            or Color3.fromRGB(43, 51, 69)
    end
    button.Activated:Connect(function()
        CONFIG[key] = not CONFIG[key]
        refresh()
    end)
    rows[key] = refresh
    refresh()
end

addToggle("Player ESP", "ESP")
addToggle("Highlight", "Highlight")
addToggle("Nicknames", "Names")
addToggle("Distance", "Distance")
addToggle("Health", "Health")
addToggle("Team filter", "TeamCheck")

local distanceButton = make("TextButton", {
    Size = UDim2.new(1, 0, 0, 31),
    BackgroundColor3 = Color3.fromRGB(43, 51, 69),
    BorderSizePixel = 0,
    Text = "Max distance: 1500",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 13,
    Font = Enum.Font.GothamMedium,
}, body)
make("UICorner", {CornerRadius = UDim.new(0, 7)}, distanceButton)
distanceButton.Activated:Connect(function()
    CONFIG.MaxDistance = CONFIG.MaxDistance >= 3000 and 500
        or CONFIG.MaxDistance + 500
    distanceButton.Text = "Max distance: " .. CONFIG.MaxDistance
end)

local closeButton = make("TextButton", {
    Size = UDim2.new(1, 0, 0, 31),
    BackgroundColor3 = Color3.fromRGB(130, 48, 54),
    BorderSizePixel = 0,
    Text = "CLOSE MENU",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 13,
    Font = Enum.Font.GothamBold,
}, body)
make("UICorner", {CornerRadius = UDim.new(0, 7)}, closeButton)

local espByPlayer = {}

local function removePlayer(player)
    local entry = espByPlayer[player]
    if not entry then return end
    if entry.highlight then entry.highlight:Destroy() end
    if entry.billboard then entry.billboard:Destroy() end
    espByPlayer[player] = nil
end

local function createForCharacter(player, character)
    removePlayer(player)
    if player == LocalPlayer then return end

    local head = character:FindFirstChild("Head") or character:WaitForChild("Head", 5)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
        or character:WaitForChild("Humanoid", 5)
    if not head or not humanoid then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = "OneTapHighlight"
    highlight.Adornee = character
    highlight.FillColor = Color3.fromRGB(255, 65, 75)
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.72
    highlight.OutlineTransparency = 0.05
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = character

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "OneTapInfo"
    billboard.Adornee = head
    billboard.Size = UDim2.fromOffset(190, 62)
    billboard.StudsOffset = Vector3.new(0, 2.7, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = gui

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0.15
    label.TextWrapped = true
    label.Parent = billboard

    espByPlayer[player] = {
        character = character,
        humanoid = humanoid,
        highlight = highlight,
        billboard = billboard,
        label = label,
    }
end

local function setupPlayer(player)
    if player == LocalPlayer then return end
    player.CharacterAdded:Connect(function(character)
        task.wait(0.35)
        createForCharacter(player, character)
    end)
    if player.Character then
        task.spawn(createForCharacter, player, player.Character)
    end
end

for _, player in ipairs(Players:GetPlayers()) do setupPlayer(player) end
local addedConn = Players.PlayerAdded:Connect(setupPlayer)
local removingConn = Players.PlayerRemoving:Connect(removePlayer)

local renderConn = RunService.RenderStepped:Connect(function()
    local camera = Workspace.CurrentCamera
    local myCharacter = LocalPlayer.Character
    local myRoot = myCharacter and myCharacter:FindFirstChild("HumanoidRootPart")
    for player, entry in pairs(espByPlayer) do
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local valid = character == entry.character and root and humanoid
            and humanoid.Health > 0 and myRoot

        local enemy = valid and (
            not CONFIG.TeamCheck or not LocalPlayer.Team
            or not player.Team or player.Team ~= LocalPlayer.Team
        )
        local distance = valid and (root.Position - myRoot.Position).Magnitude or math.huge
        local enabled = CONFIG.ESP and enemy and distance <= CONFIG.MaxDistance

        entry.highlight.Enabled = enabled and CONFIG.Highlight
        entry.billboard.Enabled = enabled

        if enabled then
            local lines = {}
            if CONFIG.Names then table.insert(lines, player.DisplayName) end
            if CONFIG.Distance then table.insert(lines, math.floor(distance) .. " studs") end
            if CONFIG.Health then
                table.insert(lines, "HP " .. math.floor(humanoid.Health)
                    .. "/" .. math.floor(humanoid.MaxHealth))
            end
            entry.label.Text = table.concat(lines, "\n")
        end
    end
end)

closeButton.Activated:Connect(function()
    renderConn:Disconnect()
    addedConn:Disconnect()
    removingConn:Disconnect()
    for player in pairs(espByPlayer) do removePlayer(player) end
    gui:Destroy()
end)

print("[OneTap ESP] Loaded. Players tracked:", #Players:GetPlayers() - 1)
