-- Salmon Hub | Blox Fruits client-side starter
-- Fluent Renewed UI: enlarged responsive mobile window.
-- Game-specific automation remains unchanged from the user's current file.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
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
        if d:IsA("ProximityPrompt") and type(fireproximityprompt) == "function" then
            pcall(function() fireproximityprompt(d) end)
            return true
        end
        if d:IsA("TouchTransmitter") and type(firetouchinterest) == "function" then
            local myRoot = root()
            if myRoot then
                pcall(function()
                    firetouchinterest(myRoot, d.Parent, 0)
                    firetouchinterest(myRoot, d.Parent, 1)
                end)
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
            local matches = (kind == "chest" and string.find(n, "chest", 1, true))
                or (kind == "fruit" and (string.find(n, "fruit", 1, true) or string.find(n, "blox", 1, true)))
            if matches then
                local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                if part then
                    local dist = (part.Position - myRoot.Position).Magnitude
                    if not bestDistance or dist < bestDistance then
                        found, bestDistance = obj, dist
                    end
                end
            end
        end
    end
    return found
end

-- Official Fluent Renewed raw source.
local ok, Fluent = pcall(function()
    local source = game:HttpGetAsync(
        "https://raw.githubusercontent.com/Soluna-Development/Library/refs/heads/main/Fluent.luau"
    )
    assert(type(source) == "string" and #source > 1000, "Fluent download returned empty/invalid source")
    local chunk, compileError = loadstring(source)
    assert(chunk, compileError)
    return chunk()
end)

if not ok or not Fluent then
    warn("[Salmon Hub] Fluent failed to load: " .. tostring(Fluent))
    return
end

local Window = Fluent:CreateWindow({
    Title = "Salmon Hub | Blox Fruits",
    SubTitle = "Mobile-friendly",
    TabWidth = 175,
    -- Responsive sizing: uses most of the available screen without forcing
    -- a desktop-sized fixed window on a phone in landscape orientation.
    Size = UDim2.fromScale(0.90, 0.88),
    MinSize = Vector2.new(300, 260),
    Resize = true,
    Acrylic = false,
    Theme = "Darker",
    MinimizeKey = Enum.KeyCode.RightControl,
})

local Tabs = {
    Farm = Window:CreateTab({ Title = "Farm", Icon = "swords" }),
    Combat = Window:CreateTab({ Title = "Combat", Icon = "crosshair" }),
    Collect = Window:CreateTab({ Title = "Collect", Icon = "package" }),
    Player = Window:CreateTab({ Title = "Player", Icon = "user" }),
    Info = Window:CreateTab({ Title = "Info", Icon = "info" }),
}

Tabs.Farm:CreateParagraph("AutoFarmInfo", {
    Title = "Auto Farm",
    Content = "Targets the nearest living model in workspace.Enemies. Check behavior in a private server first."
})
Tabs.Farm:CreateInput("TargetName", {
    Title = "Mob name filter",
    Default = "",
    Placeholder = "Blank = nearest enemy",
    Callback = function(v) State.TargetName = v end
})
Tabs.Farm:CreateToggle("AutoFarm", {
    Title = "Auto Farm (position near mob)",
    Default = false,
    Callback = function(v) State.AutoFarm = v end
})

Tabs.Combat:CreateToggle("AutoAttack", {
    Title = "Auto Attack (equipped tool)",
    Default = false,
    Callback = function(v) State.AutoAttack = v end
})
Tabs.Combat:CreateDropdown("FarmPosition", {
    Title = "Position",
    Values = { "Above", "Below", "Behind", "In front" },
    Multi = false,
    Default = "Behind",
    Callback = function(v) State.FarmPosition = v end
})
Tabs.Combat:CreateSlider("FarmDistance", {
    Title = "Distance from mob",
    Default = 8,
    Min = 3,
    Max = 30,
    Rounding = 0,
    Callback = function(v) State.FarmDistance = v end
})

Tabs.Collect:CreateParagraph("CollectiblesInfo", {
    Title = "Collectibles",
    Content = "Scans workspace names for chest/fruit objects. Collection depends on the game's actual interaction system."
})
Tabs.Collect:CreateToggle("AutoChest", {
    Title = "Auto Chest (nearest detected chest)",
    Default = false,
    Callback = function(v) State.AutoChest = v end
})
Tabs.Collect:CreateToggle("AutoFruit", {
    Title = "Auto Fruit (nearest detected fruit)",
    Default = false,
    Callback = function(v) State.AutoFruit = v end
})

Tabs.Player:CreateSlider("WalkSpeed", {
    Title = "Walk Speed",
    Default = 16,
    Min = 16,
    Max = 100,
    Rounding = 0,
    Callback = function(v)
        State.WalkSpeed = v
        local h = humanoid()
        if h then h.WalkSpeed = v end
    end
})

Tabs.Info:CreateParagraph("NotIncludedInfo", {
    Title = "Not included yet",
    Content = "Auto Quest by level, Auto Stats, Fast Attack, and Auto Buy need verified current game data/remotes. This starter does not claim those features work."
})
Tabs.Info:CreateButton({
    Title = "Unload Hub",
    Callback = function()
        Alive = false
        for _, c in ipairs(Connections) do
            pcall(function() c:Disconnect() end)
        end
        pcall(function() Window:Destroy() end)
    end
})

local loop = RunService.Heartbeat:Connect(function()
    if not Alive then return end
    if not root() then return end

    if State.AutoFarm then
        local mob = nearestEnemy()
        local cf = mob and targetCFrame(mob)
        if cf then safeTeleport(cf) end
    end
    if State.AutoAttack then activateTool() end
end)
table.insert(Connections, loop)

task.spawn(function()
    while Alive do
        if State.AutoChest then
            local chest = findCollectible("chest")
            if chest then
                local part = chest:IsA("BasePart") and chest or chest:FindFirstChildWhichIsA("BasePart", true)
                if part then
                    safeTeleport(part.CFrame + Vector3.new(0, 3, 0))
                    task.wait(0.25)
                    tryInteract(chest)
                end
            end
        elseif State.AutoFruit then
            local fruit = findCollectible("fruit")
            if fruit then
                local part = fruit:IsA("BasePart") and fruit or fruit:FindFirstChildWhichIsA("BasePart", true)
                if part then
                    safeTeleport(part.CFrame + Vector3.new(0, 3, 0))
                    task.wait(0.25)
                    tryInteract(fruit)
                end
            end
        end
        task.wait(1)
    end
end)

Fluent:Notify({
    Title = "Salmon Hub",
    Content = "Loaded. Some game-specific features are not implemented yet.",
    Duration = 5
})
