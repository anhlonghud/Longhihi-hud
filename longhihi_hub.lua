--[[ longhihi hud | Tác giả: long cak to | Rayfield | Menu tiếng Việt ]]
local VERSION = "V1.7.7"

local env = (getgenv and getgenv()) or _G
if env.__LonghihiStop then pcall(env.__LonghihiStop) end
local RUN = {on = true}
local conns = {}
local function track(c) table.insert(conns, c) return c end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local VIM = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer
local mouse = LocalPlayer:GetMouse()

local function loadRayfield()
    local urls = {
        "https://sirius.menu/rayfield",
        "https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/main/source.lua",
    }
    for _, u in ipairs(urls) do
        local ok, lib = pcall(function() return loadstring(game:HttpGet(u))() end)
        if ok and lib then return lib end
    end
end
local Rayfield = loadRayfield()
if not Rayfield then
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "longhihi hud", Text = "Không tải được Rayfield (kiểm tra mạng / executor)", Duration = 10})
    end)
    return
end

----------------------------------------------------------------
-- Cài đặt
----------------------------------------------------------------
local S = {
    farm = false, mastery = false, bring = true,
    speed = 250, height = 10,
    longAtk = true, atkRange = 150, quest = true, seaAuto = true,
    weaponKind = "Melee", masteryKind = "Blox Fruit", hpPct = 30,
    aim = false, aimRange = 400, aimMode = "Cả hai",
    aimOverride = nil, curTarget = nil,
    espPlayer = false, espFruit = false, autoFruit = false, water = false,
    run = false, runSpeed = 50, boat = false, boatSpeed = 250,
    fruitSkills = true, skillOn = {Z = true, X = true, C = true},
}
local KIND = {
    ["Cận chiến"] = "Melee", ["Kiếm"] = "Sword",
    ["Súng"] = "Gun", ["Trái ác quỷ"] = "Blox Fruit",
}

----------------------------------------------------------------
-- Hàm tiện ích
----------------------------------------------------------------
local function hrp() local c = LocalPlayer.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = LocalPlayer.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function alive(m)
    local h = m:FindFirstChildOfClass("Humanoid")
    return h and h.Health > 0 and m:FindFirstChild("HumanoidRootPart") and h
end
local function pick(o) return type(o) == "table" and o[1] or o end

track(LocalPlayer.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end))

local currentTween
local function goTo(cf, force)
    if not force and not (S.farm or S.mastery or S.autoFruit) then return end
    local r = hrp(); if not r then return end
    local d = (r.Position - cf.Position).Magnitude
    if d < 60 then
        if currentTween then currentTween:Cancel() currentTween = nil end
        r.CFrame = cf
        return
    end
    if currentTween then currentTween:Cancel() end
    currentTween = TweenService:Create(r, TweenInfo.new(d / S.speed, Enum.EasingStyle.Linear), {CFrame = cf})
    currentTween:Play()
end

local function equip(kind)
    local c, h = LocalPlayer.Character, hum()
    if not c or not h then return end
    local cur = c:FindFirstChildOfClass("Tool")
    if cur and cur.ToolTip == kind then return cur end
    for _, t in ipairs(LocalPlayer.Backpack:GetChildren()) do
        if t:IsA("Tool") and t.ToolTip == kind then h:EquipTool(t) return t end
    end
end

local function click()
    local t = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
    if t then pcall(function() t:Activate() end) end
    VirtualUser:ClickButton1(Vector2.new(900, 500))
end

local function pressKey(key)
    VIM:SendKeyEvent(true, key, false, game)
    task.wait(0.05)
    VIM:SendKeyEvent(false, key, false, game)
end

----------------------------------------------------------------
-- Noclip + giữ lơ lửng khi đang farm / lụm trái
----------------------------------------------------------------
local ccSaved = setmetatable({}, {__mode = "k"})
track(RunService.Stepped:Connect(function()
    local active = S.farm or S.mastery or S.autoFruit
    local c, r = LocalPlayer.Character, hrp()
    if not c or not r then return end
    if active then
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then
                if ccSaved[p] == nil then ccSaved[p] = p.CanCollide end
                p.CanCollide = false
            end
        end
        if not r:FindFirstChild("HubBV") then
            local bv = Instance.new("BodyVelocity")
            bv.Name = "HubBV"; bv.Velocity = Vector3.zero
            bv.MaxForce = Vector3.new(1e5, 1e5, 1e5); bv.Parent = r
        end
    else
        local bv = r:FindFirstChild("HubBV")
        if bv then bv:Destroy() end
    end
end))

----------------------------------------------------------------
-- Tìm quái / spawn
----------------------------------------------------------------
local levelByName = {}
local function mobLevel(m)
    local h = m:FindFirstChildOfClass("Humanoid")
    local n = (h and h.DisplayName ~= "" and h.DisplayName) or m.Name
    return tonumber(n:match("%[Lv%. (%d+)%]"))
end

