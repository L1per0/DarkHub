print("[dark] NEW BUILD v4.0.0", os.time())

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local SCRIPT_NAME = "DARK Hub"
local SCRIPT_VERSION = "v4.0.0"

local Window = Library:CreateWindow({
    Title = SCRIPT_NAME,
    Footer = SCRIPT_NAME .. " " .. SCRIPT_VERSION,
    ToggleKeybind = Enum.KeyCode.RightControl,
    Center = true,
    AutoShow = true,
})

local Tabs = {
    Player = Window:AddTab("Player", "user"),
    Target = Window:AddTab("Target", "crosshair"),
    Combat = Window:AddTab("Combat", "sword"),
    Auras = Window:AddTab("Auras", "zap"),
    Defense = Window:AddTab("Defense", "shield"),
    Visual = Window:AddTab("Visual", "eye"),
    Misc = Window:AddTab("Misc", "list"),
    Settings = Window:AddTab("Settings", "settings"),
}

-- ================= Helpers =================
local function getChar() return LocalPlayer.Character end
local function getHum()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local GrabEvents = ReplicatedStorage:FindFirstChild("GrabEvents")
local CreateGrabLine = GrabEvents and GrabEvents:FindFirstChild("CreateGrabLine")
local DestroyGrabLine = GrabEvents and GrabEvents:FindFirstChild("DestroyGrabLine")

-- ================= Winter GUI Decor =================
-- (код декора без изменений из v2.2.0)

-- ================= Player: Movement =================
local PlayerGroup = Tabs.Player:AddLeftGroupbox("Movement")

local walkSpeedEnabled = false
local walkSpeedValue = 16
local jpEnabled = false
local jpValue = 50
local wsBV, wsConn, jpConn = nil, nil, nil

local function stopWalkSpeed()
    if wsConn then wsConn:Disconnect(); wsConn = nil end
    if wsBV then wsBV:Destroy(); wsBV = nil end
    local hum = getHum()
    if hum then hum.WalkSpeed = 16 end
end

local function startWalkSpeed()
    stopWalkSpeed()
    local hrp = getRoot()
    if not hrp then return end
    local hum = getHum()
    if hum then hum.WalkSpeed = 0 end
    wsBV = Instance.new("BodyVelocity")
    wsBV.MaxForce = Vector3.new(1e5, 0, 1e5)
    wsBV.Velocity = Vector3.new(0, 0, 0)
    wsBV.Parent = hrp
    wsConn = RunService.RenderStepped:Connect(function()
        local root = getRoot()
        if not root or not wsBV.Parent then return end
        local cam = Workspace.CurrentCamera
        local dir = Vector3.new()
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
        dir = Vector3.new(dir.X, 0, dir.Z)
        wsBV.Velocity = dir.Magnitude > 0 and dir.Unit * walkSpeedValue or Vector3.new(0, 0, 0)
    end)
end

local function stopJumpPower()
    if jpConn then task.cancel(jpConn); jpConn = nil end
    local hum = getHum()
    if hum then hum.UseJumpPower = true; hum.JumpPower = 50 end
end

local function startJumpPower()
    stopJumpPower()
    jpConn = task.spawn(function()
        while jpEnabled do
            task.wait(0.1)
            local hum = getHum()
            if hum then hum.UseJumpPower = true; hum.JumpPower = jpValue end
        end
    end)
end

PlayerGroup:AddToggle("WalkSpeedEnabled", {
    Text = "WalkSpeed", Default = false,
    Callback = function(v) walkSpeedEnabled = v; if v then startWalkSpeed() else stopWalkSpeed() end end,
})
PlayerGroup:AddSlider("WalkSpeedValue", {
    Text = "WalkSpeed Value", Default = 16, Min = 16, Max = 300, Rounding = 0,
    Callback = function(v)
        walkSpeedValue = v
        if wsBV and wsBV.Velocity.Magnitude > 0 then wsBV.Velocity = wsBV.Velocity.Unit * v end
    end,
})
PlayerGroup:AddToggle("JumpPowerEnabled", {
    Text = "Jump Power", Default = false,
    Callback = function(v) jpEnabled = v; if v then startJumpPower() else stopJumpPower() end end,
})
PlayerGroup:AddSlider("JumpPowerValue", {
    Text = "Jump Power Value", Default = 50, Min = 50, Max = 500, Rounding = 0,
    Callback = function(v) jpValue = v end,
})

-- Infinite Jump
local infJumpEnabled = false
local infJumpConn = nil
local function startInfJump()
    if infJumpConn then infJumpConn:Disconnect() end
    infJumpConn = UserInputService.JumpRequest:Connect(function()
        if infJumpEnabled then
            local hum = getHum()
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
    end)
end
local function stopInfJump()
    infJumpEnabled = false
    if infJumpConn then infJumpConn:Disconnect(); infJumpConn = nil end
end
PlayerGroup:AddToggle("InfiniteJump", {
    Text = "Infinite Jump", Default = false,
    Callback = function(v) infJumpEnabled = v; if v then startInfJump() else stopInfJump() end end,
})

-- Noclip
local noclipEnabled = false
local noclipConn = nil
local function startNoclip()
    if noclipConn then noclipConn:Disconnect() end
    noclipConn = RunService.Stepped:Connect(function()
        if noclipEnabled then
            local char = getChar()
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
            end
        end
    end)
end
local function stopNoclip()
    noclipEnabled = false
    if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
end
PlayerGroup:AddToggle("Noclip", {
    Text = "Noclip", Default = false,
    Callback = function(v) noclipEnabled = v; if v then startNoclip() else stopNoclip() end end,
})

-- Fly
local flyEnabled = false
local flyBV, flyBG, flyConn = nil, nil, nil
local flySpeed = 50
local function stopFly()
    flyEnabled = false
    if flyBV then flyBV:Destroy(); flyBV = nil end
    if flyBG then flyBG:Destroy(); flyBG = nil end
    if flyConn then flyConn:Disconnect(); flyConn = nil end
end
local function startFly()
    stopFly()
    flyEnabled = true
    local hrp = getRoot()
    if not hrp then return end
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    flyBV.Velocity = Vector3.new(0, 0, 0)
    flyBV.Parent = hrp
    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    flyBG.P = 1000
    flyBG.Parent = hrp
    flyConn = RunService.RenderStepped:Connect(function()
        if not flyEnabled then return end
        local root = getRoot()
        if not root then return end
        local cam = Workspace.CurrentCamera
        local dir = Vector3.new()
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.new(0, 1, 0) end
        flyBV.Velocity = dir.Magnitude > 0 and dir.Unit * flySpeed or Vector3.new(0, 0, 0)
        flyBG.CFrame = cam.CFrame
    end)
end
PlayerGroup:AddSlider("FlySpeed", {
    Text = "Fly Speed", Default = 50, Min = 10, Max = 300, Rounding = 0,
    Callback = function(v) flySpeed = v end,
})
PlayerGroup:AddToggle("FlyEnabled", {
    Text = "Fly", Default = false,
    Callback = function(v) if v then startFly() else stopFly() end end,
})

-- ================= Player: Teleport =================
local TeleGroup = Tabs.Player:AddRightGroupbox("Teleport")
local savedCFrame = nil

TeleGroup:AddButton({
    Text = "Save Position",
    Func = function()
        local hrp = getRoot()
        if hrp then savedCFrame = hrp.CFrame; Library:Notify("Position saved", 2) end
    end,
})
TeleGroup:AddButton({
    Text = "Load Position",
    Func = function()
        local hrp = getRoot()
        if hrp and savedCFrame then hrp.CFrame = savedCFrame; Library:Notify("Teleported to saved", 2)
        else Library:Notify("No saved position", 2) end
    end,
})

