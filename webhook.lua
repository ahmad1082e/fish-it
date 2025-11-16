--[[
    FISH IT KAITUN - WHATSAPP WEBHOOK STATUS
    Game: Fish It (Place ID: 121864768012064)
    
    AUTO LOAD PAKAI:
    loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_USERNAME/YOUR_REPO/main/fishit.lua"))()
    
    FITUR WEBHOOK:
    ✅ Status & Phase
    ✅ Location
    ✅ Uptime
    ✅ Performance (CPU, Memory, Ping)
    ✅ Quest Progress (Treasure Room, Sisyphus)
    ✅ Coins & Level
    ✅ Total Caught, Rod, Bait, Rarest Fish
]]

-- ========== CONFIGURATION ==========
local Config = {
    WhatsAppWebhook = "https://your-webhook-url.com/webhook", -- GANTI INI!
    UpdateInterval = 60, -- Kirim update setiap 60 detik
}

-- ========== SERVICES ==========
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")

local Player = Players.LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()
local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")

-- ========== STATS TRACKING ==========
local KaitunStats = {
    Status = "Initializing",
    Phase = "Starting",
    Location = "Unknown",
    Uptime = 0,
    CPU = 0,
    Memory = 0,
    Ping = 0,
    QuestProgress = {
        TreasureRoom = false,
        RareEpicSisyphus = false,
        MythicSisyphus = false,
        SecretSisyphus = false
    },
    Coins = 0,
    Level = 0,
    TotalCaught = 0,
    CurrentRod = "Unknown",
    CurrentBait = "None",
    RarestFish = "None",
    SessionStartTime = tick()
}

-- ========== FISHING SPOTS ==========
local FishingSpots = {
    ["Fisherman Island"] = Vector3.new(0, 18, 2830),
    ["Coral Reefs"] = Vector3.new(-100, 10, 2700),
    ["Ancient Jungle"] = Vector3.new(1500, 120, -600),
    ["Mount Hallow"] = Vector3.new(1900, 25, 3100),
    ["Kohana"] = Vector3.new(-50, 15, 2850),
    ["Treasure Room"] = Vector3.new(1491, 127, -594),
    ["Sisyphus Statue"] = Vector3.new(1491, 127, -594)
}

-- ========== GET PERFORMANCE STATS ==========
local function UpdatePerformanceStats()
    pcall(function()
        -- CPU (based on FPS)
        local fps = workspace:GetRealPhysicsFPS()
        KaitunStats.CPU = math.floor(math.max(0, math.min(100, 100 - (fps * 1.67))))
        
        -- Memory
        KaitunStats.Memory = math.floor(Stats:GetTotalMemoryUsageMb())
        
        -- Ping
        local pingValue = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
        KaitunStats.Ping = math.floor(pingValue)
        
        -- Uptime
        KaitunStats.Uptime = math.floor((tick() - KaitunStats.SessionStartTime) / 60) -- in minutes
    end)
end

-- ========== GET LOCATION ==========
local function UpdateLocation()
    pcall(function()
        local position = HumanoidRootPart.Position
        local closestLocation = "Unknown"
        local closestDistance = math.huge
        
        for locationName, locationPos in pairs(FishingSpots) do
            local distance = (position - locationPos).Magnitude
            if distance < closestDistance then
                closestDistance = distance
                closestLocation = locationName
            end
        end
        
        KaitunStats.Location = closestLocation
    end)
end

-- ========== GET PLAYER DATA ==========
local function UpdatePlayerData()
    pcall(function()
        -- Get Coins from PlayerGui
        local playerGui = Player:FindFirstChild("PlayerGui")
        if playerGui then
            -- Cari label coins
            for _, gui in pairs(playerGui:GetDescendants()) do
                if gui:IsA("TextLabel") and (gui.Text:find("$") or gui.Text:find("Coins")) then
                    local coins = gui.Text:match("%d+")
                    if coins then
                        KaitunStats.Coins = tonumber(coins) or 0
                    end
                end
                
                -- Cari level
                if gui:IsA("TextLabel") and (gui.Name:lower():find("level") or gui.Text:lower():find("level")) then
                    local level = gui.Text:match("%d+")
                    if level then
                        KaitunStats.Level = tonumber(level) or 0
                    end
                end
            end
        end
        
        -- Get Current Rod
        local equippedTool = Character:FindFirstChildOfClass("Tool")
        if equippedTool then
            KaitunStats.CurrentRod = equippedTool.Name
        end
        
        -- Get Current Bait
        local baitModel = Character:FindFirstChild("!!!FISHING_BAIT_MODEL!!!")
        if baitModel then
            KaitunStats.CurrentBait = "Equipped"
        else
            KaitunStats.CurrentBait = "None"
        end
    end)
end

-- ========== CHECK QUEST PROGRESS ==========
local function UpdateQuestProgress()
    pcall(function()
        local position = HumanoidRootPart.Position
        
        -- Check Treasure Room
        local treasureRoom = Workspace.Zones:FindFirstChild("Treasure Room")
        if treasureRoom then
            local distance = (position - treasureRoom.Position).Magnitude
            if distance < 150 then
                KaitunStats.QuestProgress.TreasureRoom = true
            end
        end
        
        -- Check Sisyphus Statue
        local sisyphusStatue = Workspace.Zones:FindFirstChild("Sisyphus Statue")
        if sisyphusStatue then
            local distance = (position - sisyphusStatue.Position).Magnitude
            if distance < 150 then
                KaitunStats.QuestProgress.RareEpicSisyphus = true
            end
        end
        
        -- Check for rare catches
        if KaitunStats.RarestFish:lower():find("mythic") then
            KaitunStats.QuestProgress.MythicSisyphus = true
        end
        
        if KaitunStats.RarestFish:lower():find("secret") then
            KaitunStats.QuestProgress.SecretSisyphus = true
        end
    end)
