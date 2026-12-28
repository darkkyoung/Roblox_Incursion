local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local localPlayer = Players.LocalPlayer
local shared = RS:WaitForChild("Incursion")
local action, snapshot = shared:WaitForChild("Action"),shared:WaitForChild("Snapshot")
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "IncursionHUD", false, false
gui.Parent = localPlayer:WaitForChild("PlayerGui")
local dark = Color3.fromRGB(18,27,46)
local cyan = Color3.fromRGB(45,204,241)
local orange = Color3.fromRGB(255,132,75)
local function frame(parent,size,pos)
    local f=Instance.new("Frame")
    f.Size, f.Position, f.BackgroundColor3, f.BackgroundTransparency = size,pos,dark,.13
    f.BorderSizePixel=0
    f.Parent=parent
    local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,8);c.Parent=f
    return f
end
local function label(parent,size,pos,txt)
    local t=Instance.new("TextLabel")
    t.Size,t.Position,t.BackgroundTransparency= size,pos,1
    t.Text,t.TextColor3,t.TextSize,t.Font=txt,Color3.fromRGB(239,243,255),16,Enum.Font.GothamBold
    t.TextWrapped=true
    t.Parent=parent
    return t
end
local top=frame(gui,UDim2.new(.66,0,0,88),UDim2.new(.17,0,0,12))
local title=label(top,UDim2.new(1,0,0,28),UDim2.new(), "INCURSION")
local left=frame(top,UDim2.new(.46,0,0,15),UDim2.new(.025,0,0,32))
local right=frame(top,UDim2.new(.46,0,0,15),UDim2.new(.515,0,0,32))
local fillA=frame(left,UDim2.new(1,0,1,0),UDim2.new());fillA.BackgroundColor3=cyan;fillA.BackgroundTransparency=0
local fillB=frame(right,UDim2.new(1,0,1,0),UDim2.new());fillB.BackgroundColor3=orange;fillB.BackgroundTransparency=0
local info=label(top,UDim2.new(1,0,0,36),UDim2.new(0,0,0,50),"Awaiting round")
local bio=frame(gui,UDim2.new(.32,0,0,105),UDim2.new(.02,0,.15,0))
local status=label(bio,UDim2.new(1,-12,1,-8),UDim2.new(0,6,0,4),"Mine crystal ore with E.")
local controls=frame(gui,UDim2.new(.96,0,0,112),UDim2.new(.02,0,1,-125))
local layout=Instance.new("UIGridLayout")
layout.CellSize=UDim2.new(.23,0,.43,0); layout.CellPadding=UDim2.new(.015,0,.05,0)
layout.HorizontalAlignment=Enum.HorizontalAlignment.Center;layout.VerticalAlignment=Enum.VerticalAlignment.Center
layout.Parent=controls
local function button(text,verb,arg)
    local b=Instance.new("TextButton")
    b.Text,b.Font,b.TextSize,b.TextWrapped,b.TextColor3=text,Enum.Font.GothamBold,14,true,Color3.new(1,1,1)
    b.BackgroundColor3=Color3.fromRGB(43,63,87);b.BorderSizePixel=0;b.Parent=controls
    local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,6);c.Parent=b
    b.Activated:Connect(function() action:FireServer(verb,arg) end)
end
button("Weapon Roll  75","buy","weapon")
button("Power Roll  150","buy","power")
button("Factory Upgrade","buy","tech")
button("Shield Dome","buy","shield")
button("AA Missile Tower","buy","air")
button("Electric Tower","buy","arc")
button("Weapon Attack","attack","weapon")
button("Power Attack","attack","power")
-- A separate compact raid control avoids crowding the action grid.
local raid=Instance.new("TextButton")
raid.Size,raid.Position=UDim2.new(0,140,0,42),UDim2.new(1,-152,.15,0)
raid.Text,raid.TextColor3,raid.Font,raid.BackgroundColor3="RAID / RETURN",Color3.new(1,1,1),Enum.Font.GothamBold,dark
raid.Parent=gui
raid.Activated:Connect(function() action:FireServer("raid") end)
snapshot.OnClientEvent:Connect(function(s)
    local a,b=s.planets[1],s.planets[2]
    fillA.Size=UDim2.new(math.clamp(a.hp/a.maxHp,0,1),0,1,0)
    fillB.Size=UDim2.new(math.clamp(b.hp/b.maxHp,0,1),0,1,0)
    local seconds=math.ceil(s.remaining)
    title.Text=string.format("ROUND %02d  |  %s  |  %02d:%02d",s.round,s.phase,math.floor(seconds/60),seconds%60)
    info.Text=string.format("EARTH A  LV.%d  %.0f%%    •    EARTH B  LV.%d  %.0f%%",a.level,a.hp/a.maxHp*100,b.level,b.hp/b.maxHp*100)
    status.Text=string.format("EARTH %s  |  CRYSTAL %d\n%s\n%s",s.team==1 and "A" or "B",s.resources,s.weapon,s.power and (s.power.." · "..math.ceil(s.powerLeft).."s") or "Mine crystal ore with E.")
    raid.BackgroundColor3=(s.power or s.onPlanet~=s.team) and Color3.fromRGB(92,69,158) or dark
end)