local selectedTPPlayer = nil
TeleGroup:AddDropdown("TPPlayer", {
    Text = "TP Target Player", SpecialType = "Player", ExcludeLocalPlayer = true,
    Callback = function(v) selectedTPPlayer = v end,
})
TeleGroup:AddButton({
    Text = "TP to Player",
    Func = function()
        if not selectedTPPlayer then Library:Notify("No target", 2); return end
        local targetName = typeof(selectedTPPlayer) == "string" and selectedTPPlayer or selectedTPPlayer.Name
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Name == targetName and p.Character then
                local tHrp = p.Character:FindFirstChild("HumanoidRootPart")
                local myHrp = getRoot()
                if tHrp and myHrp then myHrp.CFrame = tHrp.CFrame * CFrame.new(0, 0, 3); Library:Notify("TP to " .. targetName, 2) end
                return
            end
        end
    end,
})

-- ================= Target: Kick Target =================
local KickTargetGroup = Tabs.Target:AddLeftGroupbox("Kick Target (Fling)")
local selectedKickTarget = nil
local kickTargetEnabled = false
local kickTargetThread = nil
local KICK_INTERVAL = 0.4

KickTargetGroup:AddDropdown("KickTargetPlayer", {
    Text = "Target Player", SpecialType = "Player", ExcludeLocalPlayer = true,
    Callback = function(v) selectedKickTarget = v end,
})

local function getKickTargetChar()
    local targetName = nil
    if typeof(selectedKickTarget) == "string" then targetName = selectedKickTarget
    elseif selectedKickTarget and selectedKickTarget.Name then targetName = selectedKickTarget.Name end
    if not targetName then return nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Name == targetName and p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health > 0 then return p.Character, hrp end
        end
    end
    return nil
end

local function doKickTargetOnce()
    local targetChar, targetRoot = getKickTargetChar()
    if not targetChar then return false end
    local myChar = getChar()
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return false end
    local originalCFrame = myRoot.CFrame
    myRoot.CFrame = targetRoot.CFrame * CFrame.new(0, 0, -1)
    task.wait(0.05)
    local rDetector = myChar:FindFirstChild("RightDetector", true)
    local rWeld = myChar:FindFirstChild("RightWeld", true)
    if CreateGrabLine then
        for _ = 1, 10 do
            pcall(function() 
                if rDetector and rWeld then CreateGrabLine:FireServer(rDetector, targetRoot, rWeld) 
                else CreateGrabLine:FireServer(targetRoot) end
            end)
            task.wait()
        end
    end
    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bv.Velocity = Vector3.new(math.random(-500, 500), 3000, math.random(-500, 500))
    bv.Parent = targetRoot
    task.delay(0.5, function() if bv then bv:Destroy() end end)
    if DestroyGrabLine then pcall(function() DestroyGrabLine:FireServer() end) end
    myRoot.CFrame = originalCFrame
    myRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
    return true
end

local function stopKickTarget()
    kickTargetEnabled = false
    if kickTargetThread then task.cancel(kickTargetThread); kickTargetThread = nil end
end

local function startKickTarget()
    stopKickTarget()
    kickTargetEnabled = true
    kickTargetThread = task.spawn(function()
        while kickTargetEnabled do
            pcall(doKickTargetOnce)
            task.wait(KICK_INTERVAL)
        end
    end)
end

KickTargetGroup:AddSlider("KickTargetInterval", {
    Text = "Kick Interval", Default = 4, Min = 2, Max = 20, Rounding = 1, Suffix = "0ms",
    Callback = function(v) KICK_INTERVAL = v / 10 end,
})
KickTargetGroup:AddButton({ Text = "Kick Once", Func = function() doKickTargetOnce() end })
KickTargetGroup:AddToggle("KickTargetEnabled", {
    Text = "Kick Target (Loop)", Default = false,
    Callback = function(v) if v then startKickTarget() else stopKickTarget() end end,
})

-- ================= Target: Blobman Kick =================
local BlobKickGroup = Tabs.Target:AddLeftGroupbox("Blobman Kick")
local selectedBlobTarget = nil
local blobKickEnabled = false
local blobKickThread = nil
local BLOB_INTERVAL = 0.8

BlobKickGroup:AddDropdown("BlobTargetPlayer", {
    Text = "Target Player", SpecialType = "Player", ExcludeLocalPlayer = true,
    Callback = function(v) selectedBlobTarget = v end,
})

local function getBlobTargetRoot()
    local targetName = nil
    if typeof(selectedBlobTarget) == "string" then targetName = selectedBlobTarget
    elseif selectedBlobTarget and selectedBlobTarget.Name then targetName = selectedBlobTarget.Name end
    if targetName then
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Name == targetName and p ~= LocalPlayer then
                local char = p.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then return hrp end
            end
        end
    end
    return nil
end

local function doBlobmanKickOnce()
    local char = getChar()
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or not hum.SeatPart or hum.SeatPart.Parent.Name ~= "CreatureBlobman" then 
        Library:Notify("BlobKick: not sitting on blobman", 2); return false 
    end
    local blob = hum.SeatPart.Parent
    local targetRoot = getBlobTargetRoot()
    if not targetRoot then Library:Notify("BlobKick: no target", 2); return false end
    local grabScript = blob:FindFirstChild("BlobmanSeatAndOwnerScript")
    local rightDetector = blob:FindFirstChild("RightDetector")
    local rightWeld = rightDetector and rightDetector:FindFirstChild("RightWeld")
    if not (grabScript and rightDetector and rightWeld) then 
        Library:Notify("BlobKick: missing remotes", 2); return false 
    end
    for _, part in ipairs(targetRoot.Parent:GetChildren()) do
        if part:IsA("BasePart") then
            pcall(function()
                grabScript.CreatureGrab:FireServer(rightDetector, part, rightWeld)
                task.wait()
                grabScript.CreatureRelease:FireServer(rightWeld, part)
                part.AssemblyLinearVelocity = Vector3.new(0, 999999, 0)
                grabScript.CreatureDrop:FireServer(rightWeld, part)
            end)
        end
    end
    Library:Notify("BlobKick: executed", 1)
    return true
end

local function stopBlobmanKick()
    blobKickEnabled = false
    if blobKickThread then task.cancel(blobKickThread); blobKickThread = nil end
end

local function startBlobmanKick()
    stopBlobmanKick()
    blobKickEnabled = true
    blobKickThread = task.spawn(function()
        while blobKickEnabled do
            pcall(doBlobmanKickOnce)
            task.wait(BLOB_INTERVAL)
        end
    end)
end

BlobKickGroup:AddSlider("BlobKickInterval", {
    Text = "Blob Kick Interval", Default = 8, Min = 3, Max = 20, Rounding = 1, Suffix = "0ms",
    Callback = function(v) BLOB_INTERVAL = v / 10 end,
})
BlobKickGroup:AddButton({ Text = "Kick Once", Func = function() doBlobmanKickOnce() end })
BlobKickGroup:AddToggle("BlobKickEnabled", {
    Text = "Blobman Kick (Loop)", Default = false,
    Callback = function(v) if v then startBlobmanKick() else stopBlobmanKick() end end,
})

-- ================= Target: Auto Sit Blobman =================
local AutoSitGroup = Tabs.Target:AddLeftGroupbox("Auto Sit Blobman")
local autoSitEnabled = false
local autoSitThread = nil

local function findMyBlobman()
    local char = getChar()
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    if hum.SeatPart and hum.SeatPart.Parent and hum.SeatPart.Parent.Name == "CreatureBlobman" then
        return hum.SeatPart.Parent
    end
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local blob = backpack and backpack:FindFirstChild("CreatureBlobman")
    if blob then return blob end
    local spawned = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
    if spawned and spawned:FindFirstChild("CreatureBlobman") then return spawned.CreatureBlobman end
    local plots = Workspace:FindFirstChild("PlotItems")
    if plots and plots:FindFirstChild("PlayersInPlots") then
        local myPlot = plots.PlayersInPlots:FindFirstChild(LocalPlayer.Name)
        if myPlot and myPlot:FindFirstChild("CreatureBlobman") then return myPlot.CreatureBlobman end
    end
    return nil
end

local function spawnBlobmanFromToys()
    local char = getChar()
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    local mt = ReplicatedStorage:FindFirstChild("MenuToys")
    if mt and mt:FindFirstChild("SpawnToyRemoteFunction") then
        pcall(function()
            mt.SpawnToyRemoteFunction:InvokeServer("CreatureBlobman", char.HumanoidRootPart.CFrame * CFrame.new(0, 0, -2), Vector3.new(0, 0, 0))
        end)
    end