-- Nhiệm vụ Sea 1: {lv_min, lv_max, tên quest, số quest, tên quái}
local QUESTS = {
    {1, 9, "BanditQuest1", 1, "Bandit"},
    {10, 14, "JungleQuest", 1, "Monkey"},
    {15, 29, "JungleQuest", 2, "Gorilla"},
    {30, 39, "BuggyQuest1", 1, "Pirate"},
    {40, 59, "BuggyQuest1", 2, "Brute"},
    {60, 74, "DesertQuest", 1, "Desert Bandit"},
    {75, 89, "DesertQuest", 2, "Desert Officer"},
    {90, 99, "SnowQuest", 1, "Snow Bandit"},
    {100, 119, "SnowQuest", 2, "Snowman"},
    {120, 149, "MarineQuest2", 1, "Chief Petty Officer"},
    {150, 174, "SkyQuest", 1, "Sky Bandit"},
    {175, 189, "SkyQuest", 2, "Dark Master"},
    {190, 209, "PrisonerQuest", 1, "Prisoner"},
    {210, 249, "PrisonerQuest", 2, "Dangerous Prisoner"},
    {250, 274, "ColosseumQuest", 1, "Toga Warrior"},
    {275, 299, "ColosseumQuest", 2, "Gladiator"},
    {300, 324, "MagmaQuest", 1, "Military Soldier"},
    {325, 374, "MagmaQuest", 2, "Military Spy"},
    {375, 399, "FishmanQuest", 1, "Fishman Warrior"},
    {400, 449, "FishmanQuest", 2, "Fishman Commando"},
    {450, 474, "SkyExp1Quest", 1, "God's Guard"},
    {475, 524, "SkyExp1Quest", 2, "Shanda"},
    {525, 549, "SkyExp2Quest", 1, "Royal Squad"},
    {550, 624, "SkyExp2Quest", 2, "Royal Soldier"},
    {625, 649, "FountainQuest", 1, "Galley Pirate"},
    {650, 699, "FountainQuest", 2, "Galley Captain"},
}
local QUESTS2 = {
    {700, 724, "Area1Quest", 1, "Raider"},
    {725, 774, "Area1Quest", 2, "Mercenary"},
    {775, 799, "Area2Quest", 1, "Swan Pirate"},
    {800, 874, "Area2Quest", 2, "Factory Staff"},
    {875, 899, "MarineQuest3", 1, "Marine Lieutenant"},
    {900, 949, "MarineQuest3", 2, "Marine Captain"},
    {950, 974, "ZombieQuest", 1, "Zombie"},
    {975, 999, "ZombieQuest", 2, "Vampire"},
    {1000, 1049, "SnowMountainQuest", 1, "Snow Trooper"},
    {1050, 1099, "SnowMountainQuest", 2, "Winter Warrior"},
    {1100, 1124, "IceSideQuest", 1, "Lab Subordinate"},
    {1125, 1174, "IceSideQuest", 2, "Horned Warrior"},
    {1175, 1199, "FireSideQuest", 1, "Magma Ninja"},
    {1200, 1249, "FireSideQuest", 2, "Lava Pirate"},
    {1250, 1274, "ShipQuest1", 1, "Ship Deckhand"},
    {1275, 1299, "ShipQuest1", 2, "Ship Engineer"},
    {1300, 1324, "ShipQuest2", 1, "Ship Steward"},
    {1325, 1349, "ShipQuest2", 2, "Ship Officer"},
    {1350, 1374, "FrostQuest", 1, "Arctic Warrior"},
    {1375, 1424, "FrostQuest", 2, "Snow Lurker"},
    {1425, 1449, "ForgottenQuest", 1, "Sea Soldier"},
    {1450, 1499, "ForgottenQuest", 2, "Water Fighter"},
}
local QUESTS3 = {
    {1500, 1524, "PiratePortQuest", 1, "Pirate Millionaire"},
    {1525, 1574, "PiratePortQuest", 2, "Pistol Billionaire"},
    {1575, 1599, "AmazonQuest", 1, "Dragon Crew Warrior"},
    {1600, 1624, "AmazonQuest", 2, "Dragon Crew Archer"},
    {1625, 1649, "AmazonQuest2", 1, "Female Islander"},
    {1650, 1699, "AmazonQuest2", 2, "Giant Islander"},
    {1700, 1724, "MarineTreeIsland", 1, "Marine Commodore"},
    {1725, 1774, "MarineTreeIsland", 2, "Marine Rear Admiral"},
    {1775, 1799, "DeepForestIsland3", 1, "Fishman Raider"},
    {1800, 1824, "DeepForestIsland3", 2, "Fishman Captain"},
    {1825, 1849, "DeepForestIsland", 1, "Forest Pirate"},
    {1850, 1899, "DeepForestIsland", 2, "Mythological Pirate"},
    {1900, 1924, "DeepForestIsland2", 1, "Jungle Pirate"},
    {1925, 1974, "DeepForestIsland2", 2, "Musketeer Pirate"},
    {1975, 1999, "HauntedQuest1", 1, "Reborn Skeleton"},
    {2000, 2024, "HauntedQuest1", 2, "Living Zombie"},
    {2025, 2049, "HauntedQuest2", 1, "Demonic Soul"},
    {2050, 2074, "HauntedQuest2", 2, "Posessed Mummy"},
    {2075, 2099, "NutsIslandQuest", 1, "Peanut Scout"},
    {2100, 2124, "NutsIslandQuest", 2, "Peanut President"},
    {2125, 2149, "IceCreamIslandQuest", 1, "Ice Cream Chef"},
    {2150, 2199, "IceCreamIslandQuest", 2, "Ice Cream Commander"},
    {2200, 2224, "CakeQuest1", 1, "Cookie Crafter"},
    {2225, 2249, "CakeQuest1", 2, "Cake Guard"},
    {2250, 2274, "CakeQuest2", 1, "Baking Staff"},
    {2275, 2299, "CakeQuest2", 2, "Head Baker"},
    {2300, 2324, "ChocQuest1", 1, "Cocoa Warrior"},
    {2325, 2349, "ChocQuest1", 2, "Chocolate Bar Battler"},
    {2350, 2374, "ChocQuest2", 1, "Sweet Thief"},
    {2375, 2399, "ChocQuest2", 2, "Candy Rebel"},
    {2400, 2424, "CandyQuest1", 1, "Candy Pirate"},
    {2425, 2449, "CandyQuest1", 2, "Snow Demon"},
}
local SEA = ({[2753915549] = 1, [4442272183] = 2, [7449423635] = 3})[game.PlaceId] or 0
local function currentQuests()
    if SEA == 2 then return QUESTS2 elseif SEA == 3 then return QUESTS3 end
    return QUESTS
