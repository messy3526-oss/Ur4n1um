local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LP = Players.LocalPlayer

-- Settings
local Settings = {
    Aimbot = { Enabled = true, Smoothness = 0.35, Keybind = Enum.KeyCode.F, FOV = 180, ShowFOV = true },
    Silent = { Enabled = true, FOV = 200, ShowFOV = true, ValCheck = true },
    ESP = { Enabled = true, Box = true, Name = true, HP = true, Tracer = false },
    UI = { Open = true }
}

local aimToggle = false
local target = nil
local silentTarget = nil
local drawings = {}
local guiFrame = nil

-- FOV circles
local fovAim = Drawing.new("Circle")
fovAim.Visible = false; fovAim.Thickness = 2; fovAim.NumSides = 64; fovAim.Filled = false; fovAim.Transparency = 1; fovAim.Color = Color3.fromRGB(255,80,80)

local fovSilent = Drawing.new("Circle")
fovSilent.Visible = false; fovSilent.Thickness = 2; fovSilent.NumSides = 64; fovSilent.Filled = false; fovSilent.Transparency = 1; fovSilent.Color = Color3.fromRGB(80,150,255)

-- Helpers
local function Alive(p)
    local c = p.Character; if not c then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    return h and h.Health > 0 and h.RootPart
end

local function GetPart(p)
    if not p then return nil end
    local c = p.Character; if not c then return nil end
    local part = c:FindFirstChild("Head")
    if not part then part = c:FindFirstChild("HumanoidRootPart") end
    return part
end

local function ClosestAim(maxD)
    local best, bd = nil, maxD or Settings.Aimbot.FOV
    local cx, cy = Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LP and Alive(p) then
            local part = GetPart(p)
            if part then
                local pos, on = Camera:WorldToViewportPoint(part.Position)
                if on then
                    local d = (Vector2.new(pos.X, pos.Y) - Vector2.new(cx, cy)).Magnitude
                    if d < bd then best, bd = p, d end
                end
            end
        end
    end
    return best
end

local function ClosestSilent(maxD)
    local best, bd = nil, maxD or Settings.Silent.FOV
    local mx, my = UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LP and Alive(p) then
            local part = GetPart(p)
            if part then
                local pos, on = Camera:WorldToViewportPoint(part.Position)
                if on then
                    local d = (Vector2.new(pos.X, pos.Y) - Vector2.new(mx, my)).Magnitude
                    if d < bd then best, bd = p, d end
                end
            end
        end
    end
    return best
end

local function Check(p)
    if not Settings.Silent.ValCheck then return true end
    if not p then return false end
    local c = p.Character; if not c then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return false end
    if not c:FindFirstChild("Head") then return false end
    return true
end

-- ESP
local function CreateESP(p)
    if drawings[p] then return end
    drawings[p] = {
        Box = Drawing.new("Square"),
        BoxO = Drawing.new("Square"),
        Name = Drawing.new("Text"),
        HP = Drawing.new("Square"),
        HPO = Drawing.new("Square"),
        HPText = Drawing.new("Text"),
        Tracer = Drawing.new("Line"),
        Dist = Drawing.new("Text")
    }
    local d = drawings[p]
    d.Box.Thickness = 1.5; d.Box.Filled = false; d.Box.Color = Color3.new(1,1,1); d.Box.Visible = false
    d.BoxO.Thickness = 3; d.BoxO.Filled = false; d.BoxO.Color = Color3.new(0,0,0); d.BoxO.Visible = false
    d.Name.Size = 14; d.Name.Center = true; d.Name.Outline = true; d.Name.Color = Color3.new(1,1,1); d.Name.Visible = false
    d.HP.Filled = true; d.HP.Color = Color3.new(0,1,0); d.HP.Visible = false
    d.HPO.Thickness = 1.5; d.HPO.Filled = false; d.HPO.Color = Color3.new(0,0,0); d.HPO.Visible = false
    d.HPText.Size = 11; d.HPText.Center = true; d.HPText.Outline = true; d.HPText.Color = Color3.new(1,1,1); d.HPText.Visible = false
    d.Tracer.Thickness = 1.5; d.Tracer.Color = Color3.new(1,1,1); d.Tracer.Visible = false
    d.Dist.Size = 12; d.Dist.Center = true; d.Dist.Outline = true; d.Dist.Color = Color3.fromRGB(200,200,200); d.Dist.Visible = false