end

local function stopAutoSit()
    autoSitEnabled = false
    if autoSitThread then task.cancel(autoSitThread); autoSitThread = nil end
end

local function startAutoSit()
    stopAutoSit()
    autoSitEnabled = true
    autoSitThread = task.spawn(function()
        local spawnedYet = false
        while autoSitEnabled do
            task.wait(0.1)
            local char = getChar()
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and not hum.SeatPart then
                local blob = findMyBlobman()
                if not blob and not spawnedYet then
                    spawnBlobmanFromToys()
                    spawnedYet = true
                end
                if blob then
                    local seat = blob:FindFirstChildWhichIsA("VehicleSeat", true)
                    if seat and not seat.Occupant then pcall(function() seat:Sit(hum) end) end
                end
            end
        end
    end)
end

AutoSitGroup:AddToggle("AutoSitBlobman", {
    Text = "Auto Sit Blobman", Default = false,
    Callback = function(v) if v then startAutoSit() else stopAutoSit() end end,
})

-- ================= Target: Actions =================
local TargetActionsGroup = Tabs.Target:AddRightGroupbox("Target Actions")
local selectedActionTarget = nil

TargetActionsGroup:AddDropdown("ActionTargetPlayer", {
    Text = "Target Player", SpecialType = "Player", ExcludeLocalPlayer = true,
    Callback = function(v) selectedActionTarget = v end,
})

local function getActionTargetChar()
    if not selectedActionTarget then return nil end
    local targetName = typeof(selectedActionTarget) == "string" and selectedActionTarget or selectedActionTarget.Name
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Name == targetName and p ~= LocalPlayer and p.Character then
            return p.Character, p.Character:FindFirstChild("HumanoidRootPart")
        end
    end
    return nil
end

TargetActionsGroup:AddButton({
    Text = "Bring Target",
    Func = function()
        local tChar, tRoot = getActionTargetChar()
        local myRoot = getRoot()
        if tChar and tRoot and myRoot then
            tRoot.CFrame = myRoot.CFrame * CFrame.new(0, 0, -3)
            Library:Notify("Brought " .. tChar.Name, 2)
        end
    end,
})
TargetActionsGroup:AddButton({
    Text = "Void Target",
    Func = function()
        local tChar, tRoot = getActionTargetChar()
        if tChar and tRoot then tRoot.CFrame = CFrame.new(0, -500, 0); Library:Notify("Voided " .. tChar.Name, 2) end
    end,
})
TargetActionsGroup:AddButton({
    Text = "Kill Target",
    Func = function()
        local tChar, tRoot = getActionTargetChar()
        if tChar then
            local hum = tChar:FindFirstChildOfClass("Humanoid")
            if hum then hum.Health = 0; Library:Notify("Killed " .. tChar.Name, 2) end
        end
    end,
})

-- ================= Combat: Kill Aura =================
local CombatGroup = Tabs.Combat:AddLeftGroupbox("Combat")
local killAuraEnabled = false
local killAuraThread = nil
local auraRadius = 20

local function doKillAuraTick()
    local myHrp = getRoot()
    if not myHrp then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local tHrp = p.Character:FindFirstChild("HumanoidRootPart")
            if tHrp and (tHrp.Position - myHrp.Position).Magnitude <= auraRadius then
                local bv = Instance.new("BodyVelocity")
                bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                bv.Velocity = Vector3.new(math.random(-2000, 2000), 3000, math.random(-2000, 2000))
                bv.Parent = tHrp
                task.delay(0.4, function() bv:Destroy() end)
            end
        end
    end
end

local function stopKillAura()
    killAuraEnabled = false
    if killAuraThread then task.cancel(killAuraThread); killAuraThread = nil end
end

local function startKillAura()
    stopKillAura()
    killAuraEnabled = true
    killAuraThread = task.spawn(function()
        while killAuraEnabled do
            pcall(doKillAuraTick)
            task.wait(0.2)
        end
    end)
end

CombatGroup:AddSlider("AuraRadius", {
    Text = "Aura Radius", Default = 20, Min = 5, Max = 60, Rounding = 0,
    Callback = function(v) auraRadius = v end,
})
CombatGroup:AddToggle("KillAura", {
    Text = "Kill Aura (fling nearby)", Default = false,
    Callback = function(v) if v then startKillAura() else stopKillAura() end end,
})

-- ================= Combat: Auto Grab =================
local autoGrabEnabled = false
local autoGrabThread = nil

local function doAutoGrabTick()
    local myHrp = getRoot()
    if not myHrp or not CreateGrabLine then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local tHrp = p.Character:FindFirstChild("HumanoidRootPart")
            if tHrp and (tHrp.Position - myHrp.Position).Magnitude <= auraRadius then
                pcall(function() CreateGrabLine:FireServer(tHrp) end)
            end
        end
    end
end

local function stopAutoGrab()
    autoGrabEnabled = false
    if autoGrabThread then task.cancel(autoGrabThread); autoGrabThread = nil end
end

local function startAutoGrab()
    stopAutoGrab()
    autoGrabEnabled = true
    autoGrabThread = task.spawn(function()
        while autoGrabEnabled do
            pcall(doAutoGrabTick)
            task.wait(0.1)
        end
    end)
end

CombatGroup:AddToggle("AutoGrab", {
    Text = "Auto Grab (spam grab)", Default = false,
    Callback = function(v) if v then startAutoGrab() else stopAutoGrab() end end,
})

-- ================= Combat: Super Strength =================
local superStrengthEnabled = false
local superStrengthValue = 100
local superStrengthThread = nil

CombatGroup:AddSlider("SuperStrengthValue", {
    Text = "Super Strength", Default = 100, Min = 10, Max = 1000, Rounding = 0,
    Callback = function(v) superStrengthValue = v end,
})
CombatGroup:AddToggle("SuperStrength", {
    Text = "Super Strength", Default = false,
    Callback = function(v)
        superStrengthEnabled = v
        if v then
            if superStrengthThread then task.cancel(superStrengthThread) end
            superStrengthThread = task.spawn(function()
                while superStrengthEnabled do
                    local char = getChar()
                    if char then
                        for _, val in ipairs(char:GetDescendants()) do
                            if val:IsA("NumberValue") and val.Name:lower():find("strength") then
                                val.Value = superStrengthValue
                            end
                        end
                    end
                    task.wait(0.2)
                end
            end)
        else
            if superStrengthThread then task.cancel(superStrengthThread); superStrengthThread = nil end
        end
    end,
})

-- ================= Combat: Grab Modifiers =================
local GrabModGroup = Tabs.Combat:AddRightGroupbox("Grab Modifiers")
local grabModEnabled = false
local grabModThread = nil
local grabModType = "Freeze"
local grabModRange = 20

GrabModGroup:AddDropdown("GrabModType", {
    Text = "Grab Modifier", Values = { "Freeze", "Spin", "Supersonic", "Sky", "Noclip", "Chaos", "Kill" }, Default = 1,
    Callback = function(v) grabModType = v end,
})
GrabModGroup:AddSlider("GrabModRange", {
    Text = "Range", Default = 20, Min = 5, Max = 60, Rounding = 0,
    Callback = function(v) grabModRange = v end,
})

