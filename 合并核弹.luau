local WasUIPro = loadstring(game:HttpGet("https://github.com/WasKKal/WasUI-For-Roblox/raw/refs/heads/main/WasUIPro.lua"))()

local Players = game:GetService("Players")
local replicatedStorage = game:GetService("ReplicatedStorage")
local workspace = game:GetService("Workspace")
local VirtualUser = game:GetService("VirtualUser")
local camera = workspace.CurrentCamera

local TeleportCheck = false
local queueteleport = queue_on_teleport or (syn and syn.queue_on_teleport)

Players.LocalPlayer.OnTeleport:Connect(function(State)
    if not TeleportCheck and queueteleport then
        TeleportCheck = true
        queueteleport("loadstring(game:HttpGet('https://pastefy.app/krz0yxbt/raw'))()")
    end
end)

WasUIPro:SetDefaultTheme("Dark")
WasUIPro:SetLanguage("中文")

local mainWindow = WasUIPro:CreateWindow({
    Title = "TrashHub - 合并一个核弹",
    WelcomeText = "欢迎使用TrashHub",
    MinimizedText = "TrashHub",
    Theme = "Dark",
    RainbowMode = "流动",
    Folder = "TrashHub_核弹",
    FeatureNameColor = {Color3.fromRGB(255, 100, 200), Color3.fromRGB(255, 150, 50)}
})

local autoTab = mainWindow:Tab({ Title = "自动化" })
local autoCategory = autoTab:Category({ Title = "核弹合成", IconName = "zap" })

local autoMergeEnabled = false
local autoMergeCoroutine = nil
local autoLockEnabled = false
local autoLockCoroutine = nil
local autoLaunchEnabled = false
local autoLaunchCoroutine = nil
local selectedTarget = "其他基地"

local lockRemote = replicatedStorage:WaitForChild("NukeRemotes"):WaitForChild("RequestLockBase")
local launchRequestRemote = replicatedStorage:WaitForChild("Packages"):WaitForChild("Remotes"):WaitForChild("Networking"):WaitForChild("RE/Launch/LaunchRequest")
local launchConfirmRemote = replicatedStorage:WaitForChild("Packages"):WaitForChild("Remotes"):WaitForChild("Networking"):WaitForChild("RE/Launch/LaunchConfirm")
local dropRemote = replicatedStorage:WaitForChild("NukeRemotes"):WaitForChild("Drop")
local requestRebirthRemote = replicatedStorage:WaitForChild("NukeRemotes"):WaitForChild("RequestRebirth")

local function getNukeText(nuke)
    local overhead = nuke:FindFirstChild("OverheadNuke")
    if overhead then
        local label = overhead:FindFirstChild("TextLabel")
        if label then
            return label.Text
        end
    end
    return ""
end

local function getNukeCFrame(nuke)
    if nuke:IsA("BasePart") and nuke.CFrame then
        return nuke.CFrame
    end
    for _, descendant in ipairs(nuke:GetDescendants()) do
        if descendant:IsA("BasePart") and string.find(descendant.Name, "RMB") and descendant.CFrame then
            return descendant.CFrame
        end
    end
    return nil
end

local function parseNumber(str)
    local s = str:gsub("%s+", ""):upper()
    local num, suffix = s:match("^(%-?%d+%.?%d*)([A-Z]+)$")
    if num then
        local value = tonumber(num)
        if not value then return nil end
        local multipliers = {
            K = 1e3,        M = 1e6,        B = 1e9,        T = 1e12,
            QD = 1e15,      QN = 1e18,      SX = 1e21,      SP = 1e24,
            OC = 1e27,      NO = 1e30,      DC = 1e33,      UDC = 1e36,
            DDC = 1e39,     TDC = 1e42,     QDD = 1e45,     QND = 1e48,
            SXD = 1e51,     SPD = 1e54,     OCD = 1e57,     NOD = 1e60,
            DCD = 1e63,     UDCD = 1e66,    DDCD = 1e69,    TDCD = 1e72,
        }
        local mult = multipliers[suffix] or 1
        return value * mult
    else
        local plain = s:match("^(%-?%d+%.?%d*)$")
        if plain then
            return tonumber(plain)
        end
    end
    return nil
end

local function getCurrentTextGroups(nukesFolder)
    local groups = {}
    for _, nuke in ipairs(nukesFolder:GetChildren()) do
        local txt = getNukeText(nuke)
        if txt ~= "" then
            local num = parseNumber(txt)
            local key = num or txt
            if not groups[key] then
                groups[key] = {}
            end
            table.insert(groups[key], nuke)
        end
    end
    return groups
end