end
local function questFor(lvl)
    for _, q in ipairs(currentQuests()) do
        if lvl >= q[1] and lvl <= q[2] then return q end
    end
end
local function questActive()
    local ok, v = pcall(function() return LocalPlayer.PlayerGui.Main.Quest.Visible end)
    return ok and v
end
local function questText()
    local ok, t = pcall(function() return LocalPlayer.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text end)
    return ok and t or ""
end
local lastQuestTry = 0
local function ensureQuest(q)
    local CommF = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
    CommF = CommF and CommF:FindFirstChild("CommF_")
    if not CommF then return end
    if questActive() then
        if questText():find(q[5], 1, true) then return true end
        pcall(function() CommF:InvokeServer("AbandonQuest") end)
    end
    if tick() - lastQuestTry < 2 then return false end
    lastQuestTry = tick()
    pcall(function() CommF:InvokeServer("StartQuest", q[3], q[4]) end)
    return questActive()
end

local seenPos = {}
local function pickMob(name)
    local folder = workspace:FindFirstChild("Enemies")
    local r = hrp()
    if not folder or not r then return end
    local lvl = LocalPlayer.Data.Level.Value
    local best, bl, bd = nil, -1, math.huge
    for _, m in ipairs(folder:GetChildren()) do
        if alive(m) and not m.Name:find("Boss") then
            local l = mobLevel(m)
            if l then levelByName[m.Name] = l end
            seenPos[m.Name] = m.HumanoidRootPart.Position
            local d = (m.HumanoidRootPart.Position - r.Position).Magnitude
            if name then
                if m.Name == name and d < bd then best, bd = m, d end
            elseif l and l <= lvl then
                if l > bl or (l == bl and d < bd) then best, bl, bd = m, l, d end
            end
        end
    end
    return best
end

local function pickSpawn(name)
    local sp = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("EnemySpawns")
    local r = hrp()
    if not sp or not r then return end
    if name then
        local nb, nd = nil, math.huge
        for _, v in ipairs(sp:GetChildren()) do
            if v:IsA("BasePart") and (v.Name == name or v.Name:lower():find(name:lower(), 1, true)) then
                local d = (v.Position - r.Position).Magnitude
                if d < nd then nb, nd = v, d end
            end
        end
        return nb
    end
    local lvl = LocalPlayer.Data.Level.Value
    local best, bl, bd = nil, -1, math.huge
    for _, s in ipairs(sp:GetChildren()) do
        if s:IsA("BasePart") then
            local l = levelByName[s.Name] or 0
            if l <= lvl then
                local d = (s.Position - r.Position).Magnitude
                if l > bl or (l == bl and d < bd) then best, bl, bd = s, l, d end
            end
        end
    end
    return best
end

local function bringMobs(mob)
    local folder = workspace:FindFirstChild("Enemies")
    local mr = mob.HumanoidRootPart
    pcall(function() sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge) end)
    for _, m in ipairs(folder:GetChildren()) do
        if m.Name == mob.Name and alive(m) and m ~= mob then
            local p = m.HumanoidRootPart
            if (p.Position - mr.Position).Magnitude < 300 then
                p.CFrame = mr.CFrame
                p.CanCollide = false
                m.Humanoid.WalkSpeed = 0
            end
        end
    end
end