end

local function UpdESP()
    for p, d in pairs(drawings) do
        local c = p.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = h and h.RootPart
        local head = c and c:FindFirstChild("Head")
        
        if not Settings.ESP.Enabled or not h or not r or h.Health <= 0 or not c then
            d.Box.Visible = false; d.BoxO.Visible = false; d.Name.Visible = false
            d.HP.Visible = false; d.HPO.Visible = false; d.HPText.Visible = false
            d.Tracer.Visible = false; d.Dist.Visible = false
        else
            local hp = head and head.Position or r.Position + Vector3.new(0, 3, 0)
            local hs, hon = Camera:WorldToViewportPoint(hp)
            local rs, ron = Camera:WorldToViewportPoint(r.Position)
            
            if not hon and not ron then
                d.Box.Visible = false; d.BoxO.Visible = false; d.Name.Visible = false
                d.HP.Visible = false; d.HPO.Visible = false; d.HPText.Visible = false
                d.Tracer.Visible = false; d.Dist.Visible = false
            else
                local bh = math.abs(hs.Y - rs.Y) * 1.3
                if bh < 10 then bh = 30 end
                local bw = bh * 0.6
                local cx = (hs.X + rs.X) / 2
                local ty = hs.Y - bh * 0.15
                local color = p.Team and p.Team.TeamColor.Color or Color3.new(1,1,1)
                local dist = (Camera.CFrame.Position - r.Position).Magnitude
                
                if Settings.ESP.Box then
                    d.BoxO.Size = Vector2.new(bw+2, bh+2)
                    d.BoxO.Position = Vector2.new(cx - bw/2 - 1, ty - 1)
                    d.BoxO.Visible = true
                    d.Box.Size = Vector2.new(bw, bh)
                    d.Box.Position = Vector2.new(cx - bw/2, ty)
                    d.Box.Visible = true
                    d.Box.Color = color
                else
                    d.Box.Visible = false; d.BoxO.Visible = false
                end
                
                if Settings.ESP.Name then
                    d.Name.Text = p.Name
                    d.Name.Position = Vector2.new(cx, ty - 16)
                    d.Name.Visible = true
                else
                    d.Name.Visible = false
                end
                
                if Settings.ESP.HP then
                    local pct = math.clamp(h.Health / h.MaxHealth, 0, 1)
                    local hc = Color3.fromRGB(255 * (1 - pct), 255 * pct, 0)
                    local bx = cx + bw/2 + 4
                    local by = ty + bh - (bh * pct)
                    
                    d.HPO.Size = Vector2.new(6, bh + 2)
                    d.HPO.Position = Vector2.new(bx - 1, ty - 1)
                    d.HPO.Visible = true
                    d.HP.Size = Vector2.new(4, bh * pct)
                    d.HP.Position = Vector2.new(bx, by)
                    d.HP.Visible = true
                    d.HP.Color = hc
                    d.HPText.Text = math.floor(h.Health) .. "/" .. math.floor(h.MaxHealth)
                    d.HPText.Position = Vector2.new(bx + 2, by - 14)
                    d.HPText.Visible = true
                else
                    d.HP.Visible = false; d.HPO.Visible = false; d.HPText.Visible = false
                end
                
                if Settings.ESP.Tracer then
                    d.Tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                    d.Tracer.To = Vector2.new(cx, rs.Y)
                    d.Tracer.Visible = true
                    d.Tracer.Color = color
                else
                    d.Tracer.Visible = false
                end
                
                d.Dist.Text = math.floor(dist) .. "m"
                d.Dist.Position = Vector2.new(cx, ty + bh + 4)
                d.Dist.Visible = true
            end
        end
    end
end

