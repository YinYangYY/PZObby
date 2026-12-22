-- PZ Obby Hub — WindUI
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

WindUI:SetTheme("Dark")

local Window = WindUI:CreateWindow({
    Title = "PZ Obby Hub",
    Icon = "gamepad-2",
    Author = "srvx",
    Folder = "PZObby",
    Size = UDim2.fromOffset(520, 380),
    Transparent = true,
    Theme = "Dark",
    SideBarWidth = 160,
    HasOutline = true,
})

-- ===== state =====
local DEFAULTS = { speed = 16, jump = 50 }
local state = {
    speed = DEFAULTS.speed, speedOn = false,
    jump = DEFAULTS.jump, jumpOn = false,
    infJump = false,
    esp = false,
}

local function humanoid()
    local c = LocalPlayer.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function root()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

-- Applies jump to whichever property the humanoid actually uses.
local function setJump(hum, power)
    if hum.UseJumpPower then
        hum.JumpPower = power
    else
        -- JumpHeight ~= JumpPower; scale so slider 50 ~ default height ~7.2
        hum.JumpHeight = math.max(power / 50 * 7.2, 0)
    end
end

-- Persistent write. Called every frame for toggled-on stats so games
-- that reset WalkSpeed/JumpPower each frame don't win.
local function applyStats()
    local hum = humanoid()
    if not hum then return end
    if state.speedOn then
        hum.WalkSpeed = state.speed
    end
    if state.jumpOn then
        setJump(hum, state.jump)
    end
end

-- One-shot toggle-off restore: puts the humanoid back to defaults.
local function restoreDefaults(which)
    local hum = humanoid()
    if not hum then return end
    if which == "speed" or which == "both" then
        hum.WalkSpeed = DEFAULTS.speed
    end
    if which == "jump" or which == "both" then
        setJump(hum, DEFAULTS.jump)
    end
end

-- Reapply: force slider values live, turn toggles on, wait for humanoid if needed.
local function forceStats()
    local hum = humanoid()
    if not hum then
        local ok, c = pcall(function()
            return LocalPlayer.CharacterAdded:Wait()
        end)
        if ok and c then
            hum = c:WaitForChild("Humanoid", 5)
        end
    end
    if not hum then return end
    state.speedOn = true
    state.jumpOn  = true
    hum.WalkSpeed = state.speed
    setJump(hum, state.jump)
end

-- ===== Movement tab =====
local Movement = Window:Tab({ Title = "Movement", Icon = "move" })

Movement:Toggle({
    Title = "Speed Hack",
    Desc = "Override WalkSpeed",
    Icon = "gauge",
    Type = "Toggle",
    Default = false,
    Callback = function(v)
        state.speedOn = v
        if not v then restoreDefaults("speed") end
    end,
})

Movement:Slider({
    Title = "WalkSpeed",
    Desc = "16 – 200",
    Icon = "footprints",
    Value = { Min = 16, Max = 200, Default = 16 },
    Callback = function(v)
        state.speed = v
    end,
})

Movement:Toggle({
    Title = "Jump Hack",
    Desc = "Override JumpPower",
    Icon = "arrow-up",
    Type = "Toggle",
    Default = false,
    Callback = function(v)
        state.jumpOn = v
        if not v then restoreDefaults("jump") end
    end,
})

Movement:Slider({
    Title = "JumpPower",
    Desc = "50 – 500",
    Icon = "arrow-big-up",
    Value = { Min = 50, Max = 500, Default = 50 },
    Callback = function(v)
        state.jump = v
    end,
})

Movement:Toggle({
    Title = "Infinite Jump",
    Desc = "Jump mid-air",
    Icon = "feather",
    Type = "Toggle",
    Default = false,
    Callback = function(v) state.infJump = v end,
})

Movement:Button({
    Title = "Set to Original",
    Desc = "Back to 16 / 50",
    Icon = "rotate-ccw",
    Callback = function()
        state.speedOn, state.jumpOn = false, false
        state.speed, state.jump = DEFAULTS.speed, DEFAULTS.jump
        restoreDefaults("both")
    end,
})

-- ===== Teleport tab =====
local Teleport = Window:Tab({ Title = "Teleport", Icon = "map-pin" })