local function applyGrabMod(targetRoot)
    if grabModType == "Freeze" then
        local bv = Instance.new("BodyVelocity")
        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        bv.Velocity = Vector3.new(0, 0, 0)
        bv.Parent = targetRoot
        task.delay(0.5, function() bv:Destroy() end)
    elseif grabModType == "Spin" then
        local bav = Instance.new("BodyAngularVelocity")
        bav.AngularVelocity = Vector3.new(0, 10000, 0)
        bav.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
        bav.Parent = targetRoot
        task.delay(0.5, function() bav:Destroy() end)
    elseif grabModType == "Supersonic" then
        local bv = Instance.new("BodyVelocity")
        bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bv.Velocity = Vector3.new(0, 5000, 0)
        bv.Parent = targetRoot
        task.delay(0.5, function() bv:Destroy() end)
    elseif grabModType == "Sky" then
        local bv = Instance.new("BodyVelocity")
        bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bv.Velocity = Vector3.new(0, 10000, 0)
        bv.Parent = targetRoot
        task.delay(0.5, function() bv:Destroy() end)
    elseif grabModType == "Noclip" then
        for _, part in ipairs(targetRoot.Parent:GetChildren()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    elseif grabModType == "Chaos" then
        local bv = Instance.new("BodyVelocity")
        bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bv.Velocity = Vector3.new(math.random(-5000, 5000), math.random(-5000, 5000), math.random(-5000, 5000))
        bv.Parent = targetRoot
        task.delay(0.5, function() bv:Destroy() end)
    elseif grabModType == "Kill" then
        local hum = targetRoot.Parent:FindFirstChildOfClass("Humanoid")
        if hum then hum.Health = 0 end
    end
end

local function doGrabModTick()
    local myHrp = getRoot()
    if not myHrp then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local tHrp = p.Character:FindFirstChild("HumanoidRootPart")
            if tHrp and (tHrp.Position - myHrp.Position).Magnitude <= grabModRange then
                applyGrabMod(tHrp)
            end
        end
    end
end

local function stopGrabMod()
    grabModEnabled = false
    if grabModThread then task.cancel(grabModThread); grabModThread = nil end
end

local function startGrabMod()
    stopGrabMod()
    grabModEnabled = true
    grabModThread = task.spawn(function()
        while grabModEnabled do
            pcall(doGrabModTick)
            task.wait(0.3)
        end
    end)
end

GrabModGroup:AddToggle("GrabModEnabled", {
    Text = "Enable Grab Modifier", Default = false,
    Callback = function(v) if v then startGrabMod() else stopGrabMod() end end,
})

-- ================= Auras: Kill Aura / Kick Aura / Void Aura =================
local AurasGroup = Tabs.Auras:AddLeftGroupbox("Auras")
local auraMode = "Kill"
local auraEnabled = false
local auraThread = nil
local auraRadius2 = 30

AurasGroup:AddDropdown("AuraMode", {
    Text = "Aura Mode", Values = { "Kill", "Fling", "Void", "Telekinesis" }, Default = 1,
    Callback = function(v) auraMode = v end,
})
AurasGroup:AddSlider("AuraRadius2", {
    Text = "Aura Radius", Default = 30, Min = 5, Max = 100, Rounding = 0,
    Callback = function(v) auraRadius2 = v end,
})

local function doAuraTick()
    local myRoot = getRoot()
    if not myRoot then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local tRoot = p.Character:FindFirstChild("HumanoidRootPart")
            if tRoot and (tRoot.Position - myRoot.Position).Magnitude <= auraRadius2 then
                if auraMode == "Kill" then
                    local hum = p.Character:FindFirstChildOfClass("Humanoid")
                    if hum then hum.Health = 0 end
                elseif auraMode == "Fling" then
                    local bv = Instance.new("BodyVelocity")
                    bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
                    bv.Velocity = Vector3.new(math.random(-3000, 3000), 3000, math.random(-3000, 3000))
                    bv.Parent = tRoot
                    task.delay(0.3, function() bv:Destroy() end)
                elseif auraMode == "Void" then
                    tRoot.CFrame = CFrame.new(0, -1000, 0)
                elseif auraMode == "Telekinesis" then
                    tRoot.CFrame = myRoot.CFrame * CFrame.new(0, 5, -5)
                end
            end
        end
    end
end

local function stopAura()
    auraEnabled = false
    if auraThread then task.cancel(auraThread); auraThread = nil end
end

local function startAura()
    stopAura()
    auraEnabled = true
    auraThread = task.spawn(function()
        while auraEnabled do
            pcall(doAuraTick)
            task.wait(0.15)
        end
    end)
end

AurasGroup:AddToggle("AuraEnabled", {
    Text = "Aura Enabled", Default = false,
    Callback = function(v) if v then startAura() else stopAura() end end,
})

-- ================= Defense: Protection =================
local DefenseGroup = Tabs.Defense:AddLeftGroupbox("Protection")
local antiGrabEnabled = false
local antiGrabConn = nil
local antiRagdollEnabled = false
local antiRagdollConn = nil
local antiVoidEnabled = false
local antiVoidConn = nil
local antiExplosionEnabled = false
local explosionConn = nil

local function getStruggle()
    local ce = ReplicatedStorage:FindFirstChild("CharacterEvents")
    return ce and ce:FindFirstChild("Struggle")
end

local function stopAntiGrab()
    if antiGrabConn then antiGrabConn:Disconnect(); antiGrabConn = nil end
end

local function startAntiGrab()
    stopAntiGrab()
    antiGrabConn = RunService.RenderStepped:Connect(function()
        local char = getChar()
        if not char then return end
        local isHeld = LocalPlayer:FindFirstChild("IsHeld")
        if not isHeld or not isHeld.Value then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.AssemblyLinearVelocity = Vector3.new()
            hrp.AssemblyAngularVelocity = Vector3.new()
        end
        local ev = getStruggle()
        if ev then pcall(function() ev:FireServer(LocalPlayer) end) end
    end)
end

DefenseGroup:AddToggle("AntiGrab", {
    Text = "Anti-Grab", Default = false,
    Callback = function(v) antiGrabEnabled = v; if v then startAntiGrab() else stopAntiGrab() end end,
})

local function stopAntiRagdoll()
    if antiRagdollConn then antiRagdollConn:Disconnect(); antiRagdollConn = nil end
end

local function startAntiRagdoll()
    stopAntiRagdoll()
    local hum = getHum()
    if not hum then return end
    antiRagdollConn = hum.StateChanged:Connect(function(_, new)
        if new == Enum.HumanoidStateType.Ragdoll or new == Enum.HumanoidStateType.FallingDown
            or new == Enum.HumanoidStateType.PlatformStanding then
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end)
end

DefenseGroup:AddToggle("AntiRagdoll", {
    Text = "Anti-Ragdoll", Default = false,
    Callback = function(v) antiRagdollEnabled = v; if v then startAntiRagdoll() else stopAntiRagdoll() end end,
})

local function stopAntiVoid()
    if antiVoidConn then antiVoidConn:Disconnect(); antiVoidConn = nil end
end

local function startAntiVoid()
    stopAntiVoid()
    local lastSafe = Vector3.new(0, 10, 0)
    antiVoidConn = RunService.Heartbeat:Connect(function()
        local char = getChar()
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        if hrp.Position.Y > -20 then lastSafe = hrp.Position
        elseif hrp.Position.Y < -50 then
            hrp.CFrame = CFrame.new(lastSafe + Vector3.new(0, 5, 0))
            hrp.AssemblyLinearVelocity = Vector3.new()
        end
    end)
end

DefenseGroup:AddToggle("AntiVoid", {
    Text = "Anti-Void", Default = false,
    Callback = function(v) antiVoidEnabled = v; if v then startAntiVoid() else stopAntiVoid() end end,
})

local function stopAntiExplosion()
    if explosionConn then explosionConn:Disconnect(); explosionConn = nil end
end

local function startAntiExplosion()
    stopAntiExplosion()
    explosionConn = Workspace.DescendantAdded:Connect(function(v)
        if v:IsA("Explosion") then v.BlastPressure = 0; v.BlastRadius = 0 end
    end)
end

DefenseGroup:AddToggle("AntiExplosion", {
    Text = "Anti-Explosion", Default = false,
    Callback = function(v) antiExplosionEnabled = v; if v then startAntiExplosion() else stopAntiExplosion() end end,
})

-- ================= Defense: Anti-Kick (Kunai) =================
local AntiKickGroup = Tabs.Defense:AddLeftGroupbox("Anti-Kick (Kunai)")
local antiKickEnabled = false
local currentKunai = nil
local kunaiWeld = nil
local kunaiThread = nil
local KUNAI_OFFSET = CFrame.new(0, 0.2, -0.2) * CFrame.Angles(math.rad(-90), 0, 0)

local function destroyKunai()
    if kunaiWeld then pcall(function() kunaiWeld:Destroy() end); kunaiWeld = nil end
    if currentKunai then pcall(function() currentKunai:Destroy() end); currentKunai = nil end
end

local function attachKunai()
    destroyKunai()
    local char = getChar()
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local ok = pcall(function()
        ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer(
            "NinjaKunai", hrp.CFrame * KUNAI_OFFSET, Vector3.new(90, 90, 0))
    end)
    if not ok then return end
    task.wait(0.1)
    local folder = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
    if not folder then return end
    currentKunai = folder:FindFirstChild("NinjaKunai")
    if not currentKunai then return end
    local kunaiPart = currentKunai:IsA("BasePart") and currentKunai or currentKunai.PrimaryPart or currentKunai:FindFirstChildWhichIsA("BasePart")
    if not kunaiPart then return end
    for _, part in ipairs(currentKunai:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
            part.CanTouch = false
            part.CanQuery = false
            part.Massless = true
            part.Anchored = false
        end
    end
    kunaiWeld = Instance.new("WeldConstraint")
    kunaiWeld.Part0 = hrp
    kunaiWeld.Part1 = kunaiPart
    kunaiWeld.Parent = kunaiPart
    pcall(function() kunaiPart.CFrame = hrp.CFrame * KUNAI_OFFSET end)
end

local function stopAntiKick()
    antiKickEnabled = false
    if kunaiThread then task.cancel(kunaiThread); kunaiThread = nil end
    destroyKunai()
end

local function startAntiKick()
    stopAntiKick()
    antiKickEnabled = true
    attachKunai()
    kunaiThread = task.spawn(function()
        while antiKickEnabled do
            task.wait(0.1)
            local char = getChar()
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then continue end
            if not currentKunai or not currentKunai.Parent or not kunaiWeld or not kunaiWeld.Parent then
                attachKunai()
            end
        end
    end)
end

AntiKickGroup:AddToggle("AntiKick", {
    Text = "Anti-Kick (Kunai, hidden)", Default = false,
    Callback = function(v) if v then startAntiKick() else stopAntiKick() end end,
})

-- ================= Defense: Void Platform =================
local VoidPlatformGroup = Tabs.Defense:AddLeftGroupbox("Void Platform")
local voidEnabled = false
local voidPart = nil
local voidMonitorThread = nil
local VOID_POS = Vector3.new(0, 5000, 0)
local VOID_SIZE = Vector3.new(100, 2, 100)

local function spawnVoidPlatform()
    if voidPart then voidPart:Destroy() end
    voidPart = Instance.new("Part")
    voidPart.Name = "DARK_VoidPlatform"
    voidPart.Anchored = true
    voidPart.CanCollide = true
    voidPart.Size = VOID_SIZE
    voidPart.Position = VOID_POS
    voidPart.BrickColor = BrickColor.new("Really black")
    voidPart.Material = Enum.Material.Neon
    voidPart.Transparency = 0.3
    voidPart.Parent = Workspace
end

local function stopVoid()
    voidEnabled = false
    if voidMonitorThread then task.cancel(voidMonitorThread); voidMonitorThread = nil end
    if voidPart then voidPart:Destroy(); voidPart = nil end
end

local function startVoid()
    stopVoid()
    voidEnabled = true
    spawnVoidPlatform()
    voidMonitorThread = task.spawn(function()
        while voidEnabled do
            task.wait(0.5)
            if voidEnabled and (not voidPart or not voidPart.Parent) then
                voidPart = nil
                spawnVoidPlatform()
            end
        end
    end)
end

VoidPlatformGroup:AddButton({
    Text = "TP to Platform",
    Func = function()
        if not voidPart or not voidPart.Parent then spawnVoidPlatform() end
        local hrp = getRoot()
        if hrp and voidPart then hrp.CFrame = voidPart.CFrame + Vector3.new(0, voidPart.Size.Y / 2 + 5, 0) end
    end,
})
VoidPlatformGroup:AddToggle("VoidPlatform", {
    Text = "Void Platform (high up)", Default = false,
    Callback = function(v) if v then startVoid() else stopVoid() end end,
})

-- ================= Defense: Anti-Lag =================
local AntiLagGroup = Tabs.Defense:AddLeftGroupbox("Anti-Lag")
local antiLagEnabled = false
local antiLagConn = nil
local savedLighting = {}
local disabledEffects = {}

local function stopAntiLag()
    antiLagEnabled = false
    if antiLagConn then antiLagConn:Disconnect(); antiLagConn = nil end
    for _, obj in ipairs(disabledEffects) do
        pcall(function() if obj and obj.Parent then obj.Enabled = true end end)
    end
    disabledEffects = {}
    if savedLighting.GlobalShadows ~= nil then Lighting.GlobalShadows = savedLighting.GlobalShadows end
    if savedLighting.FogEnd ~= nil then Lighting.FogEnd = savedLighting.FogEnd end
end

local function startAntiLag()
    stopAntiLag()
    antiLagEnabled = true
    savedLighting.GlobalShadows = Lighting.GlobalShadows
    savedLighting.FogEnd = Lighting.FogEnd
    Lighting.GlobalShadows = false
    Lighting.FogEnd = 100000
    local function disable(obj)
        if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
            or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
            obj.Enabled = false
            table.insert(disabledEffects, obj)
        end
    end
    antiLagConn = Workspace.DescendantAdded:Connect(function(obj) if antiLagEnabled then disable(obj) end end)
    for _, obj in ipairs(Workspace:GetDescendants()) do disable(obj) end
end

AntiLagGroup:AddToggle("AntiLag", {
    Text = "Anti-Lag (disable VFX)", Default = false,
    Callback = function(v) if v then startAntiLag() else stopAntiLag() end end,
})

-- ================= Defense: Loop TP =================
local LoopTPGroup = Tabs.Defense:AddRightGroupbox("Loop TP")
local loopTPEnabled = false
local loopTPThread = nil
local loopTPInterval = 0.25
local loopTPPositions = {}

local function buildLoopPositions()
    loopTPPositions = {}
    local count = 0
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if count >= 30 then break end
        if obj:IsA("BasePart") and obj.Anchored
            and not (getChar() and obj:IsDescendantOf(getChar())) then
            table.insert(loopTPPositions, CFrame.new(obj.Position + Vector3.new(math.random(-20, 20), 10, math.random(-20, 20))))
            count += 1
        end
    end
    if #loopTPPositions == 0 then loopTPPositions = { CFrame.new(0, 50, 0) } end
end

local function stopLoopTP()
    loopTPEnabled = false
    if loopTPThread then task.cancel(loopTPThread); loopTPThread = nil end
end

local function startLoopTP()
    stopLoopTP()
    buildLoopPositions()
    loopTPEnabled = true
    loopTPThread = task.spawn(function()
        local idx = 1
        while loopTPEnabled do
            local hrp = getRoot()
            if hrp and #loopTPPositions > 0 then
                hrp.CFrame = loopTPPositions[idx]
                idx = idx % #loopTPPositions + 1
            end
            task.wait(loopTPInterval)
        end
    end)
end

LoopTPGroup:AddSlider("LoopTPInterval", {
    Text = "TP Interval", Default = 3, Min = 1, Max = 20, Rounding = 1, Suffix = "0ms",
    Callback = function(v) loopTPInterval = v / 10 end,
})
LoopTPGroup:AddButton({ Text = "Rebuild Positions", Func = buildLoopPositions })
LoopTPGroup:AddToggle("LoopTPEnabled", {
    Text = "Loop TP", Default = false,
    Callback = function(v) if v then startLoopTP() else stopLoopTP() end end,
})

-- ================= Visual: ESP =================
local VisualGroup = Tabs.Visual:AddLeftGroupbox("ESP")
local ESP_NAME = "DARK_ESP"
local espEnabled = false
local espR, espG, espB = 255, 0, 0
local espFill = 0.7

local function currentColor() return Color3.fromRGB(espR, espG, espB) end

local function addESP(player)
    if not espEnabled or player == LocalPlayer then return end
    local char = player.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    if char:FindFirstChild(ESP_NAME) then return end
    local h = Instance.new("Highlight")
    h.Name = ESP_NAME
    h.Adornee = char
    h.FillColor = currentColor()
    h.FillTransparency = espFill
    h.OutlineColor = Color3.fromRGB(255, 255, 255)
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = char
end

local function removeESP(player)
    local char = player.Character
    if not char then return end
    local h = char:FindFirstChild(ESP_NAME)
    if h then h:Destroy() end
end

local function refreshESP()
    for _, p in ipairs(Players:GetPlayers()) do
        if espEnabled then addESP(p) else removeESP(p) end
    end
end

local function updateESPColor()
    for _, p in ipairs(Players:GetPlayers()) do
        local char = p.Character
        if char then
            local h = char:FindFirstChild(ESP_NAME)
            if h then h.FillColor = currentColor() end
        end
    end
end

local function watchPlayer(player)
    if player == LocalPlayer then return end
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        if espEnabled then addESP(player) end
    end)
    if espEnabled then addESP(player) end
end

for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(removeESP)

VisualGroup:AddToggle("ESP", {
    Text = "ESP", Default = false,
    Callback = function(v) espEnabled = v; refreshESP() end,
})
VisualGroup:AddSlider("ESPColorR", { Text = "ESP Color R", Default = 255, Min = 0, Max = 255, Rounding = 0,
    Callback = function(v) espR = v; updateESPColor() end })
VisualGroup:AddSlider("ESPColorG", { Text = "ESP Color G", Default = 0, Min = 0, Max = 255, Rounding = 0,
    Callback = function(v) espG = v; updateESPColor() end })
VisualGroup:AddSlider("ESPColorB", { Text = "ESP Color B", Default = 0, Min = 0, Max = 255, Rounding = 0,
    Callback = function(v) espB = v; updateESPColor() end })
VisualGroup:AddSlider("ESPFillTransparency", {
    Text = "ESP Fill Transparency", Default = 7, Min = 0, Max = 10, Rounding = 0, Suffix = "/10",
    Callback = function(v)
        espFill = v / 10
        for _, p in ipairs(Players:GetPlayers()) do
            local char = p.Character
            if char then
                local h = char:FindFirstChild(ESP_NAME)
                if h then h.FillTransparency = espFill end
            end
        end
    end,
})

-- ================= Visual: FOV =================
local FOVGroup = Tabs.Visual:AddRightGroupbox("Camera")
local fovEnabled = false
local fovValue = 70
local fovConn = nil

local function stopFOV()
    if fovConn then fovConn:Disconnect(); fovConn = nil end
    local cam = Workspace.CurrentCamera
    if cam then cam.FieldOfView = 70 end
end

local function startFOV()
    stopFOV()
    fovConn = RunService.RenderStepped:Connect(function()
        local cam = Workspace.CurrentCamera
        if cam and cam.FieldOfView ~= fovValue then cam.FieldOfView = fovValue end
    end)
end

FOVGroup:AddToggle("FOVEnabled", {
    Text = "FOV", Default = false,
    Callback = function(v) fovEnabled = v; if v then startFOV() else stopFOV() end end,
})
FOVGroup:AddSlider("FOVValue", {
    Text = "FOV Value", Default = 70, Min = 30, Max = 120, Rounding = 0,
    Callback = function(v) fovValue = v end,
})

-- ================= Visual: Skybox =================
local SkyGroup = Tabs.Visual:AddRightGroupbox("Skybox")
local skyEnabled = false
local customSky = nil

local function stopSky()
    skyEnabled = false
    if customSky then customSky:Destroy(); customSky = nil end
end

local function startSky()
    stopSky()
    skyEnabled = true
    customSky = Instance.new("Sky")
    customSky.Name = "DARK_Sky"
    local id = "rbxassetid://122664635502092"
    customSky.SkyboxBk = id
    customSky.SkyboxDn = id
    customSky.SkyboxFt = id
    customSky.SkyboxLf = id
    customSky.SkyboxRt = id
    customSky.SkyboxUp = id
    customSky.Parent = Lighting
end

SkyGroup:AddToggle("CustomSky", {
    Text = "Custom Skybox", Default = false,
    Callback = function(v) if v then startSky() else stopSky() end end,
})

-- ================= Visual: Snow Particles =================
local SnowGroup = Tabs.Visual:AddRightGroupbox("Snow")
local snowEnabled = false
local snowPart = nil
local snowEmitter = nil
local snowSize = 1

local function stopSnow()
    snowEnabled = false
    if snowPart then snowPart:Destroy(); snowPart = nil end
    snowEmitter = nil
end

local function startSnow()
    stopSnow()
    snowEnabled = true
    snowPart = Instance.new("Part")
    snowPart.Name = "DARK_SnowEmitter"
    snowPart.Anchored = true
    snowPart.CanCollide = false
    snowPart.Transparency = 1
    snowPart.Size = Vector3.new(1, 1, 1)
    snowPart.Position = Vector3.new(0, 200, 0)
    snowPart.Parent = Workspace
    snowEmitter = Instance.new("ParticleEmitter")
    snowEmitter.Rate = 200
    snowEmitter.Lifetime = NumberRange.new(10, 20)
    snowEmitter.Speed = NumberRange.new(5, 15)
    snowEmitter.SpreadAngle = Vector2.new(10, 10)
    snowEmitter.Size = NumberSequence.new(snowSize)
    snowEmitter.Texture = "rbxasset://textures/particles/water_drop.dds"
    snowEmitter.Color = ColorSequence.new(Color3.new(1, 1, 1))
    snowEmitter.Parent = snowPart
end

SnowGroup:AddSlider("SnowSize", {
    Text = "Snowflake Size", Default = 1, Min = 1, Max = 10, Rounding = 1,
    Callback = function(v)
        snowSize = v / 10
        if snowEmitter then snowEmitter.Size = NumberSequence.new(snowSize) end
    end,
})
SnowGroup:AddToggle("SnowEnabled", {
    Text = "Snow Particles", Default = false,
    Callback = function(v) if v then startSnow() else stopSnow() end end,
})

-- ================= Visual: Fullbright =================
local FullbrightGroup = Tabs.Visual:AddRightGroupbox("Lighting")
local fullbrightEnabled = false
local savedLighting2 = {}

local function stopFullbright()
    fullbrightEnabled = false
    if savedLighting2.Brightness ~= nil then Lighting.Brightness = savedLighting2.Brightness end
    if savedLighting2.Ambient ~= nil then Lighting.Ambient = savedLighting2.Ambient end
    if savedLighting2.OutdoorAmbient ~= nil then Lighting.OutdoorAmbient = savedLighting2.OutdoorAmbient end
    if savedLighting2.ClockTime ~= nil then Lighting.ClockTime = savedLighting2.ClockTime end
end

local function startFullbright()
    stopFullbright()
    fullbrightEnabled = true
    savedLighting2.Brightness = Lighting.Brightness
    savedLighting2.Ambient = Lighting.Ambient
    savedLighting2.OutdoorAmbient = Lighting.OutdoorAmbient
    savedLighting2.ClockTime = Lighting.ClockTime
    Lighting.Brightness = 2
    Lighting.Ambient = Color3.fromRGB(255, 255, 255)
    Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
    Lighting.ClockTime = 12
end

FullbrightGroup:AddToggle("Fullbright", {
    Text = "Fullbright", Default = false,
    Callback = function(v) if v then startFullbright() else stopFullbright() end end,
})

-- ================= Visual: Tracer =================
local TracerGroup = Tabs.Visual:AddRightGroupbox("Tracer")
local tracerEnabled = false
local tracerColor = Color3.fromRGB(255, 60, 60)
local tracerConn = nil
local tracerGui = nil
local tracerLines = {}

local function stopTracer()
    tracerEnabled = false
    if tracerConn then tracerConn:Disconnect(); tracerConn = nil end
    for _, line in pairs(tracerLines) do pcall(function() line:Destroy() end) end
    tracerLines = {}
    if tracerGui then tracerGui:Destroy(); tracerGui = nil end
end

local function startTracer()
    stopTracer()
    tracerEnabled = true
    tracerGui = Instance.new("ScreenGui")
    tracerGui.Name = "DARK_Tracer"
    tracerGui.ResetOnSpawn = false
    tracerGui.IgnoreGuiInset = true
    tracerGui.DisplayOrder = 4
    tracerGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    tracerConn = RunService.RenderStepped:Connect(function()
        if not tracerEnabled then return end
        local cam = Workspace.CurrentCamera
        if not cam then return end
        local vpSize = cam.ViewportSize
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local head = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
                if head then
                    local line = tracerLines[p]
                    if not line then
                        line = Instance.new("Frame")
                        line.BackgroundColor3 = tracerColor
                        line.BorderSizePixel = 0
                        line.AnchorPoint = Vector2.new(0.5, 0)
                        line.ZIndex = 1
                        line.Parent = tracerGui
                        tracerLines[p] = line
                    end
                    local screenPos, onScreen = cam:WorldToViewportPoint(head.Position)
                    if onScreen then
                        local startX, startY = vpSize.X / 2, vpSize.Y
                        local endX, endY = screenPos.X, screenPos.Y
                        local dx, dy = endX - startX, endY - startY
                        local dist = math.sqrt(dx * dx + dy * dy)
                        if dist > 1 then
                            line.Visible = true
                            line.Size = UDim2.new(0, 2, 0, dist)
                            line.Position = UDim2.new(0, (startX + endX) / 2, 0, (startY + endY) / 2)
                            line.AnchorPoint = Vector2.new(0.5, 0.5)
                            line.Rotation = math.deg(math.atan2(dy, dx)) - 90
                        else
                            line.Visible = false
                        end
                    else
                        line.Visible = false
                    end
                end
            end
        end
    end)
end

TracerGroup:AddToggle("TracerEnabled", {
    Text = "Tracer ESP", Default = false,
    Callback = function(v) if v then startTracer() else stopTracer() end end,
})

-- ================= Visual: Item ESP =================
local ItemGroup = Tabs.Visual:AddRightGroupbox("Item ESP")
local itemESPEnabled = false
local itemConn = nil
local ITEM_HIGHLIGHT = "DARK_ITEM_ESP"

local function stopItemESP()
    itemESPEnabled = false
    if itemConn then itemConn:Disconnect(); itemConn = nil end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj.Name == ITEM_HIGHLIGHT then pcall(function() obj:Destroy() end) end
    end
end

local function addItemESP(obj)
    if not itemESPEnabled then return end
    if obj:IsA("BasePart") and obj.Name ~= ITEM_HIGHLIGHT then
        if obj:FindFirstChild(ITEM_HIGHLIGHT) then return end
        local h = Instance.new("Highlight")
        h.Name = ITEM_HIGHLIGHT
        h.Adornee = obj
        h.FillColor = Color3.fromRGB(80, 255, 80)
        h.FillTransparency = 0.7
        h.OutlineColor = Color3.fromRGB(255, 255, 255)
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent = obj
    end
end

local function startItemESP()
    stopItemESP()
    itemESPEnabled = true
    local function scan()
        for _, obj in ipairs(Workspace:GetDescendants()) do addItemESP(obj) end
    end
    scan()
    itemConn = Workspace.DescendantAdded:Connect(function(obj) if itemESPEnabled then addItemESP(obj) end end)
    task.spawn(function()
        while itemESPEnabled do
            task.wait(0.5)
            scan()
        end
    end)
end

ItemGroup:AddToggle("ItemESP", {
    Text = "Item ESP (highlight toys)", Default = false,
    Callback = function(v) if v then startItemESP() else stopItemESP() end end,
})

-- ================= Visual: Shader =================
local ShaderGroup = Tabs.Visual:AddRightGroupbox("Shader")
local shaderEnabled = false
local shaderEffect = nil

local function stopShader()
    shaderEnabled = false
    if shaderEffect then shaderEffect:Destroy(); shaderEffect = nil end
end

local function startShader()
    stopShader()
    shaderEnabled = true
    shaderEffect = Instance.new("ColorCorrectionEffect")
    shaderEffect.Name = "DARK_Shader"
    shaderEffect.Brightness = 0.1
    shaderEffect.Contrast = 0.2
    shaderEffect.Saturation = 0.3
    shaderEffect.Parent = Lighting
end

ShaderGroup:AddToggle("Shader", {
    Text = "Shader (ColorCorrection)", Default = false,
    Callback = function(v) if v then startShader() else stopShader() end end,
})

-- ================= Misc: Gamepass =================
local MiscGroup = Tabs.Misc:AddLeftGroupbox("Gamepass")
local fartherReachEnabled = false

local function stopFartherReach()
    fartherReachEnabled = false
    local flag = LocalPlayer:FindFirstChild("FartherReach")
    if flag then flag:Destroy() end
end

local function startFartherReach()
    stopFartherReach()
    fartherReachEnabled = true
    local GamepassEvents = ReplicatedStorage:FindFirstChild("GamepassEvents")
    local MenuToys = ReplicatedStorage:FindFirstChild("MenuToys")
    if not GamepassEvents or not MenuToys then
        Library:Notify("GamepassEvents or MenuToys missing", 3); fartherReachEnabled = false; return
    end
    local ScriptNotify = GamepassEvents:FindFirstChild("FurtherReachBoughtNotifier")
    local Activator = MenuToys:FindFirstChild("LimitedTimeToyEvent")
    if not ScriptNotify or not Activator then
        Library:Notify("FurtherReach notifiers missing", 3); fartherReachEnabled = false; return
    end
    local flag = Instance.new("BoolValue")
    flag.Name = "FartherReach"
    flag.Value = true
    flag.Parent = LocalPlayer
    ScriptNotify.Parent = ReplicatedFirst
    Activator.Parent = GamepassEvents
    Activator.Name = "FurtherReachBoughtNotifier"
    local char = getChar()
    if char and char:FindFirstChild("GrabbingScript") then
        char.GrabbingScript.Enabled = false
        char.GrabbingScript.Enabled = true
    end
    task.delay(0.1, function()
        if Activator and Activator.Parent then pcall(function() Activator:FireServer() end) end
    end)
end

MiscGroup:AddToggle("FartherReach", {
    Text = "Free Farther Reach", Default = false,
    Callback = function(v) if v then startFartherReach() else stopFartherReach() end end,
})

-- ================= Misc: Utils =================
local UtilsGroup = Tabs.Misc:AddRightGroupbox("Utils")
UtilsGroup:AddButton({
    Text = "Copy Username",
    Func = function()
        if setclipboard then setclipboard(LocalPlayer.Name) end
        Library:Notify("Copied: " .. LocalPlayer.Name, 2)
    end,
})
UtilsGroup:AddButton({
    Text = "Rejoin",
    Func = function()
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end)
    end,
})
UtilsGroup:AddButton({
    Text = "Server Hop",
    Func = function()
        local ok, list = pcall(function()
            return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?limit=50"))
        end)
        if not ok or not list then Library:Notify("Hop failed", 2); return end
        for _, srv in ipairs(list.data or {}) do
            if srv.id ~= game.JobId and srv.playing < srv.maxPlayers then
                pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer) end)
                Library:Notify("Hopping...", 2)
                return
            end
        end
        Library:Notify("No free servers", 2)
    end,
})