----------------------------------------------------------------
-- Auto farm level + thông thạo
----------------------------------------------------------------
-- Đánh xa: gửi đòn đánh tới mọi quái trong tầm, không cần đứng sát
local function longAttack()
    if not S.longAtk then return end
    pcall(function()
        local r, folder = hrp(), workspace:FindFirstChild("Enemies")
        if not r or not folder then return end
        local net = game:GetService("ReplicatedStorage").Modules.Net
        local list = {}
        for _, m in ipairs(folder:GetChildren()) do
            if alive(m) and (m.HumanoidRootPart.Position - r.Position).Magnitude <= S.atkRange then
                table.insert(list, {m, m:FindFirstChild("Head") or m.HumanoidRootPart})
            end
        end
        if #list == 0 then return end
        net["RE/RegisterAttack"]:FireServer(0)
        net["RE/RegisterHit"]:FireServer(list[1][2], list)
    end)
end

-- Farm bằng trái: đánh thường (nếu trái có, như Băng / Ánh sáng) + tung chiêu đã chọn
local skillOrder = {"Z", "X", "C", "V", "F"}
local fruitIdx = 0
local function fruitSkill()
    local list = {}
    for _, k in ipairs(skillOrder) do
        if S.skillOn[k] then table.insert(list, Enum.KeyCode[k]) end
    end
    if #list == 0 then return end
    fruitIdx = fruitIdx % #list + 1
    pressKey(list[fruitIdx])
end

local function attackNow()
    equip(S.weaponKind); click()
    if S.weaponKind == "Blox Fruit" and S.fruitSkills then fruitSkill() end
    longAttack()
end

local skillKeys = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V, Enum.KeyCode.F}
local keyIdx = 0

local origWS
do
    local h0 = hum()
    if h0 and h0.WalkSpeed >= 10 then origWS = h0.WalkSpeed end
end

-- Trả nhân vật về trạng thái bình thường khi tắt farm
local function cleanup()
    if currentTween then currentTween:Cancel() currentTween = nil end
    S.aimOverride = nil
    local c, h, r = LocalPlayer.Character, hum(), hrp()
    if c then
        for _, p in ipairs(c:GetDescendants()) do
            if p.Name == "HubBV" then p:Destroy() end
        end
    end
    for part, v in pairs(ccSaved) do
        if part.Parent then part.CanCollide = v end
    end
    table.clear(ccSaved)
    if r then
        r.Anchored = false
        r.AssemblyLinearVelocity = Vector3.zero
    end
    if h then
        h.PlatformStand = false
        h.Sit = false
        h.AutoRotate = true
        if h.WalkSpeed < (origWS or 16) then h.WalkSpeed = origWS or 16 end
        pcall(function() h:ChangeState(Enum.HumanoidStateType.Running) end)
    end
    for _, k in ipairs(skillKeys) do
        pcall(function() VIM:SendKeyEvent(false, k, false, game) end)
    end
end

local function stopFarm()
    cleanup()
    task.delay(0.6, function()
        if not (S.farm or S.mastery or S.autoFruit) then cleanup() end
    end)
end

-- Tự động qua Sea 2 / Sea 3
local ICE_ADMIRAL_CF = CFrame.new(1266, 26, -1399)
local DON_SWAN_CF = CFrame.new(2288, 15, 863)
local lastSeaTry = 0

local function fightBoss(name, cf)
    local folder = workspace:FindFirstChild("Enemies")
    local b = folder and folder:FindFirstChild(name)
    if b and alive(b) then
        local br = b.HumanoidRootPart
        S.aimOverride = br
        goTo(CFrame.new(br.Position + Vector3.new(0, S.height, 0), br.Position))
        attackNow()
    else
        S.aimOverride = nil
        goTo(cf * CFrame.new(0, 30, 0))
    end
end

local function seaStep()
    if not S.seaAuto then return false end
    local lvl = LocalPlayer.Data.Level.Value
    local boss, cf
    if SEA == 1 and lvl >= 700 then
        boss, cf = "Ice Admiral", ICE_ADMIRAL_CF
    elseif SEA == 2 and lvl >= 1500 then
        boss, cf = "Don Swan", DON_SWAN_CF
    else
        return false
    end
    local rs = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
    local rem = rs and rs:FindFirstChild("CommF_")
    if rem and tick() - lastSeaTry > 5 then
        lastSeaTry = tick()
        pcall(function()
            if SEA == 1 then
                rem:InvokeServer("DressrosaQuestProgress", "Detective")
                rem:InvokeServer("TravelDressrosa")
            else
                rem:InvokeServer("ZQuestProgress", "Check")
                rem:InvokeServer("ZQuestProgress", "Begin")
                rem:InvokeServer("TravelZou")
            end
        end)
    end
    fightBoss(boss, cf)
    return true
end

