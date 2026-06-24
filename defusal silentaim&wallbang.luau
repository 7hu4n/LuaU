local Settings = {
    Enabled = true,
    FOV = 100,
    TeamCheck = false,
}

local p = game:GetService("Players")
local w = game:GetService("Workspace")
local rs = game:GetService("RunService")
local u = game:GetService("UserInputService")
local r = game:GetService("ReplicatedStorage")
local l = Players.LocalPlayer
local cam = Workspace.CurrentCamera

if not hookmetamethod then return warn("not supported") end
if getgenv()._sa_unhook then pcall(getgenv()._sa_unhook) end

local Events = RS:WaitForChild("Events")
local HandleShots = Events:FindFirstChild("HandleShots")
local HitRemote

for _, v in ipairs(Events:GetChildren()) do
    if v:IsA("UnreliableRemoteEvent") and (string.byte(v.Name, 1) or 0) > 127 then
        HitRemote = v
        break
    end
end

if not HandleShots or not HitRemote then return warn("remotes not found") end

local Weapons = RS:FindFirstChild("Weapons")

local function round(n)
    return math.round(n * 1000) / 1000
end

local function roundVec(v)
    return Vector3.new(round(v.X), round(v.Y), round(v.Z))
end

local function getWeapon()
    if not Weapons then return nil end
    local chr = LP.Character
    if not chr then return nil end
    for _, c in ipairs(chr:GetChildren()) do
        if c:IsA("Tool") then
            local w = Weapons:FindFirstChild(c.Name)
            if w then return w end
        end
    end
    return nil
end

local targetHead, targetChar
local fovCircle
pcall(function()
    if Drawing then
        fovCircle = Drawing.new("Circle")
        fovCircle.Thickness = 1.5
        fovCircle.Transparency = 0.7
        fovCircle.Filled = false
        fovCircle.Visible = true
        fovCircle.Radius = Settings.FOV
        fovCircle.Color = Color3.fromRGB(255, 50, 50)
    end
end)

RunService.RenderStepped:Connect(function()
    targetHead, targetChar = nil, nil
    if not Settings.Enabled then return end

    local best = Settings.FOV
    local center = Camera.ViewportSize / 2

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and plr:GetAttribute("Team") ~= "Spectator" then
            local hp = plr:GetAttribute("Health")
            if hp and hp > 0 then
                if not Settings.TeamCheck or LP:GetAttribute("Team") ~= plr:GetAttribute("Team") then
                    local head = plr.Character:FindFirstChild("Head")
                    if head then
                        local sp, vis = Camera:WorldToViewportPoint(head.Position)
                        if vis then
                            local dist = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if dist < best then
                                targetHead = head
                                targetChar = plr.Character
                                best = dist
                            end
                        end
                    end
                end
            end
        end
    end

    if fovCircle then
        fovCircle.Visible = Settings.Enabled
        fovCircle.Radius = Settings.FOV
        fovCircle.Position = center
        fovCircle.Color = targetHead and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 50, 50)
    end
end)

local old
old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    if not Settings.Enabled then return old(self, ...) end

    if method == "FireServer" and self == HandleShots and not checkcaller() then
        local args = {...}
        if args[2] == "Shoot" and targetHead and targetChar then
            local pos = roundVec(targetHead.Position)
            local normal = roundVec((Camera.CFrame.Position - targetHead.Position).Unit)
            task.spawn(function()
                HitRemote:FireServer({
                    Hit = targetChar,
                    Position = pos,
                    Normal = normal,
                    PartName = "Head",
                    hS = 0,
                }, getWeapon(), false, false)
            end)
        end
    end

    if method == "FireServer" and self == HitRemote and not checkcaller() then
        local args = {...}
        if type(args[1]) == "table" and targetHead and targetChar then
            local pos = roundVec(targetHead.Position)
            local normal = roundVec((Camera.CFrame.Position - targetHead.Position).Unit)
            args[1] = {
                Hit = targetChar,
                Position = pos,
                Normal = normal,
                PartName = "Head",
                hS = 0,
            }
            return old(self, unpack(args))
        end
    end

    return old(self, ...)
end))

getgenv()._sa_unhook = function()
    hookmetamethod(game, "__namecall", old)
end

UIS.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.Z then
        Settings.Enabled = not Settings.Enabled
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "Silent Aim",
                Text = Settings.Enabled and "Enabled" or "Disabled",
                Duration = 2,
            })
        end)
    end
end)