local function autoMergeLoop()
    local localPlayer = Players.LocalPlayer
    local userId = localPlayer.UserId
    local bases = workspace:WaitForChild("Bases")

    while autoMergeEnabled do
        local character = localPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if not hrp then
            task.wait(1)
            continue
        end

        local myBase = nil
        for _, model in ipairs(bases:GetChildren()) do
            if model:IsA("Model") and model:GetAttribute("OwnerUserId") == userId then
                myBase = model
                break
            end
        end
        if not myBase then
            task.wait(1)
            continue
        end

        local nukesFolder = myBase:FindFirstChild("Nukes")
        if not nukesFolder then
            task.wait(1)
            continue
        end

        local groups = getCurrentTextGroups(nukesFolder)
        for _, nukes in pairs(groups) do
            if not autoMergeEnabled then break end
            if #nukes >= 2 then
                for i = 1, #nukes, 2 do
                    if not autoMergeEnabled then break end
                    if i + 1 > #nukes then break end
                    local nuke1 = nukes[i]
                    local nuke2 = nukes[i + 1]
                    local cf1 = getNukeCFrame(nuke1)
                    local cf2 = getNukeCFrame(nuke2)
                    if cf1 and cf2 and autoMergeEnabled then
                        hrp.CFrame = cf1
                        task.wait(1)
                        if not autoMergeEnabled then break end
                        hrp.CFrame = cf2
                        task.wait(0.3)
                        if not autoMergeEnabled then break end
                        dropRemote:FireServer(hrp.CFrame)
                        task.wait(0.1)
                    end
                end
            end
        end
        task.wait(2)
    end
end

local function autoLockLoop()
    while autoLockEnabled do
        lockRemote:FireServer()
        task.wait(1)
    end
end

local function findMaxNuke(myBase)
    local nukesFolder = myBase:FindFirstChild("Nukes")
    if not nukesFolder then return nil, nil end
    local maxValue = -math.huge
    local maxNuke = nil
    for _, nuke in ipairs(nukesFolder:GetChildren()) do
        local txt = getNukeText(nuke)
        local num = parseNumber(txt)
        if num and num > maxValue then
            local cf = getNukeCFrame(nuke)
            if cf then
                maxValue = num
                maxNuke = nuke
            end
        end
    end
    return maxNuke, maxNuke and getNukeCFrame(maxNuke)
end

local function findOtherBaseLaunchTarget()
    local bases = workspace:WaitForChild("Bases")
    local myUserId = Players.LocalPlayer.UserId
    for _, model in ipairs(bases:GetChildren()) do
        if model:IsA("Model") and model:GetAttribute("OwnerUserId") ~= myUserId then
            local locked = model:FindFirstChild("Locked")
            if locked and locked:IsA("BasePart") then
                if locked.Transparency == 1 then
                    local nukesFolder = model:FindFirstChild("Nukes")
                    if nukesFolder then
                        for _, nuke in ipairs(nukesFolder:GetChildren()) do
                            local cf = getNukeCFrame(nuke)
                            if cf then
                                return cf
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function autoLaunchLoop()
    local localPlayer = Players.LocalPlayer
    local userId = localPlayer.UserId
    local bases = workspace:WaitForChild("Bases")

    while autoLaunchEnabled do
        local character = localPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if not hrp then
            task.wait(5)
            continue
        end

        local myBase = nil
        for _, model in ipairs(bases:GetChildren()) do
            if model:IsA("Model") and model:GetAttribute("OwnerUserId") == userId then
                myBase = model
                break
            end
        end
        if not myBase then
            task.wait(5)
            continue
        end

        local maxNuke, maxCFrame = findMaxNuke(myBase)
        if not maxNuke then
            task.wait(5)
            continue
        end

        hrp.CFrame = maxCFrame
        task.wait(0.5)

        local otherCFrame = findOtherBaseLaunchTarget()
        if not otherCFrame then
            task.wait(5)
            continue
        end

        launchRequestRemote:FireServer()
        task.wait(1)
        launchConfirmRemote:FireServer(otherCFrame.Position)
        task.wait(0.5)

        dropRemote:FireServer(hrp.CFrame)
        task.wait(61)
    end
end

autoCategory:Toggle({
    Title = "自动合成",
    Value = false,
    FeatureName = "AutoMerge",
    Icon = "package",
    ConfigKey = "auto_merge",
    Tooltip = "自动合成你的核弹",
    Callback = function(state)
        if state then
            if autoMergeCoroutine and coroutine.status(autoMergeCoroutine) ~= "dead" then
                return
            end
            autoMergeEnabled = true
            autoMergeCoroutine = task.spawn(autoMergeLoop)
            WasUIPro:Notify({ Title = "自动合成", Content = "已开启", Duration = 1 })
        else
            autoMergeEnabled = false
            if autoMergeCoroutine then
                task.cancel(autoMergeCoroutine)
                autoMergeCoroutine = nil
            end
            WasUIPro:Notify({ Title = "自动合成", Content = "已关闭", Duration = 1 })
        end
    end
})