local function farmStep()
    local r, h = hrp(), hum()
    if not r or not h or h.Health <= 0 then return end
    if h.WalkSpeed >= 10 and not origWS then origWS = h.WalkSpeed end
    if S.farm and seaStep() then return end
    local q = S.quest and questFor(LocalPlayer.Data.Level.Value)
    if q then ensureQuest(q) end
    if not (S.farm or S.mastery) then return end
    local mob = pickMob(q and q[5])
    -- chưa biết quái của quest ở đâu thì tạm đánh quái khác, không bay lung tung
    if not mob and q and not seenPos[q[5]] and not pickSpawn(q[5]) then
        mob = pickMob()
    end
    if not mob then
        S.aimOverride = nil
        -- giữ cố định một điểm đến, không đổi qua lại giữa các đảo
        local key = q and q[5] or ""
        if not S.dest or tick() > S.destUntil or S.destFor ~= key then
            local pos
            if q then
                local sp = pickSpawn(q[5])
                pos = (sp and sp.Position) or seenPos[q[5]]
            else
                local sp = pickSpawn()
                pos = sp and sp.Position
            end
            S.dest, S.destUntil, S.destFor = pos, tick() + 20, key
        end
        if S.dest then goTo(CFrame.new(S.dest + Vector3.new(0, 30, 0))) end
        return
    end
    S.dest = nil
    local mr = mob.HumanoidRootPart
    S.aimOverride = mr
    if S.bring then bringMobs(mob) end
    goTo(CFrame.new(mr.Position + Vector3.new(0, S.height, 0), mr.Position))

    if S.mastery then
        local mh = mob.Humanoid
        local pct = mh.Health / mh.MaxHealth * 100
        if pct > S.hpPct then
            attackNow()
        else
            local t = equip(S.masteryKind)
            if S.masteryKind == "Gun" then
                click()
            elseif t then
                keyIdx = keyIdx % #skillKeys + 1
                pressKey(skillKeys[keyIdx])
            end
        end
    else
        attackNow()
    end
end

task.spawn(function()
    while RUN.on and task.wait(0.1) do
        if S.farm or S.mastery then
            pcall(farmStep)
        elseif S.aimOverride then
            S.aimOverride = nil
        end
    end
end)

----------------------------------------------------------------
-- Aim bot (silent aim: đổi vị trí chuột khi tung chiêu)
----------------------------------------------------------------
local function findAim()
    local r = hrp(); if not r then return end
    local best, bd = nil, S.aimRange
    if S.aimMode ~= "Quái" then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and alive(p.Character) then
                local d = (p.Character.HumanoidRootPart.Position - r.Position).Magnitude
                if d < bd then best, bd = p.Character.HumanoidRootPart, d end
            end
        end
    end
    if S.aimMode ~= "Người chơi" and workspace:FindFirstChild("Enemies") then
        for _, m in ipairs(workspace.Enemies:GetChildren()) do
            if alive(m) then
                local d = (m.HumanoidRootPart.Position - r.Position).Magnitude
                if d < bd then best, bd = m.HumanoidRootPart, d end
            end
        end
    end
    return best
end

task.spawn(function()
    while RUN.on and task.wait(0.1) do
        S.curTarget = S.aim and findAim() or nil
    end
end)

local hookInstalled = false
local function ensureHook()
  if hookInstalled then return end
  hookInstalled = true
  if hookmetamethod and newcclosure and checkcaller then
  pcall(function()
    local old
    old = hookmetamethod(game, "__index", newcclosure(function(self, key)
        if RUN.on and self == mouse and not checkcaller() and (key == "Hit" or key == "Target") then
            local t = S.aimOverride or S.curTarget
            if t and t.Parent then
                if key == "Hit" then return t.CFrame end
                return t
            end
        end
        return old(self, key)
    end))
  end)
  end
end

----------------------------------------------------------------
-- ESP
----------------------------------------------------------------
local function tag(part, id, text, color)
    local g = part:FindFirstChild(id)
    if not g then
        g = Instance.new("BillboardGui")
        g.Name = id; g.AlwaysOnTop = true
        g.Size = UDim2.new(0, 150, 0, 28)
        g.StudsOffset = Vector3.new(0, 3, 0)
        g.Adornee = part; g.Parent = part
        local t = Instance.new("TextLabel", g)
        t.Name = "T"; t.BackgroundTransparency = 1
        t.Size = UDim2.fromScale(1, 1); t.TextScaled = true
        t.Font = Enum.Font.GothamBold; t.TextStrokeTransparency = 0
    end
    g.T.Text = text; g.T.TextColor3 = color
end
local function untag(part, id)
    local g = part and part:FindFirstChild(id)
    if g then g:Destroy() end
end

