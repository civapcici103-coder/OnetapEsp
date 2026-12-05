-- OneTap Mobile ESP + Aim Assist (client-side)
-- Executor compatibility varies. Uses replicated Player.Character models.
-- Features: Highlight ESP, name/health/distance labels, team filter,
-- FOV circle, hold-to-aim button, draggable/minimizable mobile menu.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local CFG = {
    ESP = true, Names = true, Health = true, Distance = true,
    Highlight = true, TeamCheck = false,
    Aim = false, AimPart = "Head", FOV = 180, Smooth = 0.18,
    MaxDistance = 2000, VisibleCheck = false
}

local function getGuiParent()
    if typeof(gethui) == "function" then
        local ok, result = pcall(gethui)
        if ok and result then return result end
    end
    return LP:WaitForChild("PlayerGui")
end

pcall(function()
    local parent = getGuiParent()
    local existing = parent:FindFirstChild("OneTapMobile")
    if existing then existing:Destroy() end
end)

local GUI = Instance.new("ScreenGui")
GUI.Name = "OneTapMobile"
GUI.ResetOnSpawn = false
GUI.IgnoreGuiInset = true
GUI.DisplayOrder = 9999
GUI.Parent = getGuiParent()

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k,v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local panel = make("Frame", {
    Size = UDim2.fromOffset(235, 350),
    Position = UDim2.new(0, 15, 0.25, 0),
    BackgroundColor3 = Color3.fromRGB(22,25,34),
    BorderSizePixel = 0
}, GUI)
make("UICorner", {CornerRadius = UDim.new(0,10)}, panel)
make("UIStroke", {Color = Color3.fromRGB(65,145,255), Thickness = 1.3}, panel)

local header = make("TextButton", {
    Size = UDim2.new(1,0,0,42),
    BackgroundColor3 = Color3.fromRGB(35,48,70),
    Text = "ONETAP  |  MOBILE",
    TextColor3 = Color3.new(1,1,1),
    Font = Enum.Font.GothamBold,
    TextSize = 14
}, panel)
make("UICorner", {CornerRadius = UDim.new(0,10)}, header)

local content = make("Frame", {
    Position = UDim2.fromOffset(9,51),
    Size = UDim2.new(1,-18,1,-60),
    BackgroundTransparency = 1
}, panel)
make("UIListLayout", {Padding = UDim.new(0,5), SortOrder = Enum.SortOrder.LayoutOrder}, content)

local function button(text, callback)
    local b = make("TextButton", {
        Size = UDim2.new(1,0,0,32),
        BackgroundColor3 = Color3.fromRGB(48,55,72),
        TextColor3 = Color3.new(1,1,1),
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        Text = text,
        BorderSizePixel = 0
    }, content)
    make("UICorner", {CornerRadius = UDim.new(0,7)}, b)
    b.Activated:Connect(callback)
    return b
end

local function toggle(label, key)
    local b
    local function refresh()
        b.Text = label .. ": " .. (CFG[key] and "ON" or "OFF")
        b.BackgroundColor3 = CFG[key] and Color3.fromRGB(28,112,78)
            or Color3.fromRGB(48,55,72)
    end
    b = button("", function() CFG[key] = not CFG[key]; refresh() end)
    refresh()
end

toggle("ESP", "ESP")
toggle("Highlight", "Highlight")
toggle("Names", "Names")
toggle("Health", "Health")
toggle("Distance", "Distance")
toggle("Team check", "TeamCheck")
toggle("Aim assist", "Aim")
toggle("Visibility check", "VisibleCheck")

button("FOV: + / -", function()
    CFG.FOV = CFG.FOV >= 300 and 80 or CFG.FOV + 40
end)
button("Aim smoothness", function()
    CFG.Smooth = CFG.Smooth >= 0.5 and 0.1 or CFG.Smooth + 0.1
end)
button("Minimize", function()
    content.Visible = not content.Visible
    panel.Size = content.Visible and UDim2.fromOffset(235,350) or UDim2.fromOffset(235,42)
end)

-- Drag header on touch or mouse
local dragging, dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = panel.Position
    end
end)
UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
        local d = input.Position - dragStart
        panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset+d.X, startPos.Y.Scale, startPos.Y.Offset+d.Y)
    end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)

-- Aim hold button (touch-friendly)
local aimHold = make("TextButton", {
    Size = UDim2.fromOffset(88,58),
    Position = UDim2.new(1,-105,0.65,0),
    BackgroundColor3 = Color3.fromRGB(35,105,190),
    Text = "AIM\nHOLD",
    TextColor3 = Color3.new(1,1,1),
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    TextWrapped = true
}, GUI)
make("UICorner", {CornerRadius = UDim.new(0,12)}, aimHold)
local holdingAim = false
aimHold.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        holdingAim = true
    end
end)
aimHold.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        holdingAim = false
    end
end)

