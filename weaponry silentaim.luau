local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local CurrentCamera = workspace.CurrentCamera
local SharedModules = ReplicatedStorage:WaitForChild("SharedModules", 15)
assert(SharedModules, "[SilentAim] SharedModules not found")

local RayCat = nil
for i = 1, 20 do
    local ok, result = pcall(require, SharedModules:WaitForChild("RayCat", 5))
    if ok and type(result) == "table" and result.cat then
        RayCat = result
        break
    end
    task.wait(0.5)
end

if not RayCat then
    warn("[SilentAim] Could not get RayCat module")
    return
end
local Config = {
    Enabled    = false,
    FOVRadius  = 120,
    TargetPart = "Head",
    TeamCheck  = true,
    VisCheck   = true,
    ShowFOV    = true,
    Key        = Enum.KeyCode.RightShift,
    ColorOn    = Color3.fromRGB(255, 55, 55),
    ColorOff   = Color3.fromRGB(75, 75, 75),
    ShotMagMin = 300,
}
local function WorldToScreen(pos)
    local sp, onScreen = CurrentCamera:WorldToViewportPoint(pos)
    return Vector2.new(sp.X, sp.Y), onScreen
end

local function IsVisible(part, selfChr)
    if not Config.VisCheck then return true end
    local origin = CurrentCamera.CFrame.Position
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {
        selfChr,
        part.Parent,
        workspace:FindFirstChild("BulletHoles"),
        workspace:FindFirstChild("Bullets"),
        workspace:FindFirstChild("Hitboxes"),
        workspace:FindFirstChild("Ragdolls"),
        workspace:FindFirstChild("PickupWeapons"),
    }
    return workspace:Raycast(origin, part.Position - origin, params) == nil
end

local function IsEnemy(plr)
    if plr == LocalPlayer then return false end
    if not Config.TeamCheck then return true end
    if not LocalPlayer.Team or not plr.Team then return true end
    return plr.Team ~= LocalPlayer.Team
end

local function GetBestTarget()
    local chr = LocalPlayer.Character
    if not chr then return nil end
    local hum = chr:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end

    local vpSize = CurrentCamera.ViewportSize
    local center = Vector2.new(vpSize.X / 2, vpSize.Y / 2)
    local best, bestDist = nil, Config.FOVRadius + 1

    for _, plr in ipairs(Players:GetPlayers()) do
        if not IsEnemy(plr) then continue end
        local pChr = plr.Character
        if not pChr then continue end
        local phum = pChr:FindFirstChildOfClass("Humanoid")
        if not phum or phum.Health <= 0 then continue end

        local part = nil

        local hitboxFolder = workspace:FindFirstChild("Hitboxes")
        if hitboxFolder then
            for _, hb in ipairs(hitboxFolder:GetChildren()) do
                local weld = hb:FindFirstChild("HitboxConstraint")
                if weld and weld:IsA("Weld")
                   and weld.Part1
                   and weld.Part1.Parent == pChr
                   and (hb.Name == Config.TargetPart or hb.Name == "Head") then
                    part = hb
                    break
                end
            end
        end

        if not part then
            part = pChr:FindFirstChild(Config.TargetPart)
                or pChr:FindFirstChild("HumanoidRootPart")
        end
        if not part then continue end

        local sp, onScreen = WorldToScreen(part.Position)
        if not onScreen then continue end

        local d = (sp - center).Magnitude
        if d >= bestDist then continue end

        local ok, vis = pcall(IsVisible, part, chr)
        if ok and not vis then continue end

        best     = part
        bestDist = d
    end

    return best
end

local origCat = RayCat.cat

RayCat.cat = function(origin, direction, callback, allowHitbox, bulletSize, ignoreInstance)
    if Config.Enabled and direction.Magnitude >= Config.ShotMagMin then
        local ok, target = pcall(GetBestTarget)
        if ok and target and target.Parent then
            local chr = LocalPlayer.Character
            local hrp = chr and chr:FindFirstChild("HumanoidRootPart")
            if hrp then
                local shootOrigin = (hrp.CFrame * CFrame.new(0, 1.5, 0)).Position
                local mag         = direction.Magnitude
                local newDir      = (target.Position - origin).Unit * mag
                return origCat(origin, newDir, callback, allowHitbox, bulletSize, ignoreInstance)
            end
        end
    end
    return origCat(origin, direction, callback, allowHitbox, bulletSize, ignoreInstance)
end

print("hooked")

local Gui = Instance.new("ScreenGui")
Gui.Name           = "SilentAimV6"
Gui.ResetOnSpawn   = false
Gui.IgnoreGuiInset = true
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent         = LocalPlayer.PlayerGui