task.spawn(function()
    while RUN.on and task.wait(0.5) do
        pcall(function()
            local r = hrp()
            for _, p in ipairs(Players:GetPlayers()) do
                local root = p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if root then
                    if S.espPlayer then
                        local d = r and math.floor((root.Position - r.Position).Magnitude) or 0
                        tag(root, "HubESP_P", p.Name .. " [" .. d .. "m]", Color3.fromRGB(255, 80, 80))
                    else
                        untag(root, "HubESP_P")
                    end
                end
            end
            for _, v in ipairs(workspace:GetChildren()) do
                if v:IsA("Tool") and v.Name:find("Fruit") and v:FindFirstChild("Handle") then
                    if S.espFruit then
                        local d = r and math.floor((v.Handle.Position - r.Position).Magnitude) or 0
                        tag(v.Handle, "HubESP_F", v.Name .. " [" .. d .. "m]", Color3.fromRGB(255, 220, 60))
                    else
                        untag(v.Handle, "HubESP_F")
                    end
                end
            end
        end)
    end
end)

----------------------------------------------------------------
-- Auto lụm trái
----------------------------------------------------------------
task.spawn(function()
    while RUN.on and task.wait(0.3) do
        if S.autoFruit then
            pcall(function()
                local r = hrp(); if not r then return end
                for _, v in ipairs(workspace:GetChildren()) do
                    if v:IsA("Tool") and v.Name:find("Fruit") and v:FindFirstChild("Handle") then
                        goTo(v.Handle.CFrame)
                        if firetouchinterest then
                            firetouchinterest(r, v.Handle, 0)
                            firetouchinterest(r, v.Handle, 1)
                        end
                        break
                    end
                end
            end)
        end
    end
end)

----------------------------------------------------------------
-- Đi trên mặt nước
----------------------------------------------------------------
local origWater
local function setWater(on)
    local map = workspace:FindFirstChild("Map")
    local plane = map and map:FindFirstChild("WaterBase-Plane")
    if not plane then return end
    if on then
        origWater = origWater or plane.Size
        plane.Size = Vector3.new(1000, 112, 1000)
    elseif origWater then
        plane.Size = origWater
    end
end

----------------------------------------------------------------
-- Dịch chuyển đảo
----------------------------------------------------------------
local function islandNames()
    local names = {}
    local loc = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("Locations")
    if loc then
        for _, v in ipairs(loc:GetChildren()) do table.insert(names, v.Name) end
    end
    table.sort(names)
    return names
end
local selectedIsland

----------------------------------------------------------------
-- Giao diện Rayfield
----------------------------------------------------------------
----------------------------------------------------------------
-- Hiệu năng: tối giản hiệu ứng chiêu thức + giảm đồ họa
----------------------------------------------------------------
----------------------------------------------------------------
-- Chạy nhanh + tăng tốc thuyền
----------------------------------------------------------------
-- Chạy nhanh: tự đẩy nhân vật theo hướng đang đi (không phụ thuộc WalkSpeed,
-- vì game hay đặt lại WalkSpeed nên chỉnh WalkSpeed thường không có tác dụng)
track(RunService.Heartbeat:Connect(function(dt)
    if not S.run then return end
    if S.farm or S.mastery or S.autoFruit then return end
    local h, r = hum(), hrp()
    if not h or not r or h.SeatPart then return end
    local md = h.MoveDirection
    if md.Magnitude > 0 then
        r.CFrame = r.CFrame + md * (S.runSpeed * dt)
    end
end))

-- Tăng tốc thuyền: chỉnh tốc độ tối đa của ghế lái thuyền đang ngồi
local boatSaved = setmetatable({}, {__mode = "k"})
task.spawn(function()
    while RUN.on and task.wait(0.5) do
        pcall(function()
            local h = hum()
            local seat = h and h.SeatPart
            if S.boat then
                if seat and seat:IsA("VehicleSeat") then
                    if boatSaved[seat] == nil then boatSaved[seat] = seat.MaxSpeed end
                    seat.MaxSpeed = S.boatSpeed
                end
            else
                for st, old in pairs(boatSaved) do
                    if st.Parent then st.MaxSpeed = old end
                end
                table.clear(boatSaved)
            end
        end)
    end
end)

local Lighting = game:GetService("Lighting")
local perfSaved = setmetatable({}, {__mode = "k"})
local perfConn

local function dim(inst)
    if perfSaved[inst] then return end
    if inst:IsA("ParticleEmitter") then
        local e, l = inst.Enabled, inst.Lifetime
        perfSaved[inst] = function() inst.Enabled = e inst.Lifetime = l end
        inst.Enabled = false
        inst.Lifetime = NumberRange.new(0, 0)
    elseif inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire")
        or inst:IsA("Smoke") or inst:IsA("Sparkles") then
        local e = inst.Enabled
        perfSaved[inst] = function() inst.Enabled = e end
        inst.Enabled = false
    elseif inst:IsA("Explosion") then
        local v = inst.Visible
        perfSaved[inst] = function() inst.Visible = v end
        inst.Visible = false
    end
end

local function setFx(on)
    if on then
        if perfConn then return end
        perfConn = workspace.DescendantAdded:Connect(function(i) pcall(dim, i) end)
        task.spawn(function()
            local n = 0
            for _, i in ipairs(workspace:GetDescendants()) do
                if not perfConn then break end
                pcall(dim, i)
                n = n + 1
                if n % 400 == 0 then task.wait() end
            end
        end)
    else
        if perfConn then perfConn:Disconnect() perfConn = nil end
        for inst, fn in pairs(perfSaved) do
            if inst.Parent then pcall(fn) end
        end
        table.clear(perfSaved)
    end