autoCategory:Toggle({
    Title = "自动锁定",
    Value = false,
    FeatureName = "AutoLock",
    Icon = "lock",
    ConfigKey = "auto_lock",
    Tooltip = "自动锁上你的基地",
    Callback = function(state)
        if state then
            if autoLockCoroutine and coroutine.status(autoLockCoroutine) ~= "dead" then
                return
            end
            autoLockEnabled = true
            autoLockCoroutine = task.spawn(autoLockLoop)
            WasUIPro:Notify({ Title = "自动锁定", Content = "已开启", Duration = 1 })
        else
            autoLockEnabled = false
            if autoLockCoroutine then
                task.cancel(autoLockCoroutine)
                autoLockCoroutine = nil
            end
            WasUIPro:Notify({ Title = "自动锁定", Content = "已关闭", Duration = 1 })
        end
    end
})

autoCategory:Toggle({
    Title = "自动发射核弹",
    Value = false,
    FeatureName = "AutoLaunch",
    Icon = "crosshair",
    ConfigKey = "auto_launch",
    Tooltip = "每61秒发射核弹至其他基地",
    Callback = function(state)
        if state then
            if autoLaunchCoroutine and coroutine.status(autoLaunchCoroutine) ~= "dead" then
                return
            end
            autoLaunchEnabled = true
            autoLaunchCoroutine = task.spawn(autoLaunchLoop)
            WasUIPro:Notify({ Title = "自动发射", Content = "已开启", Duration = 1 })
        else
            autoLaunchEnabled = false
            if autoLaunchCoroutine then
                task.cancel(autoLaunchCoroutine)
                autoLaunchCoroutine = nil
            end
            WasUIPro:Notify({ Title = "自动发射", Content = "已关闭", Duration = 1 })
        end
    end
})

autoCategory:Dropdown({
    Title = "射击目标",
    Values = { "其他基地" },
    Value = "其他基地",
    Multi = false,
    ConfigKey = "launch_target",
    Callback = function(selected)
        selectedTarget = selected
        WasUIPro:Notify({ Title = "射击目标", Content = "已选择: " .. selected, Duration = 1 })
    end
})

local buyTab = mainWindow:Tab({ Title = "购买" })
local buyCategory = buyTab:Category({ Title = "升级购买", IconName = "shopping-cart" })

local autoBuyTierEnabled = false
local autoBuyTierCoroutine = nil
local autoBuyMaxEnabled = false
local autoBuyMaxCoroutine = nil
local autoRebirthEnabled = false
local autoRebirthCoroutine = nil
local purchaseUpgradeRemote = replicatedStorage:WaitForChild("NukeRemotes"):WaitForChild("PurchaseUpgrade")

local function autoBuyTierLoop()
    while autoBuyTierEnabled do
        purchaseUpgradeRemote:FireServer("TIER")
        task.wait(1)
    end
end

local function autoBuyMaxLoop()
    while autoBuyMaxEnabled do
        purchaseUpgradeRemote:FireServer("MAX")
        task.wait(1)
    end
end

local function autoRebirthLoop()
    while autoRebirthEnabled do
        requestRebirthRemote:FireServer()
        task.wait(1)
    end
end

buyCategory:Toggle({
    Title = "自动购买生成等级",
    Value = false,
    FeatureName = "AutoBuyTier",
    Icon = "arrow-up",
    ConfigKey = "auto_buy_tier",
    Tooltip = "每秒购买一次生成等级",
    Callback = function(state)
        if state then
            if autoBuyTierCoroutine and coroutine.status(autoBuyTierCoroutine) ~= "dead" then
                return
            end
            autoBuyTierEnabled = true
            autoBuyTierCoroutine = task.spawn(autoBuyTierLoop)
            WasUIPro:Notify({ Title = "自动购买等级", Content = "已开启", Duration = 1 })
        else
            autoBuyTierEnabled = false
            if autoBuyTierCoroutine then
                task.cancel(autoBuyTierCoroutine)
                autoBuyTierCoroutine = nil
            end
            WasUIPro:Notify({ Title = "自动购买等级", Content = "已关闭", Duration = 1 })
        end
    end
})