-- No Cooldowns
local noCooldownEnabled = false
local noCooldownConn = nil
local function startNoCooldown()
    noCooldownEnabled = true
    noCooldownConn = RunService.Heartbeat:Connect(function()
        local char = getChar()
        if not char then return end
        for _, v in ipairs(char:GetDescendants()) do
            if v:IsA("NumberValue") and (v.Name:lower():find("cool") or v.Name:lower():find("cd")) then
                if v.Value > 0 then v.Value = 0 end
            end
        end
    end)
end
local function stopNoCooldown()
    noCooldownEnabled = false
    if noCooldownConn then noCooldownConn:Disconnect(); noCooldownConn = nil end
end
UtilsGroup:AddToggle("NoCooldown", {
    Text = "No Cooldowns (try)", Default = false,
    Callback = function(v) if v then startNoCooldown() else stopNoCooldown() end end,
})

-- Spectate
local spectateEnabled = false
local spectateConn = nil
local spectateTarget = nil
UtilsGroup:AddDropdown("SpectatePlayer", {
    Text = "Spectate Player", SpecialType = "Player", ExcludeLocalPlayer = true,
    Callback = function(v) spectateTarget = v end,
})
UtilsGroup:AddToggle("SpectateEnabled", {
    Text = "Spectate", Default = false,
    Callback = function(v)
        spectateEnabled = v
        if v then
            if spectateConn then spectateConn:Disconnect() end
            spectateConn = RunService.RenderStepped:Connect(function()
                if not spectateEnabled or not spectateTarget then return end
                local targetName = typeof(spectateTarget) == "string" and spectateTarget or spectateTarget.Name
                for _, p in ipairs(Players:GetPlayers()) do
                    if p.Name == targetName and p.Character then
                        local head = p.Character:FindFirstChild("Head")
                        if head and Workspace.CurrentCamera then
                            Workspace.CurrentCamera.CameraSubject = head
                        end
                        break
                    end
                end
            end)
        else
            if spectateConn then spectateConn:Disconnect(); spectateConn = nil end
            local hum = getHum()
            if hum and Workspace.CurrentCamera then Workspace.CurrentCamera.CameraSubject = hum end
        end
    end,
})

