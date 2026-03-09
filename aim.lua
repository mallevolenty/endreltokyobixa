local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

local Settings = {
    Enabled = true,
    TeamCheck = true,
    FOV = 100,
    ShowFOV = true,
    VisibleCheck = true,
    TargetPart = "Head",
}

local FOVCircle = Drawing.new("Circle")
FOVCircle.Thickness = 2
FOVCircle.NumSides = 50
FOVCircle.Radius = Settings.FOV
FOVCircle.Filled = false
FOVCircle.Visible = Settings.ShowFOV
FOVCircle.Color = Color3.fromRGB(255, 255, 255)
FOVCircle.Transparency = 1
FOVCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

local Target = nil

local function isVisible(targetPart)
    if not Settings.VisibleCheck then return true end
    
    local origin = Camera.CFrame.Position
    local direction = (targetPart.Position - origin).Unit * 500
    
    local ray = Ray.new(origin, direction)
    local hit = Workspace:FindPartOnRayWithIgnoreList(ray, {LocalPlayer.Character, Camera})
    
    if hit then
        local humanoid = hit.Parent:FindFirstChildOfClass("Humanoid")
        if humanoid then
            return true
        end
    end
    
    return false
end

local function getTargetPart(character)
    return character:FindFirstChild(Settings.TargetPart) or character:FindFirstChild("HumanoidRootPart")
end

local function isTeamMate(player)
    if not Settings.TeamCheck then return false end
    return player.Team == LocalPlayer.Team
end

local function getClosestPlayer()
    local closestPlayer = nil
    local shortestDistance = Settings.FOV
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local character = player.Character
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local targetPart = getTargetPart(character)
            
            if humanoid and humanoid.Health > 0 and targetPart then
                if not isTeamMate(player) then
                    local screenPoint, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
                    
                    if onScreen then
                        local mousePos = Vector2.new(Mouse.X, Mouse.Y)
                        local screenPos = Vector2.new(screenPoint.X, screenPoint.Y)
                        local distance = (mousePos - screenPos).Magnitude
                        
                        if distance < shortestDistance then
                            if isVisible(targetPart) then
                                closestPlayer = player
                                shortestDistance = distance
                            end
                        end
                    end
                end
            end
        end
    end
    
    return closestPlayer
end

local oldRaycast
oldRaycast = hookfunction(Workspace.Raycast, function(self, origin, direction, raycastParams)
    if Settings.Enabled and Target and Target.Character then
        local targetPart = getTargetPart(Target.Character)
        
        if targetPart then
            local newDirection = (targetPart.Position - origin).Unit * direction.Magnitude
            return oldRaycast(self, origin, newDirection, raycastParams)
        end
    end
    
    return oldRaycast(self, origin, direction, raycastParams)
end)

RunService.RenderStepped:Connect(function()
    FOVCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    FOVCircle.Radius = Settings.FOV
    FOVCircle.Visible = Settings.ShowFOV
    
    if Settings.Enabled then
        Target = getClosestPlayer()
        
        if Target then
            FOVCircle.Color = Color3.fromRGB(255, 0, 0)
        else
            FOVCircle.Color = Color3.fromRGB(255, 255, 255)
        end
    end
end)

local function executeCommand(command)
    local args = command:split(" ")
    local cmd = args[1]:lower()
    
    if cmd == "fov" and args[2] then
        local newFOV = tonumber(args[2])
        if newFOV then
            Settings.FOV = newFOV
        end
    elseif cmd == "toggle" then
        Settings.Enabled = not Settings.Enabled
    elseif cmd == "showfov" then
        Settings.ShowFOV = not Settings.ShowFOV
    elseif cmd == "teamcheck" then
        Settings.TeamCheck = not Settings.TeamCheck
    elseif cmd == "vischeck" then
        Settings.VisibleCheck = not Settings.VisibleCheck
    end
end

if LocalPlayer.Chatted then
    LocalPlayer.Chatted:Connect(function(message)
        if message:sub(1, 1) == "." then
            executeCommand(message:sub(2))
        end
    end)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.KeyCode == Enum.KeyCode.Equals then
        Settings.FOV = Settings.FOV + 10
    end
    
    if input.KeyCode == Enum.KeyCode.Minus then
        Settings.FOV = math.max(10, Settings.FOV - 10)
    end
    
    if input.KeyCode == Enum.KeyCode.P then
        Settings.Enabled = not Settings.Enabled
    end
    
    if input.KeyCode == Enum.KeyCode.O then
        Settings.ShowFOV = not Settings.ShowFOV
    end
end)

local touchStartPos = nil
local touchStartTime = 0

UserInputService.TouchStarted:Connect(function(touch, gameProcessed)
    if gameProcessed then return end
    touchStartPos = touch.Position
    touchStartTime = tick()
end)

UserInputService.TouchEnded:Connect(function(touch, gameProcessed)
    if gameProcessed then return end
    
    if touchStartPos then
        local touchEndPos = touch.Position
        local touchDuration = tick() - touchStartTime
        local swipeDistance = (touchEndPos - touchStartPos).Magnitude
        
        if touchEndPos.Y < touchStartPos.Y - 100 and swipeDistance > 100 and touchDuration < 0.5 then
            Settings.FOV = Settings.FOV + 20
        end
        
        if touchEndPos.Y > touchStartPos.Y + 100 and swipeDistance > 100 and touchDuration < 0.5 then
            Settings.FOV = math.max(10, Settings.FOV - 20)
        end
        
        if swipeDistance < 50 and touchDuration > 1 then
            Settings.Enabled = not Settings.Enabled
        end
    end
    
    touchStartPos = nil
end)