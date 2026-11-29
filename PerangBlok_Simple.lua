-- Perang Blok (Voxel Front) - ESP + Aim Lock (Rayfield)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Teams = game:GetService("Teams")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

-- ================== SETTINGS ==================
local S = {
    ESP = false, Box = true, Line = true, Name = true,
    Aim = false, AimPart = "Head", WallCheck = true,
    FOV = 200, Smooth = 0.35, ShowFOV = true,
}
local ENEMY_COLOR = Color3.fromRGB(255, 0, 0)
local TEAM_COLOR = Color3.fromRGB(0, 120, 255)

-- ================== HELPERS ==================
local function isTeammate(p)
    if p == LocalPlayer then return false end
    if not LocalPlayer.Team or LocalPlayer.Neutral then return false end
    if #Teams:GetTeams() < 2 then return false end
    return p.Team == LocalPlayer.Team
end

local function getColor(p)
    return isTeammate(p) and TEAM_COLOR or ENEMY_COLOR
end

local function getAlive(p)
    local char = p.Parent and p.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local head = char and char:FindFirstChild("Head")
    if char and hum and hrp and head and hum.Health > 0 then
        return char, hum, hrp, head
    end
end

-- true kalau part terlihat (tidak terhalang bangunan)
local function isVisible(part, char)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LocalPlayer.Character, char }
    params.IgnoreWater = true
    local origin = Camera.CFrame.Position
    local hit = workspace:Raycast(origin, part.Position - origin, params)
    return hit == nil
end

-- ================== ESP ==================
local ESP = {}

local function newDraw(class, props)
    local d = Drawing.new(class)
    for k, v in pairs(props) do d[k] = v end
    return d
end

local function createESP(p)
    if p == LocalPlayer or ESP[p] then return end
    ESP[p] = {
        box = newDraw("Square", { Thickness = 1.5, Filled = false, Visible = false }),
        line = newDraw("Line", { Thickness = 1.2, Visible = false }),
        name = newDraw("Text", { Size = 13, Center = true, Outline = true, Visible = false }),
    }
end

local function removeESP(p)
    if ESP[p] then
        for _, d in pairs(ESP[p]) do pcall(function() d:Remove() end) end
        ESP[p] = nil
    end
end

local function hideESP(e)
    e.box.Visible = false; e.line.Visible = false; e.name.Visible = false
end

for _, p in ipairs(Players:GetPlayers()) do createESP(p) end
Players.PlayerAdded:Connect(createESP)
Players.PlayerRemoving:Connect(removeESP)

-- ================== AIM LOCK ==================
local fovCircle = newDraw("Circle", {
    Thickness = 1, NumSides = 64, Filled = false,
    Color = Color3.fromRGB(255, 255, 255), Visible = false,
})

local function getTarget()
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local best, bestDist = nil, S.FOV
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and not isTeammate(p) then
            local char, hum, hrp, head = getAlive(p)
            if char then
                local part = S.AimPart == "Head" and head or hrp
                local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local d = (Vector2.new(pos.X, pos.Y) - center).Magnitude
                    if d < bestDist and (not S.WallCheck or isVisible(part, char)) then
                        best, bestDist = part, d
                    end
                end
            end
        end
    end
    return best
end

-- ================== RENDER LOOP ==================
RunService.RenderStepped:Connect(function()
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)

    fovCircle.Position = center
    fovCircle.Radius = S.FOV
    fovCircle.Visible = S.Aim and S.ShowFOV

    -- ESP
    for p, e in pairs(ESP) do
        local char, hum, hrp, head = getAlive(p)
        if not (S.ESP and char) then
            hideESP(e)
        else
            local color = getColor(p)
            local pos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
            if onScreen and pos.Z > 0 then
                local top = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.6, 0))
                local bottom = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))
                local h = math.abs(bottom.Y - top.Y)
                local w = h / 2

                e.box.Color = color
                e.box.Size = Vector2.new(w, h)
                e.box.Position = Vector2.new(pos.X - w / 2, top.Y)
                e.box.Visible = S.Box

                e.line.Color = color
                e.line.From = Vector2.new(vp.X / 2, vp.Y)
                e.line.To = Vector2.new(pos.X, bottom.Y)
                e.line.Visible = S.Line

                e.name.Color = color
                e.name.Text = p.DisplayName
                e.name.Position = Vector2.new(pos.X, top.Y - 16)
                e.name.Visible = S.Name
            else
                hideESP(e)
            end
        end
    end

    -- Aim lock (tidak lock kalau terhalang bangunan)
    if S.Aim then
        local target = getTarget()
        if target then
            local camPos = Camera.CFrame.Position
            local goal = CFrame.new(camPos, target.Position)
            Camera.CFrame = Camera.CFrame:Lerp(goal, S.Smooth)
        end
    end
end)

-- ================== UI RAYFIELD ==================
local Window = Rayfield:CreateWindow({
    Name = "Perang Blok",
    LoadingTitle = "Perang Blok",
    LoadingSubtitle = "ESP + Aim Lock",
    ConfigurationSaving = { Enabled = false },
    KeySystem = false,
})

local TabESP = Window:CreateTab("ESP", 4483362458)
TabESP:CreateToggle({ Name = "ESP (Merah = Musuh, Biru = Tim)", CurrentValue = false,
    Callback = function(v) S.ESP = v end })