local function getCheckpoints()
    local list = {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("BasePart") or d:IsA("Model") then
            local n = d.Name:lower()
            if n:find("checkpoint") or n:find("stage") or n:find("spawn") then
                table.insert(list, d)
            end
        end
    end
    return list
end

local function checkpointNames()
    local names = {}
    for _, d in ipairs(getCheckpoints()) do table.insert(names, d.Name) end
    if #names == 0 then table.insert(names, "(none found)") end
    return names
end

Teleport:Dropdown({
    Title = "Stage / Checkpoint",
    Desc = "Teleport to a checkpoint",
    Icon = "flag",
    Values = checkpointNames(),
    Multi = false,
    Default = 0,
    Callback = function(selected)
        local target
        for _, d in ipairs(getCheckpoints()) do
            if d.Name == selected then target = d; break end
        end
        if not target then return end
        local hrp = root()
        if not hrp then return end
        if target:IsA("Model") then
            hrp.CFrame = CFrame.new(target:GetPivot().Position + Vector3.new(0, 5, 0))
        elseif target:IsA("BasePart") then
            hrp.CFrame = CFrame.new(target.Position + Vector3.new(0, 5, 0))
        end
    end,
})

Teleport:Button({
    Title = "Refresh Stage List",
    Desc = "Reload checkpoints",
    Icon = "refresh-cw",
    Callback = function()
        local names = checkpointNames()
        if Teleport.SetDropdownValues then
            Teleport:SetDropdownValues("Stage / Checkpoint", names)
        end
    end,
})

-- ===== Visuals tab =====
local Visuals = Window:Tab({ Title = "Visuals", Icon = "eye" })

local boxes = {}

local function newEsp(player)
    local box = Drawing.new("Square")
    box.Thickness = 1; box.Filled = false; box.Visible = false
    box.Color = Color3.fromRGB(0, 255, 0)

    local name = Drawing.new("Text")
    name.Size = 13; name.Center = true; name.Outline = true; name.Visible = false
    name.Color = Color3.fromRGB(255, 255, 255)

    boxes[player] = { box = box, name = name }
end

local function clearEsp(player)
    local e = boxes[player]
    if not e then return end
    for _, d in pairs(e) do if d and d.Remove then d:Remove() end end
    boxes[player] = nil
end

Visuals:Toggle({
    Title = "Player ESP",
    Desc = "Box + name on other players",
    Icon = "box",
    Type = "Toggle",
    Default = false,
    Callback = function(v) state.esp = v end,
})

Visuals:Toggle({
    Title = "Fullbright",
    Desc = "Brighten the map",
    Icon = "sun",
    Type = "Toggle",
    Default = false,
    Callback = function(v)
        local l = game:GetService("Lighting")
        if v then
            l.Brightness = 3
            l.Ambient = Color3.fromRGB(180, 180, 180)
            l.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
            l.FogEnd = 100000
        else
            l.Brightness = 1
            l.Ambient = Color3.fromRGB(70, 70, 70)
            l.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
            l.FogEnd = 1000
        end
    end,
})

-- ===== Misc tab =====
local Misc = Window:Tab({ Title = "Misc", Icon = "settings" })

Misc:Button({
    Title = "Reset Character",
    Desc = "Respawn your character",
    Icon = "skull",
    Callback = function()
        local hum = humanoid()
        if hum then hum.Health = 0 end
    end,
})

Misc:Button({
    Title = "Reapply Stats",
    Desc = "Force current speed/jump onto your humanoid now",
    Icon = "zap",
    Callback = function() forceStats() end,
})

Misc:Button({
    Title = "Rejoin Server",
    Desc = "Reconnect to this server",
    Icon = "log-out",
    Callback = function()
        game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
    end,
})

-- ===== loops =====
UIS.JumpRequest:Connect(function()
    if state.infJump then
        local hum = humanoid()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

RunService.RenderStepped:Connect(function()
    -- persistent stat writes while toggled on
    applyStats()

    local cam = workspace.CurrentCamera
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            if not boxes[p] then newEsp(p) end
            local e = boxes[p]
            local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            local show = false
            if state.esp and hrp and cam then
                local sp, on = cam:WorldToViewportPoint(hrp.Position)
                if on then
                    local dist = (cam.CFrame.Position - hrp.Position).Magnitude
                    local h = math.clamp(1200 / math.max(dist, 1), 8, 400)
                    local w = h * 0.5
                    e.box.Size = Vector2.new(w, h)
                    e.box.Position = Vector2.new(sp.X - w / 2, sp.Y - h / 2)
                    e.box.Visible = true
                    e.name.Text = p.Name
                    e.name.Position = Vector2.new(sp.X, sp.Y - h / 2 - 16)
                    e.name.Visible = true
                    show = true
                end
            end
            if not show then
                e.box.Visible = false
                e.name.Visible = false
            end
        end
    end
end)

-- respawn reapply
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.4)
    applyStats()
end)

Players.PlayerAdded:Connect(function(p)
    if p ~= LocalPlayer then newEsp(p) end
end)
Players.PlayerRemoving:Connect(clearEsp)

print("[srvx] PZ Obby Hub loaded")