end

local gfxSaved
local function setGfx(on)
    if on then
        if gfxSaved then return end
        gfxSaved = {shadows = Lighting.GlobalShadows, fx = {}}
        pcall(function() gfxSaved.quality = settings().Rendering.QualityLevel end)
        Lighting.GlobalShadows = false
        for _, v in ipairs(Lighting:GetChildren()) do
            if v:IsA("PostEffect") then
                table.insert(gfxSaved.fx, {v, v.Enabled})
                v.Enabled = false
            end
        end
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    elseif gfxSaved then
        Lighting.GlobalShadows = gfxSaved.shadows
        for _, f in ipairs(gfxSaved.fx) do
            if f[1].Parent then f[1].Enabled = f[2] end
        end
        if gfxSaved.quality then
            pcall(function() settings().Rendering.QualityLevel = gfxSaved.quality end)
        end
        gfxSaved = nil
    end
end

-- Tắt hoàn toàn script (dùng khi chạy lại bản mới hoặc bấm nút gỡ)
env.__LonghihiStop = function()
    RUN.on = false
    S.farm, S.mastery, S.autoFruit, S.aim = false, false, false, false
    S.run, S.boat = false, false
    pcall(cleanup)
    pcall(setFx, false)
    pcall(setGfx, false)
    pcall(setWater, false)
    for st, old in pairs(boatSaved) do
        if st.Parent then pcall(function() st.MaxSpeed = old end) end
    end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() Rayfield:Destroy() end)
end

local Window = Rayfield:CreateWindow({
    Name = "longhihi hud " .. VERSION,
    LoadingTitle = "longhihi hud",
    LoadingSubtitle = "Tác giả: long cak to | " .. VERSION,
    ConfigurationSaving = {Enabled = false},
    KeySystem = false,
})

-- Tab Auto Farm
local Farm = Window:CreateTab("Auto Farm", 4483362458)
Farm:CreateToggle({Name = "Auto farm level", CurrentValue = false, Callback = function(v)
    S.farm = v
    if v then S.mastery = false elseif not S.mastery then stopFarm() end
end})
Farm:CreateToggle({Name = "Tự nhận nhiệm vụ", CurrentValue = true, Callback = function(v) S.quest = v end})
Farm:CreateToggle({Name = "Tự động qua Sea 2/3 (khi đủ level)", CurrentValue = true, Callback = function(v) S.seaAuto = v end})
Farm:CreateToggle({Name = "Gom quái lại một chỗ", CurrentValue = true, Callback = function(v) S.bring = v end})
Farm:CreateDropdown({Name = "Vũ khí đánh quái", Options = {"Cận chiến", "Kiếm", "Súng", "Trái ác quỷ"},
    CurrentOption = {"Cận chiến"}, MultipleOptions = false, Callback = function(o)
        S.weaponKind = KIND[pick(o)] or "Melee"
        if S.weaponKind == "Blox Fruit" then ensureHook() end
    end})
Farm:CreateToggle({Name = "Dùng chiêu khi farm bằng trái", CurrentValue = true, Callback = function(v)
    S.fruitSkills = v
    if v then ensureHook() end
end})
Farm:CreateDropdown({Name = "Chiêu của trái khi farm", Options = {"Z", "X", "C", "V", "F"},
    CurrentOption = {"Z", "X", "C"}, MultipleOptions = true, Callback = function(o)
        local on = {}
        for _, k in ipairs(type(o) == "table" and o or {o}) do on[k] = true end
        S.skillOn = on
    end})
Farm:CreateSlider({Name = "Tốc độ bay", Range = {100, 400}, Increment = 10, Suffix = "", CurrentValue = 250,
    Callback = function(v) S.speed = v end})
Farm:CreateSlider({Name = "Độ cao so với quái", Range = {5, 30}, Increment = 1, Suffix = "", CurrentValue = 10,
    Callback = function(v) S.height = v end})

-- Tab Thông thạo
local Mas = Window:CreateTab("Thông thạo", 4483362458)
Mas:CreateToggle({Name = "Auto farm thông thạo", CurrentValue = false, Callback = function(v)
    S.mastery = v
    if v then S.farm = false; ensureHook() elseif not S.farm then stopFarm() end
end})
Mas:CreateDropdown({Name = "Vũ khí cần lên thông thạo", Options = {"Trái ác quỷ", "Kiếm", "Súng"},
    CurrentOption = {"Trái ác quỷ"}, MultipleOptions = false, Callback = function(o)
        S.masteryKind = KIND[pick(o)] or "Blox Fruit"
    end})
Mas:CreateSlider({Name = "Dùng chiêu khi máu quái dưới (%)", Range = {5, 80}, Increment = 5, Suffix = "%", CurrentValue = 30,
    Callback = function(v) S.hpPct = v end})