-- UI
local function MakeUI()
    local sg = Instance.new("ScreenGui")
    sg.Name = "HAI"
    sg.ResetOnSpawn = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    
    local ok = pcall(function() sg.Parent = game:GetService("CoreGui") end)
    if not ok then
        local retry = pcall(function() sg.Parent = LP:WaitForChild("PlayerGui") end)
        if not retry then
            warn("HackerAI: Could not parent GUI")
            return
        end
    end
    
    local f = Instance.new("Frame")
    f.Name = "Main"
    f.Size = UDim2.new(0, 300, 0, 420)
    f.Position = UDim2.new(0, 100, 0, 100)
    f.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
    f.BackgroundTransparency = 0.05
    f.BorderSizePixel = 0
    f.Active = true
    f.Draggable = true
    f.Parent = sg
    guiFrame = f
    
    local uc = Instance.new("UICorner")
    uc.CornerRadius = UDim.new(0, 8)
    uc.Parent = f
    
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.5
    stroke.Color = Color3.fromRGB(60, 60, 80)
    stroke.Parent = f
    
    -- Title bar
    local title = Instance.new("Frame")
    title.Size = UDim2.new(1, 0, 0, 32)
    title.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
    title.BorderSizePixel = 0
    title.Parent = f
    Instance.new("UICorner", title).CornerRadius = UDim.new(0, 8)
    
    local cover = Instance.new("Frame")
    cover.Size = UDim2.new(1, 0, 0, 4)
    cover.Position = UDim2.new(0, 0, 1, -4)
    cover.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
    cover.BorderSizePixel = 0
    cover.Parent = title
    
    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(1, -40, 1, 0)
    txt.Position = UDim2.new(0, 12, 0, 0)
    txt.BackgroundTransparency = 1
    txt.Text = "Ur4n1um"
    txt.TextColor3 = Color3.fromRGB(200, 200, 255)
    txt.TextSize = 15
    txt.Font = Enum.Font.GothamBold
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.Parent = title
    
    local close = Instance.new("TextButton")
    close.Size = UDim2.new(0, 24, 0, 24)
    close.Position = UDim2.new(1, -28, 0, 4)
    close.BackgroundTransparency = 1
    close.Text = "X"
    close.TextColor3 = Color3.fromRGB(255, 80, 80)
    close.TextSize = 14
    close.Font = Enum.Font.GothamBold
    close.Parent = title
    close.MouseButton1Click:Connect(function() f.Visible = false end)
    
    local yOff = 40
    
    local function AddToggle(n, get, set)
        local bg = Instance.new("Frame")
        bg.Size = UDim2.new(1, -10, 0, 26)
        bg.Position = UDim2.new(0, 5, 0, yOff)
        bg.BackgroundColor3 = Color3.fromRGB(25, 25, 38)
        bg.BackgroundTransparency = 0.5
        bg.BorderSizePixel = 0
        bg.Parent = f
        Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 4)
        
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -50, 1, 0)
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = n
        lbl.TextColor3 = Color3.fromRGB(200, 200, 220)
        lbl.TextSize = 13
        lbl.Font = Enum.Font.Gotham
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = bg
        
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 36, 0, 18)
        btn.Position = UDim2.new(1, -44, 0, 4)
        btn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
        btn.BorderSizePixel = 0
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Parent = bg
        Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
        
        local ind = Instance.new("Frame")
        ind.Size = UDim2.new(0, 14, 0, 14)
        ind.Position = UDim2.new(0, 2, 0, 2)
        ind.BackgroundColor3 = Color3.fromRGB(80, 80, 100)
        ind.BorderSizePixel = 0
        ind.Parent = btn
        Instance.new("UICorner", ind).CornerRadius = UDim.new(1, 0)
        
        local function upd()
            local v = get()
            ind.BackgroundColor3 = v and Color3.fromRGB(80, 200, 120) or Color3.fromRGB(80, 80, 100)
            btn.BackgroundColor3 = v and Color3.fromRGB(40, 80, 50) or Color3.fromRGB(40, 40, 55)
            ind.Position = v and UDim2.new(0, 20, 0, 2) or UDim2.new(0, 2, 0, 2)
        end
        upd()
        btn.MouseButton1Click:Connect(function() set(not get()); upd() end)
        yOff = yOff + 30
    end
    
    local function AddSlider(n, get, set, mn, mx)
        local bg = Instance.new("Frame")
        bg.Size = UDim2.new(1, -10, 0, 34)
        bg.Position = UDim2.new(0, 5, 0, yOff)
        bg.BackgroundColor3 = Color3.fromRGB(25, 25, 38)
        bg.BackgroundTransparency = 0.5
        bg.BorderSizePixel = 0
        bg.Parent = f
        Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 4)
        
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(0.65, -8, 0, 16)
        lbl.Position = UDim2.new(0, 10, 0, 2)
        lbl.BackgroundTransparency = 1
        lbl.Text = n
        lbl.TextColor3 = Color3.fromRGB(200, 200, 220)
        lbl.TextSize = 13
        lbl.Font = Enum.Font.Gotham
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = bg
        
        local vl = Instance.new("TextLabel")
        vl.Size = UDim2.new(0.35, -8, 0, 16)
        vl.Position = UDim2.new(0.65, 0, 0, 2)
        vl.BackgroundTransparency = 1
        vl.Text = tostring(get())
        vl.TextColor3 = Color3.fromRGB(100, 200, 255)
        vl.TextSize = 12
        vl.Font = Enum.Font.GothamSemibold
        vl.TextXAlignment = Enum.TextXAlignment.Right
        vl.Parent = bg
        
        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, -20, 0, 4)
        bar.Position = UDim2.new(0, 10, 0, 24)
        bar.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
        bar.BorderSizePixel = 0
        bar.Parent = bg
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
        
        local fill = Instance.new("Frame")
        fill.Size = UDim2.new((get() - mn) / (mx - mn), 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(80, 150, 200)
        fill.BorderSizePixel = 0
        fill.Parent = bar
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
        
        local hit = Instance.new("TextButton")
        hit.Size = UDim2.new(1, 0, 0, 14)
        hit.Position = UDim2.new(0, 0, 0, -5)
        hit.BackgroundTransparency = 1
        hit.Text = ""
        hit.Parent = bar
        
        hit.MouseButton1Down:Connect(function()
            local drag = true
            local c; c = UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then drag = false; c:Disconnect() end end)
            RunService.RenderStepped:Connect(function()
                if not drag then return end
                local m = UIS:GetMouseLocation()
                local ap = bar.AbsolutePosition
                local as = bar.AbsoluteSize
                local rx = math.clamp((m.X - ap.X) / as.X, 0, 1)
                local v = math.floor((mn + (mx - mn) * rx) * 10 + 0.5) / 10
                fill.Size = UDim2.new(rx, 0, 1, 0)
                vl.Text = tostring(v)
                set(v)
                if n == "FOV" then fovAim.Radius = v
                elseif n == "Silent FOV" then fovSilent.Radius = v end
            end)
        end)
        yOff = yOff + 38
    end
    
    -- Build
    AddToggle("Aimbot", function() return Settings.Aimbot.Enabled end, function(v) Settings.Aimbot.Enabled = v end)
    AddSlider("Smoothness", function() return Settings.Aimbot.Smoothness end, function(v) Settings.Aimbot.Smoothness = v end, 0, 1)
    AddSlider("FOV", function() return Settings.Aimbot.FOV end, function(v) Settings.Aimbot.FOV = v end, 20, 500)
    AddToggle("Show FOV", function() return Settings.Aimbot.ShowFOV end, function(v) Settings.Aimbot.ShowFOV = v end)
    AddToggle("Silent Aim", function() return Settings.Silent.Enabled end, function(v) Settings.Silent.Enabled = v end)
    AddSlider("Silent FOV", function() return Settings.Silent.FOV end, function(v) Settings.Silent.FOV = v end, 20, 500)
    AddToggle("ValCheck", function() return Settings.Silent.ValCheck end, function(v) Settings.Silent.ValCheck = v end)
    AddToggle("ESP", function() return Settings.ESP.Enabled end, function(v) Settings.ESP.Enabled = v end)
    AddToggle("Boxes", function() return Settings.ESP.Box end, function(v) Settings.ESP.Box = v end)
    AddToggle("Names", function() return Settings.ESP.Name end, function(v) Settings.ESP.Name = v end)
    AddToggle("Health", function() return Settings.ESP.HP end, function(v) Settings.ESP.HP = v end)
    AddToggle("Tracers", function() return Settings.ESP.Tracer end, function(v) Settings.ESP.Tracer = v end)
