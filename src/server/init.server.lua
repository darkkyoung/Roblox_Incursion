local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local shared = ReplicatedStorage:WaitForChild("Incursion")
local C = require(shared.Config)
local State = require(shared.RoundState)
local PlanetView = require(script.PlanetView)
local state = State.new(C)
local action = Instance.new("RemoteEvent")
action.Name, action.Parent = "Action", shared
local snapshot = Instance.new("RemoteEvent")
snapshot.Name, snapshot.Parent = "Snapshot", shared
local world = Instance.new("Folder")
world.Name, world.Parent = "IncursionWorld", Workspace
Lighting.ClockTime = 19
Lighting.Ambient = Color3.fromRGB(98,112,155)
Lighting.OutdoorAmbient = Color3.fromRGB(120,140,160)

local views = {
    PlanetView.new(world,1,Vector3.new(-C.StartSeparation/2,0,0),C.PlanetRadius),
    PlanetView.new(world,2,Vector3.new(C.StartSeparation/2,0,0),C.PlanetRadius),
}
local function moveTo(player, team)
    if player.Character and player.Character.PrimaryPart then player.Character:PivotTo(views[team]:landing()) end
end

local function send(player)
    local p = state.players[player.UserId]
    if not p then return end
    snapshot:FireClient(player, {
        round = state.round, phase = state.phase, winner = state.winner,
        remaining = state:remaining(), planets = state.planets,
        team = p.team, resources = p.resources, weapon = C.WeaponTable[p.weapon].name,
        power = p.power and C.PowerTable[p.power].name or nil, powerLeft = p.powerLeft,
        onPlanet = p.onPlanet,
    })
end

local function broadcast()
    for _, player in ipairs(Players:GetPlayers()) do send(player) end
end

local function near(player, instance, max)
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    return root and humanoid and humanoid.Health > 0 and (root.Position-instance.Position).Magnitude <= max
end

for team, view in ipairs(views) do
    view.prompt.Triggered:Connect(function(player)
        local p = state.players[player.UserId]
        if p and p.team == team and near(player,view.ore,14) and state:mine(player.UserId,os.clock()) then send(player) end
    end)
end

local rate = {}
local function onJoin(player)
    local counts = {0,0}
    for _, p in pairs(state.players) do counts[p.team] = counts[p.team]+1 end
    local p = state:addPlayer(player.UserId, counts[1] <= counts[2] and 1 or 2)
    player:SetAttribute("Earth",p.team)
    local function onCharacter(character)
        character:WaitForChild("HumanoidRootPart",10)
        if player.Character == character then
            p.onPlanet = p.team
            moveTo(player,p.team)
            send(player)
        end
    end
    player.CharacterAdded:Connect(onCharacter)
    if player.Character then task.spawn(onCharacter,player.Character) end
end
Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(function(player)
    state.players[player.UserId],rate[player.UserId] = nil,nil
end)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(onJoin,player) end

action.OnServerEvent:Connect(function(player, verb, arg)
    if type(verb) ~= "string" or (arg ~= nil and type(arg) ~= "string") then return end
    local p = state.players[player.UserId]
    if not p then return end
    local now = os.clock()
    local r = rate[player.UserId]
    if not r or now-r.start >= 1 then r = {start=now,count=0};rate[player.UserId]=r end
    r.count = r.count+1
    if r.count > C.MaxActionRate then return end
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0 then return end
    local view = views[p.onPlanet]
    if (root.Position-view:landing().Position).Magnitude > 85 then return end
    local changed
    if verb == "buy" then changed = state:buy(player.UserId,arg)
    elseif verb == "attack" then changed = state:attack(player.UserId,arg,now)
    elseif verb == "raid" then
        changed = state:raid(player.UserId,now)
        if changed then moveTo(player,p.onPlanet) end
    end
    if changed then broadcast() end
end)

local last = os.clock()
local round = state.round
while true do
    task.wait(.5)
    local now = os.clock()
    state:tick(now-last)
    last = now
    local fraction = state.elapsed/C.RoundSeconds
    local distance = C.StartSeparation+(C.EndSeparation-C.StartSeparation)*fraction
    local nextRound = state.round ~= round
    for i, view in ipairs(views) do
        local pos = Vector3.new((i==1 and -1 or 1)*distance/2,0,0)
        local delta = view:move(pos)
        view:render(state.planets[i],state.phase=="COLLISION" or (state.phase=="VICTORY" and state.winner~=i))
        for _, player in ipairs(Players:GetPlayers()) do
            local p = state.players[player.UserId]
            if p and p.onPlanet==i and player.Character and player.Character.PrimaryPart then
                if nextRound then moveTo(player,i)
                else player.Character:PivotTo(player.Character:GetPivot()+delta) end
            end
        end
    end
    round = state.round
    broadcast()
end
