local API_URL = "http://lonelyhubsyncc.onrender.com"

local HttpService = game:GetService("HttpService")
local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")

local player   = Players.LocalPlayer
local username = player.Name
local myKey    = nil

local function post(path, body)
    local ok, res = pcall(function()
        return request({
            Url = API_URL .. path,
            Method = "POST",
            Headers = {
                ["Content-Type"] = "application/json"
            },
            Body = HttpService:JSONEncode(body)
        })
    end)
    if not ok then warn("[LonelyHub] POST " .. path .. " lỗi: " .. tostring(res)) return nil end
    local ok2, decoded = pcall(HttpService.JSONDecode, HttpService, res.Body)
    return ok2 and decoded or nil
end

local function get(path)
    local ok, res = pcall(function()
        return request({
            Url = API_URL .. path,
            Method = "GET"
        })
    end)
    if not ok then return nil end
    local ok2, decoded = pcall(HttpService.JSONDecode, HttpService, res.Body)
    return ok2 and decoded or nil
end

print("[LonelyHub] Đang kết nối " .. API_URL .. " ...")
local reg = post("/register", { username = username })
if not reg or not reg.key then
    warn("[LonelyHub] Không kết nối được server! Kiểm tra lại API_URL.")
    return
end
myKey = reg.key

print("╔════════════════════════════════════╗")
print("║     LONELY HUB  —  BLOX FRUIT      ║")
print("╠════════════════════════════════════╣")
print("║  User : " .. username)
print("║  Key  : " .. myKey)
print("║  Web  : " .. API_URL)
print("╚════════════════════════════════════╝")

local Library = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/LongHip12/LonelyLib/refs/heads/main/main.lua"
))()

local DisableAnimation = player.PlayerGui:FindFirstChild("TouchGui") ~= nil

Library:CreateTheme({
    ["Name"]                          = "Lonely",
    ["Border Color"]                  = Color3.fromRGB(231, 76,  60),
    ["Button Background Color"]       = Library:Gradient({
        ["0"]   = { Color = Color3.fromRGB(231, 76,  60),  Transparency = 0 },
        ["60"]  = { Color = Color3.fromRGB(192, 57,  43),  Transparency = 0 },
        ["100"] = { Color = Color3.fromRGB(168, 35,  21),  Transparency = 0 },
    }, { Rotation = 0 }),
    ["Click Effect Color"]            = Color3.fromRGB(230, 230, 230),
    ["Setting Icon Color"]            = Color3.fromRGB(230, 230, 230),
    ["Logo Image"]                    = "rbxassetid://112485471724320",
    ["Search Icon Color"]             = Color3.fromRGB(240, 240, 240),
    ["Search Icon Highlight Color"]   = Color3.fromRGB(231, 76,  60),
    ["GUI Text Color"]                = Color3.fromRGB(235, 235, 230),
    ["Text Color"]                    = Color3.fromRGB(235, 235, 230),
    ["Placeholder Text Color"]        = Color3.fromRGB(170, 170, 160),
    ["Title Text Color"]              = Color3.fromRGB(231, 76,  60),
    ["Background Main Color"]         = Color3.fromRGB(18,  18,  22),
    ["Background 1 Color"]            = Color3.fromRGB(28,  28,  34),
    ["Background 1 Transparency"]     = 0.1,
    ["Background 2 Color"]            = Color3.fromRGB(38,  38,  46),
    ["Background 3 Color"]            = Color3.fromRGB(48,  48,  56),
    ["Background Image"]              = "",
    ["Page Selected Color"]           = Color3.fromRGB(231, 76,  60),
    ["Section Text Color"]            = Color3.fromRGB(220, 220, 210),
    ["Section Underline Color"]       = Color3.fromRGB(231, 76,  60),
    ["Toggle Border Color"]           = Color3.fromRGB(231, 76,  60),
    ["Toggle Checked Color"]          = Color3.fromRGB(231, 76,  60),
    ["Toggle Desc Color"]             = Color3.fromRGB(185, 185, 185),
    ["Button Color"]                  = Color3.fromRGB(231, 76,  60),
    ["Label Color"]                   = Color3.fromRGB(38,  38,  46),
    ["Dropdown Icon Color"]           = Color3.fromRGB(230, 230, 230),
    ["Dropdown Selected Color"]       = Color3.fromRGB(231, 76,  60),
    ["Dropdown Selected Check Color"] = Color3.fromRGB(192, 57,  43),
    ["Textbox Highlight Color"]       = Color3.fromRGB(231, 76,  60),
    ["Box Highlight Color"]           = Color3.fromRGB(231, 76,  60),
    ["Slider Line Color"]             = Color3.fromRGB(80,  30,  25),
    ["Slider Highlight Color"]        = Color3.fromRGB(231, 76,  60),
    ["Tween Animation 1 Speed"]       = DisableAnimation and 0 or 0.25,
    ["Tween Animation 2 Speed"]       = DisableAnimation and 0 or 0.5,
    ["Tween Animation 3 Speed"]       = DisableAnimation and 0 or 0.1,
    ["Text Stroke Transparency"]      = 0.5,
})