Mas:CreateLabel("Máu quái cao hơn mức này sẽ đánh bằng vũ khí ở tab Auto Farm")

-- Tab Chiến đấu
local Combat = Window:CreateTab("Chiến đấu", 4483362458)
Combat:CreateToggle({Name = "Aim bot (chiêu tự nhắm mục tiêu)", CurrentValue = false, Callback = function(v) S.aim = v; if v then ensureHook() end end})
Combat:CreateDropdown({Name = "Mục tiêu", Options = {"Người chơi", "Quái", "Cả hai"},
    CurrentOption = {"Cả hai"}, MultipleOptions = false, Callback = function(o) S.aimMode = pick(o) end})
Combat:CreateSlider({Name = "Tầm aim", Range = {50, 1000}, Increment = 10, Suffix = " studs", CurrentValue = 400,
    Callback = function(v) S.aimRange = v end})

Combat:CreateToggle({Name = "Đánh xa (đánh quái từ xa)", CurrentValue = true, Callback = function(v) S.longAtk = v end})
Combat:CreateSlider({Name = "Tầm đánh xa", Range = {30, 300}, Increment = 10, Suffix = " studs", CurrentValue = 150,
    Callback = function(v) S.atkRange = v end})

-- Tab ESP & Dịch chuyển
local Esp = Window:CreateTab("ESP & Dịch chuyển", 4483362458)
Esp:CreateToggle({Name = "ESP người chơi", CurrentValue = false, Callback = function(v) S.espPlayer = v end})
Esp:CreateToggle({Name = "ESP trái ác quỷ", CurrentValue = false, Callback = function(v) S.espFruit = v end})
Esp:CreateToggle({Name = "Auto lụm trái", CurrentValue = false, Callback = function(v)
    S.autoFruit = v
    if not v and not (S.farm or S.mastery) then stopFarm() end
end})
local islandDD = Esp:CreateDropdown({Name = "Chọn đảo", Options = islandNames(), CurrentOption = {},
    MultipleOptions = false, Callback = function(o) selectedIsland = pick(o) end})
Esp:CreateButton({Name = "Dịch chuyển tới đảo", Callback = function()
    local loc = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("Locations")
    local part = loc and selectedIsland and loc:FindFirstChild(selectedIsland)
    if part then
        S.autoFruit = false
        goTo(part.CFrame * CFrame.new(0, 150, 0), true)
    else
        Rayfield:Notify({Title = "Lỗi", Content = "Hãy chọn đảo trước", Duration = 3})
    end
end})
Esp:CreateButton({Name = "Làm mới danh sách đảo", Callback = function()
    if islandDD and islandDD.Refresh then islandDD:Refresh(islandNames()) end
end})

-- Tab Hiệu năng
local Perf = Window:CreateTab("Hiệu năng", 4483362458)
Perf:CreateToggle({Name = "Tối giản chiêu thức (tắt hiệu ứng)", CurrentValue = false, Callback = function(v) setFx(v) end})
Perf:CreateToggle({Name = "Giảm đồ họa (bóng, ánh sáng, chất lượng)", CurrentValue = false, Callback = function(v) setGfx(v) end})
Perf:CreateLabel("Bật lên để giảm lag; tắt đi sẽ trả hiệu ứng về như cũ")

-- Tab Di chuyển
local Move = Window:CreateTab("Di chuyển", 4483362458)
Move:CreateToggle({Name = "Chạy nhanh", CurrentValue = false, Callback = function(v) S.run = v end})
Move:CreateSlider({Name = "Tốc độ chạy thêm", Range = {10, 150}, Increment = 5, Suffix = "", CurrentValue = 50,
    Callback = function(v) S.runSpeed = v end})
Move:CreateToggle({Name = "Tăng tốc thuyền (săn sea biển)", CurrentValue = false, Callback = function(v) S.boat = v end})
Move:CreateSlider({Name = "Tốc độ thuyền", Range = {100, 600}, Increment = 10, Suffix = "", CurrentValue = 250,
    Callback = function(v) S.boatSpeed = v end})
Move:CreateLabel("Ngồi lên ghế lái thuyền rồi bật tăng tốc")

-- Tab Khác
local Misc = Window:CreateTab("Khác", 4483362458)
Misc:CreateLabel("longhihi hud " .. VERSION .. " | Tác giả: long cak to")
Misc:CreateToggle({Name = "Đi trên mặt nước", CurrentValue = false, Callback = function(v)
    S.water = v; setWater(v)
end})
Misc:CreateButton({Name = "Tắt script (gỡ menu)", Callback = function()
    env.__LonghihiStop()
end})
Misc:CreateButton({Name = "Dừng mọi thứ", Callback = function()
    S.farm, S.mastery, S.autoFruit, S.aim = false, false, false, false
    stopFarm()
end})

Rayfield:Notify({Title = "longhihi hud", Content = "Đã tải " .. VERSION .. " | Tác giả: long cak to", Duration = 4})
