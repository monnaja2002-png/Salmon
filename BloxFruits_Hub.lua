-- Salmon Hub | Blox Fruits client-side starter
-- Fluent UI + basic client-side helpers.
-- NOTE: Quest progression, stat allocation, and shop purchases are intentionally not
-- automated here because their current game remotes/arguments have not been verified.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer

local State = {
    AutoFarm = false,
    AutoAttack = false,
    AutoChest = false,
    AutoFruit = false,
    WalkSpeed = 16,
    FarmDistance = 8,
    FarmPosition = "Behind",
    TargetName = "",
}

local Connections = {}
local Alive = true
local function character()
    return LocalPlayer.Character
end
local function root()
    local c = character()
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function humanoid()
    local c = character()
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function equippedTool()
    local c = character()
    return c and c:FindFirstChildOfClass("Tool")
end
local function getEnemies()
    local folder = workspace:FindFirstChild("Enemies")
    if not folder then return {} end
    local list = {}
    for _, mob in ipairs(folder:GetChildren()) do
        local hrp = mob:FindFirstChild("HumanoidRootPart")
        local hum = mob:FindFirstChildOfClass("Humanoid")
        if hrp and hum and hum.Health > 0 then
            table.insert(list, mob)
        end
    end
    return list
end
local function nearestEnemy()
    local myRoot = root()
    if not myRoot then return nil end
    local best, bestDistance
    for _, mob in ipairs(getEnemies()) do
        if State.TargetName == "" or string.find(string.lower(mob.Name), string.lower(State.TargetName), 1, true) then
            local distance = (mob.HumanoidRootPart.Position - myRoot.Position).Magnitude
            if not bestDistance or distance < bestDistance then
                best, bestDistance = mob, distance
            end
        end
    end
    return best
end
local function targetCFrame(mob)
    local mobRoot = mob and mob:FindFirstChild("HumanoidRootPart")
    if not mobRoot then return nil end
    local d = State.FarmDistance
    local offset
    if State.FarmPosition == "Above" then
        offset = Vector3.new(0, d, 0)
    elseif State.FarmPosition == "Below" then
        offset = Vector3.new(0, -d, 0)
    elseif State.FarmPosition == "In front" then
        offset = mobRoot.CFrame.LookVector * d
    else
        offset = -mobRoot.CFrame.LookVector * d
    end
    return CFrame.new(mobRoot.Position + offset, mobRoot.Position)
end
local function activateTool()
    local tool = equippedTool()
    if tool then pcall(function() tool:Activate() end) end
end
local function safeTeleport(cf)
    local myRoot = root()
    if myRoot and cf then myRoot.CFrame = cf end