-- ================= Character init =================
local function onChar(char)
    task.wait(0.5)
    local hrp = char:WaitForChild("HumanoidRootPart", 5)
    if hrp then
        local fp = hrp:FindFirstChild("FirePlayerPart")
        if fp then fp:Destroy() end
    end
    if antiGrabEnabled then startAntiGrab() end
    if antiRagdollEnabled then startAntiRagdoll() end
    if antiVoidEnabled then startAntiVoid() end
    if antiExplosionEnabled then startAntiExplosion() end
    if antiKickEnabled then startAntiKick() end
    if walkSpeedEnabled then startWalkSpeed() end
    if jpEnabled then startJumpPower() end
    if fovEnabled then startFOV() end
    if noclipEnabled then startNoclip() end
end

if LocalPlayer.Character then onChar(LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(onChar)

-- ================= Settings =================
ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:SetIgnoreIndexes({
    "AntiGrab", "AntiRagdoll", "AntiVoid", "AntiExplosion", "AntiKick",
    "ESP", "WalkSpeedEnabled", "JumpPowerEnabled", "FOVEnabled", "AntiLag",
    "KickTargetEnabled", "BlobKickEnabled", "AutoSitBlobman",
    "LoopTPEnabled", "VoidPlatform", "FartherReach", "CustomSky", "SnowEnabled",
    "InfiniteJump", "Noclip", "KillAura", "AutoGrab", "Fullbright", "TracerEnabled",
    "ItemESP", "SpectateEnabled", "NoCooldown",
})
SaveManager:SetFolder("DARKHub")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)