end

-- ========== TRACK FISH CAUGHT ==========
local function TrackFishCaught(fishName, rarity)
    KaitunStats.TotalCaught = KaitunStats.TotalCaught + 1
    
    -- Update rarest fish
    local rarityValues = {
        ["Common"] = 1,
        ["Uncommon"] = 2,
        ["Rare"] = 3,
        ["Epic"] = 4,
        ["Legendary"] = 5,
        ["Mythic"] = 6,
        ["Secret"] = 7
    }
    
    local currentRarity = 0
    for rarityName, value in pairs(rarityValues) do
        if KaitunStats.RarestFish:find(rarityName) then
            currentRarity = value
            break
        end
    end
    
    local newRarity = rarityValues[rarity] or 0
    
    if newRarity > currentRarity then
        KaitunStats.RarestFish = rarity .. " - " .. fishName
    end
end

-- ========== SEND WEBHOOK TO WHATSAPP ==========
local function SendWebhook()
    pcall(function()
        -- Update all stats
        UpdatePerformanceStats()
        UpdateLocation()
        UpdatePlayerData()
        UpdateQuestProgress()
        
        -- Build webhook message
        local webhookData = {
            username = "Fish It Kaitun",
            content = string.format([[
🎣 **FISH IT KAITUN STATUS**

**📊 STATUS**
├ Status: %s
├ Phase: %s
├ Location: %s
└ Uptime: %d minutes

**⚙️ PERFORMANCE**
├ CPU: %d%%
├ Memory: %d MB
└ Ping: %d ms

**🎯 QUEST PROGRESS**
├ Treasure Room: %s
├ Rare/Epic Sisyphus: %s
├ Mythic Sisyphus: %s
└ Secret Sisyphus: %s

**💰 EARNINGS**
├ Coins: %s
└ Level: %d

**🎣 FISHING STATS**
├ Total Caught: %d
├ Current Rod: %s
├ Current Bait: %s
└ Rarest Fish: %s

⏰ Updated: %s
]], 
                KaitunStats.Status,
                KaitunStats.Phase,
                KaitunStats.Location,
                KaitunStats.Uptime,
                KaitunStats.CPU,
                KaitunStats.Memory,
                KaitunStats.Ping,
                KaitunStats.QuestProgress.TreasureRoom and "✅" or "❌",
                KaitunStats.QuestProgress.RareEpicSisyphus and "✅" or "❌",
                KaitunStats.QuestProgress.MythicSisyphus and "✅" or "❌",
                KaitunStats.QuestProgress.SecretSisyphus and "✅" or "❌",
                KaitunStats.Coins,
                KaitunStats.Level,
                KaitunStats.TotalCaught,
                KaitunStats.CurrentRod,
                KaitunStats.CurrentBait,
                KaitunStats.RarestFish,
                os.date("%Y-%m-%d %H:%M:%S")
            )
        }
        
        -- Send to webhook using request function
        local jsonData = HttpService:JSONEncode(webhookData)
        
        local success, response = pcall(function()
            return request({
                Url = Config.WhatsAppWebhook,
                Method = "POST",
                Headers = {
                    ["Content-Type"] = "application/json"
                },
                Body = jsonData
            })
        end)
        
        if success then
            print("✅ Webhook sent successfully!")
        else
            warn("❌ Failed to send webhook:", response)
        end
    end)
end

-- ========== SETUP FISHING LISTENERS ==========
local function SetupListeners()
    pcall(function()
        -- Listen for fishing events
        local fishingCompleted = ReplicatedStorage:FindFirstChild("RE/FishingCompleted", true)
        if fishingCompleted then
            fishingCompleted.OnClientEvent:Connect(function(fishData)
                if fishData then
                    local fishName = fishData.name or "Unknown"
                    local rarity = fishData.rarity or "Common"
                    TrackFishCaught(fishName, rarity)
                    
                    print("🎣 Caught:", fishName, "(" .. rarity .. ")")
                    
                    -- Send instant webhook for rare catches
                    if rarity == "Mythic" or rarity == "Secret" or rarity == "Legendary" then
                        SendWebhook()
                    end
                end
            end)
        end
    end)
end

-- ========== MAIN LOOP ==========
local function StartWebhookLoop()
    spawn(function()
        while true do
            wait(Config.UpdateInterval)
            
            KaitunStats.Status = "Running"
            KaitunStats.Phase = "Fishing"
            
            SendWebhook()
            
            print(string.format("📤 Webhook sent | Uptime: %dm | Location: %s | Caught: %d", 
                KaitunStats.Uptime, KaitunStats.Location, KaitunStats.TotalCaught))
        end
    end)
end

-- ========== INITIALIZE ==========
print("\n" .. string.rep("=", 60))
print("🎣 FISH IT KAITUN - WHATSAPP WEBHOOK")
print(string.rep("=", 60))
print("Player:", Player.Name)
print("Webhook URL:", Config.WhatsAppWebhook)
print("Update Interval:", Config.UpdateInterval, "seconds")
print(string.rep("=", 60) .. "\n")

-- Start
wait(2)
SetupListeners()
KaitunStats.Status = "Ready"
KaitunStats.Phase = "Initialized"

-- Send initial webhook
SendWebhook()
print("✅ Initial webhook sent!")

-- Start loop
StartWebhookLoop()
print("✅ Webhook loop started!")
print("📱 Status will be sent to WhatsApp every", Config.UpdateInterval, "seconds")

-- Keep running
while wait(5) do
    -- Update stats every 5 seconds locally
    UpdatePerformanceStats()
    UpdateLocation()
    UpdatePlayerData()
end