end
local function tryInteract(obj)
    for _, d in ipairs(obj:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            pcall(function() fireproximityprompt(d) end)
            return true
        end
        if d:IsA("TouchTransmitter") then
            local myRoot = root()
            if myRoot then
                pcall(function() firetouchinterest(myRoot, d.Parent, 0); firetouchinterest(myRoot, d.Parent, 1) end)
                return true
            end
        end
    end
    return false
end
local function findCollectible(kind)
    local found, bestDistance
    local myRoot = root()
    if not myRoot then return nil end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("BasePart") then
            local n = string.lower(obj.Name)
            local matches = kind == "chest" and string.find(n, "chest", 1, true)
                or kind == "fruit" and (string.find(n, "fruit", 1, true) or string.find(n, "blox", 1, true))
            if matches then
                local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                if part then
                    local dist = (part.Position - myRoot.Position).Magnitude
                    if not bestDistance or dist < bestDistance then found, bestDistance = obj, dist end
                end
            end
        end
    end
    return found
end

local ok, Fluent = pcall(function()
    return loadstring(game:HttpGet("https://github.com/Soluna-Development/Library/releases/latest/download/Fluent.luau"))()
end)
if not ok or not Fluent then
    warn("[Salmon Hub] Fluent failed to load:", Fluent)
    return
end

local Window = Fluent:CreateWindow({
    Title = "Salmon Hub | Blox Fruits",
    SubTitle = "Mobile-friendly starter",
    TabWidth = 125,
    Size = UDim2.fromOffset(560, 430),
    Acrylic = false,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.RightControl
})

local Tabs = {
    Farm = Window:AddTab({ Title = "Farm", Icon = "swords" }),
    Combat = Window:AddTab({ Title = "Combat", Icon = "crosshair" }),
    Collect = Window:AddTab({ Title = "Collect", Icon = "package" }),
    Player = Window:AddTab({ Title = "Player", Icon = "user" }),
    Info = Window:AddTab({ Title = "Info", Icon = "info" }),
}

Tabs.Farm:AddParagraph({ Title = "Auto Farm", Content = "Targets the nearest living model in workspace.Enemies. Check behavior in a private server first." })
Tabs.Farm:AddInput("TargetName", { Title = "Mob name filter", Default = "", Placeholder = "Blank = nearest enemy", Callback = function(v) State.TargetName = v end })
Tabs.Farm:AddToggle("AutoFarm", { Title = "Auto Farm (position near mob)", Default = false, Callback = function(v) State.AutoFarm = v end })

Tabs.Combat:AddToggle("AutoAttack", { Title = "Auto Attack (equipped tool)", Default = false, Callback = function(v) State.AutoAttack = v end })
Tabs.Combat:AddDropdown("FarmPosition", { Title = "Position", Values = { "Above", "Below", "Behind", "In front" }, Default = "Behind", Callback = function(v) State.FarmPosition = v end })
Tabs.Combat:AddSlider("FarmDistance", { Title = "Distance from mob", Default = 8, Min = 3, Max = 30, Rounding = 0, Callback = function(v) State.FarmDistance = v end })

Tabs.Collect:AddParagraph({ Title = "Collectibles", Content = "Scans workspace names for chest/fruit objects. Collection depends on the game's actual interaction system." })
Tabs.Collect:AddToggle("AutoChest", { Title = "Auto Chest (nearest detected chest)", Default = false, Callback = function(v) State.AutoChest = v end })
Tabs.Collect:AddToggle("AutoFruit", { Title = "Auto Fruit (nearest detected fruit)", Default = false, Callback = function(v) State.AutoFruit = v end })

Tabs.Player:AddSlider("WalkSpeed", { Title = "Walk Speed", Default = 16, Min = 16, Max = 100, Rounding = 0, Callback = function(v)
    State.WalkSpeed = v
    local h = humanoid()
    if h then h.WalkSpeed = v end
end })

Tabs.Info:AddParagraph({ Title = "Not included yet", Content = "Auto Quest by level, Auto Stats, Fast Attack, and Auto Buy need verified current game data/remotes. This starter does not pretend those features are working." })
Tabs.Info:AddButton({ Title = "Unload Hub", Callback = function()
    Alive = false
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    pcall(function() Window:Destroy() end)
end })

local loop = RunService.Heartbeat:Connect(function()
    if not Alive then return end
    local myRoot = root()
    if not myRoot then return end

    if State.AutoFarm then
        local mob = nearestEnemy()
        local cf = mob and targetCFrame(mob)
        if cf then safeTeleport(cf) end
    end
    if State.AutoAttack then activateTool() end
end)
table.insert(Connections, loop)

-- Collectors run on a slower loop to reduce client load.
task.spawn(function()
    while Alive do
        if State.AutoChest then
            local chest = findCollectible("chest")
            if chest then
                local part = chest:IsA("BasePart") and chest or chest:FindFirstChildWhichIsA("BasePart", true)
                if part then safeTeleport(part.CFrame + Vector3.new(0, 3, 0)); task.wait(0.25); tryInteract(chest) end
            end
        elseif State.AutoFruit then
            local fruit = findCollectible("fruit")
            if fruit then
                local part = fruit:IsA("BasePart") and fruit or fruit:FindFirstChildWhichIsA("BasePart", true)
                if part then safeTeleport(part.CFrame + Vector3.new(0, 3, 0)); task.wait(0.25); tryInteract(fruit) end
            end
        end
        task.wait(1)
    end
end)

Fluent:Notify({ Title = "Salmon Hub", Content = "Loaded. Some game-specific features are not implemented yet.", Duration = 5 })