end

-- Init
for _, p in pairs(Players:GetPlayers()) do
    if p ~= LP then CreateESP(p) end
end
Players.PlayerAdded:Connect(function(p)
    if p ~= LP then CreateESP(p) end
end)
Players.PlayerRemoving:Connect(function(p)
    if drawings[p] then
        for _, d in pairs(drawings[p]) do d:Remove() end
        drawings[p] = nil
    end
end)

MakeUI()

-- Keybinds
UIS.InputBegan:Connect(function(input, proc)
    if proc then return end
    if input.KeyCode == Settings.Aimbot.Keybind then
        aimToggle = not aimToggle
        if aimToggle then
            target = ClosestAim(Settings.Aimbot.FOV)
            print("Aimbot ON - target:", target and target.Name or "none")
        else
            target = nil
            print("Aimbot OFF")
        end
    end
    if input.KeyCode == Enum.KeyCode.RightShift then
        if guiFrame then
            guiFrame.Visible = not guiFrame.Visible
        end
    end
end)

-- Main loop
RunService.RenderStepped:Connect(function()
    -- FOV circles
    if Settings.Aimbot.Enabled and Settings.Aimbot.ShowFOV then
        fovAim.Visible = true
        fovAim.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
        fovAim.Radius = Settings.Aimbot.FOV
    else
        fovAim.Visible = false
    end
    
    if Settings.Silent.Enabled and Settings.Silent.ShowFOV then
        fovSilent.Visible = true
        fovSilent.Position = UIS:GetMouseLocation()
        fovSilent.Radius = Settings.Silent.FOV
    else
        fovSilent.Visible = false
    end
    
    -- Silent aim target
    silentTarget = nil
    if Settings.Silent.Enabled then
        local c = ClosestSilent(Settings.Silent.FOV)
        if c and Check(c) then
            silentTarget = c
        end
    end
    
    -- Aimbot
    if Settings.Aimbot.Enabled and aimToggle then
        if not target or not Alive(target) then
            target = ClosestAim(Settings.Aimbot.FOV)
        end
        if target then
            local part = GetPart(target)
            if part and Alive(target) then
                local pos, on = Camera:WorldToViewportPoint(part.Position)
                if on then
                    local cx, cy = Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2
                    local dx, dy = pos.X - cx, pos.Y - cy
                    local dist = math.sqrt(dx * dx + dy * dy)
                    
                    if dist <= Settings.Aimbot.FOV then
                        local factor = 1 - math.clamp(Settings.Aimbot.Smoothness, 0, 0.95)
                        local ok = pcall(mousemoverel, dx * factor, dy * factor)
                    else
                        target = ClosestAim(Settings.Aimbot.FOV)
                        if not target then aimToggle = false end
                    end
                end
            else
                target = ClosestAim(Settings.Aimbot.FOV)
                if not target then aimToggle = false end
            end
        else
            aimToggle = false
        end
    end
    
    -- ESP
    UpdESP()
end)

-- Silent aim hook
local hookOk, hookErr = pcall(function()
    if hookmetamethod and getnamecallmethod then
        local old = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            if method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" then
                if Settings.Silent.Enabled and silentTarget and Check(silentTarget) then
                    local part = GetPart(silentTarget)
                    if part then
                        local mp = UIS:GetMouseLocation()
                        local pp, on = Camera:WorldToViewportPoint(part.Position)
                        if on then
                            local sp = Vector2.new(pp.X, pp.Y)
                            if (sp - mp).Magnitude <= Settings.Silent.FOV then
                                return part, part.Position, Vector3.new(0, 0, 0)
                            end
                        end
                    end
                end
            end
            return old(self, ...)
        end)
    end
end)

print("=== HackerAI Loaded ===")
print("F = toggle aimbot | RightShift = GUI")