local Window = Library:CreateWindow({
    Title    = "Lonely Hub",
    Subtitle = " - Blox Fruit",
    Image    = "rbxassetid://112485471724320",
    Theme    = "Lonely",
    Path     = "Lonely Hub",
    File     = "LonelyHub_BloxFruit",
    KeyBind  = Enum.KeyCode.LeftControl,
})

local configData = get("/config")
if not configData or not configData.tabs then
    warn("[LonelyHub] Không lấy được config!")
    return
end

local ElementRefs  = {}
local ButtonClicks = {}

local function collectAllValues()
    local vals = {}

    if Toggles then
        for key, obj in pairs(Toggles) do
            pcall(function() vals[key] = obj.Value end)
        end
    end

    if Options then
        for key, obj in pairs(Options) do
            pcall(function()
                local v = obj.Value
                if typeof(v) == "EnumItem" then
                    v = tostring(v.Name)
                end
                vals[key] = v
            end)
        end
    end

    for key, count in pairs(ButtonClicks) do
        vals["btn_" .. key .. "_clicks"] = count
    end

    return vals
end

local function pushToWeb(showNotif)
    local vals = collectAllValues()
    local resp = post("/values/" .. username, {
        key    = myKey,
        values = vals,
    })
    if showNotif then
        if resp and resp.status == "ok" then
            Library:Notify({ Title = "Lonely Hub", Description = "✓ Pushed " .. tostring(#(function() local n=0 for _ in pairs(vals) do n=n+1 end return n end)()) .. " values to web!", Duration = 3 })
        else
            Library:Notify({ Title = "Lonely Hub", Description = "✗ Push thất bại, kiểm tra kết nối.", Duration = 3 })
        end
    end
    return resp
end

local function buildElement(sectionObj, el)
    local t   = el.type
    local key = el.key

    if t == "toggle" then
        sectionObj:AddToggle(key, {
            Title       = el.label,
            Description = el.desc,
            Default     = el.value == true,
            Callback    = function(v)
            end,
        })
        ElementRefs[key] = { etype = "toggle" }

    elseif t == "slider" then
        sectionObj:AddSlider(key, {
            Title    = el.label,
            Min      = el.min or 0,
            Max      = el.max or 100,
            Default  = tonumber(el.value) or el.min or 0,
            Callback = function(v)
            end,
        })
        ElementRefs[key] = { etype = "slider" }

    elseif t == "dropdown" then
        sectionObj:AddDropdown(key, {
            Title    = el.label,
            Values   = el.options or {},
            Default  = el.value or 1,
            Callback = function(v) end,
        })
        ElementRefs[key] = { etype = "dropdown" }

    elseif t == "dropdown_search" then
        sectionObj:AddDropdown(key, {
            Title    = el.label,
            Values   = el.options or {},
            Default  = el.value or 1,
            Search   = true,
            Callback = function(v) end,
        })
        ElementRefs[key] = { etype = "dropdown" }

    elseif t == "multi_dropdown" then
        sectionObj:AddDropdown(key, {
            Title    = el.label,
            Values   = el.options or {},
            Default  = el.value or 1,
            Multi    = true,
            Callback = function(v) end,
        })
        ElementRefs[key] = { etype = "dropdown" }

    elseif t == "multi_dropdown_search" then
        sectionObj:AddDropdown(key, {
            Title    = el.label,
            Values   = el.options or {},
            Default  = el.value or 1,
            Multi    = true,
            Search   = true,
            Callback = function(v) end,
        })
        ElementRefs[key] = { etype = "dropdown" }

    elseif t == "input" then
        sectionObj:AddInput(key, {
            Title       = el.label,
            Placeholder = el.placeholder or "",
            Default     = el.value or "",
            Callback    = function(v) end,
        })
        ElementRefs[key] = { etype = "input" }

    elseif t == "button" then
        ButtonClicks[key] = 0
        sectionObj:AddButton({
            Title    = el.label,
            Callback = function()
                ButtonClicks[key] = (ButtonClicks[key] or 0) + 1
            end,
        })
        ElementRefs[key] = { etype = "button" }

    elseif t == "label" then
        local lbl = sectionObj:AddLabel(tostring(el.value or el.label or ""))
        ElementRefs[key] = { etype = "label", labelObj = lbl }

    elseif t == "keybind" then
        local kc = Enum.KeyCode[tostring(el.value)] or Enum.KeyCode.Unknown
        sectionObj:AddKeyBind(key, {
            Title    = el.label,
            Default  = kc,
            Callback = function(v) end,
        })
        ElementRefs[key] = { etype = "keybind" }

    elseif t == "slider_dropdown" then
        local dropSec = sectionObj:AddDropdownSection({ Title = el.label })
        if el.sliders then
            for _, s in ipairs(el.sliders) do
                dropSec:AddSlider(s.key, {
                    Title    = s.label,
                    Min      = s.min or 0,
                    Max      = s.max or 100,
                    Default  = tonumber(s.value) or s.min or 0,
                    Callback = function(v) end,
                })
                ElementRefs[s.key] = { etype = "slider" }
            end
        end
    end
end

for _, tab in ipairs(configData.tabs) do
    local tabObj = Window:AddTab(tab.label or tab.id)
    if tab.sections then
        for i, sec in ipairs(tab.sections) do
            local secObj
            if i % 2 == 1 then
                secObj = tabObj:AddLeftGroupbox(sec.title or "")
            else
                secObj = tabObj:AddRightGroupBox(sec.title or "")
            end
            if sec.elements then
                for _, el in ipairs(sec.elements) do
                    buildElement(secObj, el)
                end
            end
        end
    end
end

local WebTab  = Window:AddTab("Web Sync")
local WebSec  = WebTab:AddLeftGroupbox("Web Control")

local StatusLabel = WebSec:AddLabel("Status: Connecting...")

WebSec:AddButton({
    Title    = "Push Data to Web",
    Callback = function()
        StatusLabel:SetText("Status: Pushing...")
        pushToWeb(true)
        StatusLabel:SetText("Status: Pushed at " .. os.date("%H:%M:%S"))
    end,
})

local AutoPushEnabled = false
WebSec:AddToggle("auto_push_web", {
    Title   = "Auto Push Every 1s",
    Default = false,
    Callback = function(v)
        AutoPushEnabled = v
    end,
})

WebSec:AddLabel("Key: " .. myKey)
WebSec:AddLabel("Server: " .. API_URL)

local lastValues = {}
local timer = 0

RunService.Heartbeat:Connect(function(dt)
    timer = timer + dt
    if timer < 1 then return end
    timer = 0

    post("/heartbeat", { username = username, key = myKey })

    if AutoPushEnabled then
        pushToWeb(false)
    end

    local resp = get("/values/" .. username .. "?key=" .. HttpService:UrlEncode(myKey))
    if not resp or not resp.values then return end

    if not resp.web_control then return end

    for key, newVal in pairs(resp.values) do
        if lastValues[key] ~= newVal then
            lastValues[key] = newVal
            local ref = ElementRefs[key]
            if ref then
                local etype = ref.etype
                pcall(function()
                    if etype == "toggle" and Toggles and Toggles[key] then
                        Toggles[key]:SetValue(newVal == true or newVal == "true")

                    elseif etype == "slider" and Options and Options[key] then
                        Options[key]:SetValue(tonumber(newVal) or 0)

                    elseif etype == "dropdown" and Options and Options[key] then
                        Options[key]:SetValue(newVal)

                    elseif etype == "input" and Options and Options[key] then
                        Options[key]:SetValue(tostring(newVal))

                    elseif etype == "keybind" and Options and Options[key] then
                        local kc = Enum.KeyCode[tostring(newVal)]
                        if kc then Options[key]:SetValue(kc) end

                    elseif etype == "label" and ref.labelObj then
                        ref.labelObj:SetText(tostring(newVal))
                    end
                end)
            end
        end
    end

    StatusLabel:SetText("Status: Online — " .. os.date("%H:%M:%S"))
end)

task.delay(2, function()
    pushToWeb(false)
    StatusLabel:SetText("Status: Ready — " .. os.date("%H:%M:%S"))
end)

Library:Notify({
    Title       = "Lonely Hub",
    Description = "Key: " .. myKey .. "\nMở " .. API_URL .. " để điều khiển.",
    Duration    = 8,
})
print("[LonelyHub] Sẵn sàng! Heartbeat mỗi 1s, tab 'Web Sync' để push data.")