buyCategory:Toggle({
    Title = "自动购买最大数量",
    Value = false,
    FeatureName = "AutoBuyMax",
    Icon = "maximize",
    ConfigKey = "auto_buy_max",
    Tooltip = "每秒购买一次最大数量",
    Callback = function(state)
        if state then
            if autoBuyMaxCoroutine and coroutine.status(autoBuyMaxCoroutine) ~= "dead" then
                return
            end
            autoBuyMaxEnabled = true
            autoBuyMaxCoroutine = task.spawn(autoBuyMaxLoop)
            WasUIPro:Notify({ Title = "自动购买最大", Content = "已开启", Duration = 1 })
        else
            autoBuyMaxEnabled = false
            if autoBuyMaxCoroutine then
                task.cancel(autoBuyMaxCoroutine)
                autoBuyMaxCoroutine = nil
            end
            WasUIPro:Notify({ Title = "自动购买最大", Content = "已关闭", Duration = 1 })
        end
    end
})

buyCategory:Toggle({
    Title = "自动重生",
    Value = false,
    FeatureName = "AutoRebirth",
    Icon = "refresh-cw",
    ConfigKey = "auto_rebirth",
    Tooltip = "每秒发送一次重生请求",
    Callback = function(state)
        if state then
            if autoRebirthCoroutine and coroutine.status(autoRebirthCoroutine) ~= "dead" then
                return
            end
            autoRebirthEnabled = true
            autoRebirthCoroutine = task.spawn(autoRebirthLoop)
            WasUIPro:Notify({ Title = "自动重生", Content = "已开启", Duration = 1 })
        else
            autoRebirthEnabled = false
            if autoRebirthCoroutine then
                task.cancel(autoRebirthCoroutine)
                autoRebirthCoroutine = nil
            end
            WasUIPro:Notify({ Title = "自动重生", Content = "已关闭", Duration = 1 })
        end
    end
})

local characterTab = mainWindow:Tab({ Title = "角色" })
local characterCategory = characterTab:Category({ Title = "角色增强", IconName = "user" })

local antiAFKEnabled = false
local antiAFKCoroutine = nil
local speedEnabled = false
local speedCoroutine = nil
local currentSpeed = 20

local function antiAFKLoop()
    while antiAFKEnabled do
        pcall(function()
            VirtualUser:Button2Down(Vector2.new(0,0), camera.CFrame)
            task.wait(1)
            VirtualUser:Button2Up(Vector2.new(0,0), camera.CFrame)
        end)
        for _ = 1, 60 do
            if not antiAFKEnabled then break end
            task.wait(1)
        end
    end
end

local function speedLoop()
    local localPlayer = Players.LocalPlayer
    while speedEnabled do
        local character = localPlayer.Character
        if character then
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                humanoid.WalkSpeed = currentSpeed
            end
        end
        task.wait(0.5)
    end
end

characterCategory:Toggle({
    Title = "反挂机",
    Value = false,
    FeatureName = "AntiAFK",
    Icon = "mouse-pointer",
    ConfigKey = "anti_afk",
    Tooltip = "阻止空闲踢出",
    Callback = function(state)
        if state then
            if antiAFKCoroutine and coroutine.status(antiAFKCoroutine) ~= "dead" then
                return
            end
            antiAFKEnabled = true
            antiAFKCoroutine = task.spawn(antiAFKLoop)
            WasUIPro:Notify({ Title = "反挂机", Content = "已开启", Duration = 1 })
        else
            antiAFKEnabled = false
            if antiAFKCoroutine then
                task.cancel(antiAFKCoroutine)
                antiAFKCoroutine = nil
            end
            WasUIPro:Notify({ Title = "反挂机", Content = "已关闭", Duration = 1 })
        end
    end
})

characterCategory:Toggle({
    Title = "加速",
    Value = false,
    FeatureName = "SpeedHack",
    Icon = "zap",
    ConfigKey = "speed_hack",
    Tooltip = "设置移动速度",
    Callback = function(state)
        if state then
            if speedCoroutine and coroutine.status(speedCoroutine) ~= "dead" then
                return
            end
            speedEnabled = true
            speedCoroutine = task.spawn(speedLoop)
            WasUIPro:Notify({ Title = "加速", Content = "已开启", Duration = 1 })
        else
            speedEnabled = false
            if speedCoroutine then
                task.cancel(speedCoroutine)
                speedCoroutine = nil
            end
            WasUIPro:Notify({ Title = "加速", Content = "已关闭", Duration = 1 })
        end
    end
})

local speedSlider = characterCategory:Slider({
    Title = "速度",
    Min = 20,
    Max = 200,
    Default = 20,
    Ticks = 10,
    ConfigKey = "speed_value",
    Callback = function(value)
        currentSpeed = value
    end
})

WasUIPro:Notify({ Title = "TrashHub", Content = "加载完成", Duration = 4 })