local Ring = Instance.new("Frame")
Ring.BackgroundTransparency = 1
Ring.BorderSizePixel        = 0
Ring.ZIndex                 = 10
Ring.Parent                 = Gui
local RingStroke = Instance.new("UIStroke", Ring)
RingStroke.Thickness    = 1.5
RingStroke.Transparency = 0.35
Instance.new("UICorner", Ring).CornerRadius = UDim.new(1, 0)

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size                   = UDim2.new(0, 240, 0, 22)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Font                   = Enum.Font.GothamBold
StatusLbl.TextSize               = 13
StatusLbl.TextStrokeTransparency = 0.4
StatusLbl.TextStrokeColor3       = Color3.new(0, 0, 0)
StatusLbl.ZIndex                 = 11
StatusLbl.Parent                 = Gui

local Dot = Instance.new("Frame")
Dot.Size                   = UDim2.new(0, 8, 0, 8)
Dot.BackgroundColor3       = Color3.fromRGB(255, 55, 55)
Dot.BackgroundTransparency = 0.1
Dot.BorderSizePixel        = 0
Dot.ZIndex                 = 11
Dot.Visible                = false
Dot.Parent                 = Gui
Instance.new("UICorner", Dot).CornerRadius = UDim.new(1, 0)

local Line = Instance.new("Frame")
Line.AnchorPoint           = Vector2.new(0, 0.5)
Line.BackgroundColor3      = Color3.fromRGB(255, 55, 55)
Line.BackgroundTransparency = 0.55
Line.BorderSizePixel       = 0
Line.Size                  = UDim2.new(0, 0, 0, 1)
Line.ZIndex                = 10
Line.Visible               = false
Line.Parent                = Gui

local VisualTarget = nil

RunService.RenderStepped:Connect(function()
    if Config.Enabled then
        local ok, res = pcall(GetBestTarget)
        VisualTarget = ok and res or nil
    else
        VisualTarget = nil
    end

    local vpSize = CurrentCamera.ViewportSize
    local cx = vpSize.X / 2
    local cy = vpSize.Y / 2
    local r  = Config.FOVRadius

    if Config.ShowFOV then
        Ring.Visible  = true
        Ring.Size     = UDim2.new(0, r * 2, 0, r * 2)
        Ring.Position = UDim2.new(0, cx - r, 0, cy - r)
        RingStroke.Color        = Config.Enabled and Config.ColorOn or Config.ColorOff
        RingStroke.Transparency = Config.Enabled and 0.05 or 0.6
    else
        Ring.Visible = false
    end

    local partTag = Config.TargetPart == "Head" and "HEAD" or "TORSO"
    StatusLbl.Text = Config.Enabled
        and ("on | " .. partTag .. "]")
        or  "off"
    StatusLbl.TextColor3 = Config.Enabled
        and Color3.fromRGB(80, 255, 80)
        or  Color3.fromRGB(220, 55, 55)
    StatusLbl.Position = UDim2.new(0, cx - 120, 0, cy + r + 8)

    if VisualTarget and VisualTarget.Parent then
        local sp, onScreen = WorldToScreen(VisualTarget.Position)
        if onScreen then
            Dot.Position  = UDim2.new(0, sp.X - 4, 0, sp.Y - 4)
            Dot.Visible   = true
            local dx      = sp.X - cx
            local dy      = sp.Y - cy
            Line.Position = UDim2.new(0, cx, 0, cy)
            Line.Size     = UDim2.new(0, math.sqrt(dx * dx + dy * dy), 0, 1)
            Line.Rotation = math.deg(math.atan2(dy, dx))
            Line.Visible  = true
            return
        end
    end

    Dot.Visible  = false
    Line.Visible = false
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end

    if input.KeyCode == Config.Key then
        Config.Enabled = not Config.Enabled
        TweenService:Create(RingStroke, TweenInfo.new(0.12), {
            Thickness = Config.Enabled and 2.5 or 1.5
        }):Play()

    elseif input.KeyCode == Enum.KeyCode.LeftBracket then
        Config.FOVRadius = math.max(20, Config.FOVRadius - 10)

    elseif input.KeyCode == Enum.KeyCode.RightBracket then
        Config.FOVRadius = math.min(600, Config.FOVRadius + 10)

    elseif input.KeyCode == Enum.KeyCode.T then
        Config.TargetPart = Config.TargetPart == "Head" and "HumanoidRootPart" or "Head"
    end
end)

LocalPlayer.CharacterAdded:Connect(function()
    VisualTarget = nil
end)

print("loaded")