local SettingsGroup = Tabs.Settings:AddLeftGroupbox("Menu")

SettingsGroup:AddButton({
    Text = "Unload",
    Func = function()
        stopAntiGrab(); stopAntiRagdoll(); stopAntiVoid(); stopAntiExplosion(); stopAntiKick()
        stopKickTarget(); stopBlobmanKick(); stopAutoSit()
        stopKillAura(); stopAutoGrab(); stopWalkSpeed(); stopJumpPower(); stopInfJump(); stopNoclip()
        stopFOV(); stopAntiLag(); stopLoopTP(); stopVoid(); stopFartherReach(); stopSky(); stopSnow()
        stopFullbright(); stopTracer(); stopItemESP(); stopNoCooldown()
        if spectateConn then spectateConn:Disconnect(); spectateConn = nil end
        if decorConn then decorConn:Disconnect(); decorConn = nil end
        if decorGui then decorGui:Destroy(); decorGui = nil end
        Library:Unload()
    end,
})

local function disableAll()
    antiGrabEnabled = false; antiRagdollEnabled = false; antiVoidEnabled = false
    antiExplosionEnabled = false; antiKickEnabled = false
    kickTargetEnabled = false; blobKickEnabled = false; autoSitEnabled = false
    killAuraEnabled = false; autoGrabEnabled = false; superStrengthEnabled = false
    grabModEnabled = false; auraEnabled = false
    walkSpeedEnabled = false; jpEnabled = false; espEnabled = false; fovEnabled = false
    antiLagEnabled = false; loopTPEnabled = false; voidEnabled = false; fartherReachEnabled = false
    skyEnabled = false; snowEnabled = false; fullbrightEnabled = false; tracerEnabled = false
    itemESPEnabled = false; noclipEnabled = false; infJumpEnabled = false; noCooldownEnabled = false

    stopAntiGrab(); stopAntiRagdoll(); stopAntiVoid(); stopAntiExplosion(); stopAntiKick()
    stopKickTarget(); stopBlobmanKick(); stopAutoSit()
    stopKillAura(); stopAutoGrab(); stopWalkSpeed(); stopJumpPower(); stopInfJump(); stopNoclip()
    stopFOV(); stopAntiLag(); stopLoopTP(); stopVoid(); stopFartherReach(); stopSky(); stopSnow()
    stopFullbright(); stopTracer(); stopItemESP(); stopNoCooldown()
    for _, p in ipairs(Players:GetPlayers()) do removeESP(p) end

    local opts = Library.Options
    for _, name in ipairs({
        "AntiGrab", "AntiRagdoll", "AntiVoid", "AntiExplosion", "AntiKick", "AntiFling",
        "AntiSlow", "AntiTP", "ESP", "WalkSpeedEnabled", "JumpPowerEnabled", "FOVEnabled",
        "AntiLag", "KickTargetEnabled", "BlobKickEnabled", "AutoSitBlobman", "LoopTPEnabled",
        "VoidPlatform", "FartherReach", "CustomSky", "SnowEnabled", "InfiniteJump", "Noclip",
        "KillAura", "AutoGrab", "Fullbright", "TracerEnabled", "ItemESP", "SpectateEnabled", "NoCooldown",
    }) do
        if opts[name] and opts[name].SetValue then opts[name]:SetValue(false) end
    end
