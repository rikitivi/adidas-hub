-- // Сервисы
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- // Настройки
local Settings = {
    Aimbot = {
        Enabled = true,
        Key = Enum.UserInputType.MouseButton2, -- ПКМ для наводки
        Smoothness = 0.2, -- Плавность (меньше = резче)
        WallCheck = true, -- Не наводить через стены
        TargetPart = "Head" -- Куда целиться
    },
    ESP = {
        Enabled = true,
        Box = true,
        Name = true,
        TeamCheck = true -- Не подсвечивать тиммейтов
    }
}

-- Хранилище для ESP элементов
local ESPList = {}

-- // Функция проверки видимости (WallCheck)
local function IsVisible(targetPart)
    if not Settings.Aimbot.WallCheck then return true end
    
    local character = LocalPlayer.Character
    if not character or not character:FindFirstChild("Head") then return false end
    
    local origin = Camera.CFrame.Position
    local direction = (targetPart.Position - origin)
    
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
    raycastParams.FilterDescendantsInstances = {character, targetPart.Parent}
    raycastParams.IgnoreWater = true
    
    local result = Workspace:Raycast(origin, direction, raycastParams)
    
    -- Если луч ничего не встретил до цели — значит, она видна
    if result == nil then
        return true
    end
    
    return false
end

-- // Поиск ближайшей цели для Аимбота
local function GetClosestPlayer()
    local closestPlayer = nil
    local shortestDistance = math.huge
    
    local mouseLocation = UserInputService:GetMouseLocation()

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            if Settings.Aimbot.TeamCheck and player.Team == LocalPlayer.Team then
                continue
            end
            
            local character = player.Character
            if character and character:FindFirstChild(Settings.Aimbot.TargetPart) then
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if humanoid and humanoid.Health > 0 then
                    local targetPart = character[Settings.Aimbot.TargetPart]
                    
                    -- Проверка стены
                    if IsVisible(targetPart) then
                        local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
                        if onScreen then
                            local distance = (Vector2.new(screenPos.X, screenPos.Y) - mouseLocation).Magnitude
                            if distance < shortestDistance then
                                shortestDistance = distance
                                closestPlayer = targetPart
                            end
                        end
                    end
                end
            end
        end
    end
    
    return closestPlayer
end

-- // Логика Аимбота
RunService.RenderStepped:Connect(function()
    if Settings.Aimbot.Enabled and game:GetService("UserInputService"):IsMouseButtonPressed(Settings.Aimbot.Key) then
        local target = GetClosestPlayer()
        if target then
            local currentCFrame = Camera.CFrame
            local targetCFrame = CFrame.new(Camera.CFrame.Position, target.Position)
            Camera.CFrame = currentCFrame:Lerp(targetCFrame, Settings.Aimbot.Smoothness)
        end
    end
end)

-- // Простой ESP (работает везде, включая лобби)
local function CreateESP(player)
    if player == LocalPlayer then return end
    
    local espData = {
        Box = Drawing.new("Square"),
        Name = Drawing.new("Text")
    }
    
    espData.Box.Visible = false
    espData.Box.Color = Color3.fromRGB(255, 0, 0)
    espData.Box.Thickness = 1
    espData.Box.Filled = false
    
    espData.Name.Visible = false
    espData.Name.Color = Color3.fromRGB(255, 255, 255)
    espData.Name.Size = 14
    espData.Name.Center = true
    espData.Name.Outline = true

    ESPList[player] = espData

    local connection
    connection = RunService.RenderStepped:Connect(function()
        if not player.Parent then
            espData.Box:Remove()
            espData.Name:Remove()
            ESPList[player] = nil
            connection:Disconnect()
            return
        end
        
        local character = player.Character
        local rootPart = character and character:FindFirstChild("HumanoidRootPart")
        local head = character and character:FindFirstChild("Head")
        
        if Settings.ESP.Enabled and rootPart and head then
            if Settings.ESP.TeamCheck and player.Team == LocalPlayer.Team then
                espData.Box.Visible = false
                espData.Name.Visible = false
                return
            end
            
            local headPos, headOnScreen = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
            local rootPos, rootOnScreen = Camera:WorldToViewportPoint(rootPart.Position - Vector3.new(0, 3, 0))
            
            if headOnScreen or rootOnScreen then
                local height = math.abs(headPos.Y - rootPos.Y)
                local width = height / 2
                
                if Settings.ESP.Box then
                    espData.Box.Size = Vector2.new(width, height)
                    espData.Box.Position = Vector2.new(headPos.X - width / 2, headPos.Y)
                    espData.Box.Visible = true
                else
                    espData.Box.Visible = false
                end
                
                if Settings.ESP.Name then
                    espData.Name.Text = player.Name
                    espData.Name.Position = Vector2.new(headPos.X, headPos.Y - 20)
                    espData.Name.Visible = true
                else
                    espData.Name.Visible = false
                end
            else
                espData.Box.Visible = false
                espData.Name.Visible = false
            end
        else
            espData.Box.Visible = false
            espData.Name.Visible = false
        end
    end)
end

-- Инициализация ESP для существующих игроков
for _, p in ipairs(Players:GetPlayers()) do
    CreateESP(p)
end

Players.PlayerAdded:Connect(CreateESP)
print("Скрипт успешно запущен и оптимизирован!")