TabESP:CreateToggle({ Name = "Box", CurrentValue = true, Callback = function(v) S.Box = v end })
TabESP:CreateToggle({ Name = "Line", CurrentValue = true, Callback = function(v) S.Line = v end })
TabESP:CreateToggle({ Name = "Nama", CurrentValue = true, Callback = function(v) S.Name = v end })

local TabAim = Window:CreateTab("Aim", 4483362458)
TabAim:CreateToggle({ Name = "Aim Lock", CurrentValue = false, Callback = function(v) S.Aim = v end })
TabAim:CreateDropdown({ Name = "Target", Options = { "Head", "Body" }, CurrentOption = { "Head" },
    MultipleOptions = false,
    Callback = function(o)
        local v = type(o) == "table" and o[1] or o
        S.AimPart = (v == "Head") and "Head" or "Body"
    end })
TabAim:CreateToggle({ Name = "Jangan lock kalau di balik tembok", CurrentValue = true,
    Callback = function(v) S.WallCheck = v end })
TabAim:CreateToggle({ Name = "Tampilkan FOV", CurrentValue = true, Callback = function(v) S.ShowFOV = v end })
TabAim:CreateSlider({ Name = "FOV", Range = { 50, 500 }, Increment = 10, CurrentValue = 200,
    Callback = function(v) S.FOV = v end })
TabAim:CreateSlider({ Name = "Smooth (kecil = halus)", Range = { 5, 100 }, Increment = 5, CurrentValue = 35,
    Callback = function(v) S.Smooth = v / 100 end })

-- ================== TELEPORT (acak, musuh dalam jarak tertentu) ==================
local TP = { Range = 100, Target = "Musuh" }

local function teleportRandom()
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHrp then return false end

    local candidates = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local isMate = isTeammate(p)
            local ok = (TP.Target == "Musuh" and not isMate) or (TP.Target == "Tim" and isMate)
                or TP.Target == "Semua"
            if ok then
                local char, hum, hrp = getAlive(p)
                if char and (hrp.Position - myHrp.Position).Magnitude <= TP.Range then
                    table.insert(candidates, hrp)
                end
            end
        end
    end
    if #candidates == 0 then return false end

    local target = candidates[math.random(1, #candidates)]
    -- muncul 4 stud di belakang target, menghadap ke target
    myHrp.CFrame = CFrame.new((target.CFrame * CFrame.new(0, 0, 4)).Position, target.Position)
    return true
end

local TabTP = Window:CreateTab("Teleport", 4483362458)
TabTP:CreateDropdown({ Name = "Target", Options = { "Musuh", "Tim", "Semua" }, CurrentOption = { "Musuh" },
    MultipleOptions = false,
    Callback = function(o) TP.Target = type(o) == "table" and o[1] or o end })
TabTP:CreateSlider({ Name = "Jarak maksimal", Range = { 20, 500 }, Increment = 10, CurrentValue = 100,
    Callback = function(v) TP.Range = v end })
TabTP:CreateButton({ Name = "Teleport ke pemain acak",
    Callback = function()
        if not teleportRandom() then
            Rayfield:Notify({ Title = "Teleport", Content = "Tidak ada pemain dalam jarak itu.", Duration = 3 })
        end
    end })

-- ================== LOCK / NEMPEL KE PLAYER ==================
local Lock = { On = false, Target = nil, Offset = 4 }

local function pickLockTarget()
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHrp then return nil end
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local isMate = isTeammate(p)
            local ok = (TP.Target == "Musuh" and not isMate) or (TP.Target == "Tim" and isMate)
                or TP.Target == "Semua"
            local char, hum, hrp = getAlive(p)
            if ok and char and (hrp.Position - myHrp.Position).Magnitude <= TP.Range then
                table.insert(list, p)
            end
        end
    end
    if #list == 0 then return nil end
    return list[math.random(1, #list)]
end

RunService.Heartbeat:Connect(function()
    if not Lock.On then return end
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end

    -- target mati / keluar -> otomatis cari target baru (jarak dari posisi terakhir)
    if not (Lock.Target and getAlive(Lock.Target)) then
        Lock.Target = pickLockTarget()
        if not Lock.Target then return end
    end

    local _, _, tHrp = getAlive(Lock.Target)
    if tHrp then
        myHrp.CFrame = CFrame.new((tHrp.CFrame * CFrame.new(0, 0, Lock.Offset)).Position, tHrp.Position)
        myHrp.AssemblyLinearVelocity = Vector3.zero
    end
end)

TabTP:CreateToggle({ Name = "Lock / nempel ke pemain", CurrentValue = false,
    Callback = function(v)
        Lock.On = v
        Lock.Target = v and pickLockTarget() or nil
        if v and not Lock.Target then
            Rayfield:Notify({ Title = "Lock", Content = "Belum ada pemain dalam jarak itu, akan lock otomatis kalau ada.", Duration = 3 })
        end
    end })
TabTP:CreateSlider({ Name = "Jarak nempel (stud)", Range = { 2, 15 }, Increment = 1, CurrentValue = 4,
    Callback = function(v) Lock.Offset = v end })