-- FOV ring
local ring = make("Frame", {
    AnchorPoint = Vector2.new(0.5,0.5),
    Position = UDim2.fromScale(0.5,0.5),
    Size = UDim2.fromOffset(CFG.FOV*2,CFG.FOV*2),
    BackgroundTransparency = 1
}, GUI)
make("UICorner", {CornerRadius = UDim.new(1,0)}, ring)
make("UIStroke", {Color = Color3.fromRGB(80,175,255), Thickness = 1.5}, ring)

local entries = {}
local function clearPlayer(plr)
    local e = entries[plr]
    if not e then return end
    if e.h then e.h:Destroy() end
    if e.bill then e.bill:Destroy() end
    entries[plr] = nil
end

local function addCharacter(plr, char)
    clearPlayer(plr)
    if plr == LP then return end
    local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
    local head = char:FindFirstChild("Head") or char:WaitForChild("Head", 5)
    if not hum or not head then return end

    local h = Instance.new("Highlight")
    h.Name = "OneTapHighlight"
    h.Adornee = char
    h.FillColor = Color3.fromRGB(255,65,75)
    h.OutlineColor = Color3.new(1,1,1)
    h.FillTransparency = 0.72
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = char

    -- BillboardGui is parented to PlayerGui, not nested inside the ScreenGui.
    local bill = Instance.new("BillboardGui")
    bill.Name = "OneTapPlayerInfo"
    bill.Adornee = head
    bill.Size = UDim2.fromOffset(180,58)
    bill.StudsOffset = Vector3.new(0,2.7,0)
    bill.AlwaysOnTop = true
    bill.Parent = LP:WaitForChild("PlayerGui")

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.fromScale(1,1)
    txt.BackgroundTransparency = 1
    txt.TextColor3 = Color3.new(1,1,1)
    txt.TextStrokeTransparency = 0.1
    txt.Font = Enum.Font.GothamBold
    txt.TextSize = 13
    txt.Parent = bill

    entries[plr] = {char=char, hum=hum, h=h, bill=bill, txt=txt}
end

local function setup(plr)
    if plr == LP then return end
    plr.CharacterAdded:Connect(function(char)
        task.wait(0.4)
        addCharacter(plr,char)
    end)
    if plr.Character then task.spawn(addCharacter,plr,plr.Character) end
end

for _,p in ipairs(Players:GetPlayers()) do setup(p) end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(clearPlayer)

local function enemy(plr)
    if not CFG.TeamCheck then return true end
    if not LP.Team or not plr.Team then return true end
    return LP.Team ~= plr.Team
end

local function visible(char, part)
    local origin = Camera.CFrame.Position
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {LP.Character}
    local hit = Workspace:Raycast(origin, part.Position-origin, params)
    return hit and hit.Instance and hit.Instance:IsDescendantOf(char)
end

local function nearestTarget()
    Camera = Workspace.CurrentCamera
    local center = Camera.ViewportSize/2
    local best, bestPx = nil, CFG.FOV
    local myRoot = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end

    for _,plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and enemy(plr) then
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local part = char and char:FindFirstChild(CFG.AimPart)
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and part and root and (root.Position-myRoot.Position).Magnitude <= CFG.MaxDistance then
                local v, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen and v.Z > 0 then
                    local px = (Vector2.new(v.X,v.Y)-center).Magnitude
                    if px < bestPx and (not CFG.VisibleCheck or visible(char,part)) then
                        best, bestPx = part, px
                    end
                end
            end
        end
    end
    return best
end

local renderConn = RunService.RenderStepped:Connect(function()
    Camera = Workspace.CurrentCamera
    ring.Visible = CFG.Aim
    ring.Size = UDim2.fromOffset(CFG.FOV*2,CFG.FOV*2)

    local myRoot = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    for plr,e in pairs(entries) do
        local char = plr.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local valid = char == e.char and root and hum and hum.Health > 0 and myRoot
        local allowed = valid and enemy(plr)
        local dist = allowed and (root.Position-myRoot.Position).Magnitude or math.huge
        local show = CFG.ESP and allowed and dist <= CFG.MaxDistance
        e.h.Enabled = show and CFG.Highlight
        e.bill.Enabled = show
        if show then
            local lines = {}
            if CFG.Names then table.insert(lines,plr.DisplayName) end
            if CFG.Distance then table.insert(lines,math.floor(dist).." studs") end
            if CFG.Health then table.insert(lines,"HP "..math.floor(hum.Health).."/"..math.floor(hum.MaxHealth)) end
            e.txt.Text = table.concat(lines,"\n")
        end
    end

    if CFG.Aim and holdingAim then
        local target = nearestTarget()
        if target then
            local goal = CFrame.lookAt(Camera.CFrame.Position,target.Position)
            Camera.CFrame = Camera.CFrame:Lerp(goal,CFG.Smooth)
        end
    end
end)

GUI.Destroying:Connect(function()
    renderConn:Disconnect()
    for plr in pairs(entries) do clearPlayer(plr) end
end)

print("[OneTap] Loaded; replicated player characters:", #Players:GetPlayers()-1)