end

SettingsGroup:AddButton({ Text = "Disable All", Func = disableAll })

-- ================= RightShift =================
local menuVisible = true
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        menuVisible = not menuVisible
        Library:Toggle(menuVisible)
    end
end)

-- ================= FPS / Ping overlay =================
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local overlay = Instance.new("ScreenGui")
overlay.Name = "DARK_Overlay"
overlay.ResetOnSpawn = false
overlay.IgnoreGuiInset = false
overlay.DisplayOrder = 5
overlay.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 180, 0, 64)
frame.Position = UDim2.new(0, 8, 0, 56)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
frame.BackgroundTransparency = 0.25
frame.BorderSizePixel = 0
frame.Parent = overlay

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 6)
corner.Parent = frame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(90, 90, 90)
stroke.Thickness = 1
stroke.Transparency = 0.4
stroke.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -12, 0, 20)
title.Position = UDim2.new(0, 6, 0, 4)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "hello!"
title.Parent = frame

local statsLabel = Instance.new("TextLabel")
statsLabel.Size = UDim2.new(1, -12, 0, 34)
statsLabel.Position = UDim2.new(0, 6, 0, 24)
statsLabel.BackgroundTransparency = 1
statsLabel.Font = Enum.Font.Code
statsLabel.TextSize = 12
statsLabel.TextColor3 = Color3.fromRGB(180, 255, 180)
statsLabel.TextXAlignment = Enum.TextXAlignment.Left
statsLabel.TextYAlignment = Enum.TextYAlignment.Top
statsLabel.Text = "fps: -- | ping: --"
statsLabel.Parent = frame

local fpsAccum, fpsFrames = 0, 0
local pingValue = 0

RunService.RenderStepped:Connect(function(dt)
    fpsAccum += dt
    fpsFrames += 1
    if fpsAccum >= 0.5 then
        local fps = math.floor(fpsFrames / fpsAccum)
        local ok, ping = pcall(function()
            return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
        end)
        if ok and ping then pingValue = math.floor(ping) end
        statsLabel.Text = string.format("fps: %d | ping: %d ms", fps, pingValue)
        fpsAccum, fpsFrames = 0, 0
    end
end)

Library:Notify(SCRIPT_NAME .. " " .. SCRIPT_VERSION .. " loaded", 3)
