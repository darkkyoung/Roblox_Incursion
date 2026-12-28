-- Pure Lua round rules: no Roblox instances, remotes or wall-clock dependency.
local State = {}
State.__index = State

local function planet(level, config)
    return { level = level, xp = 0, hp = config.StartHP, maxHp = config.StartHP,
        tech = 0, shield = 0, air = 0, arc = 0 }
end

function State.new(config, random)
    return setmetatable({
        config = config, random = random or math.random, round = 1,
        planets = { planet(1, config), planet(1, config) },
        players = {}, elapsed = 0, phase = "ACTIVE", winner = nil,
        intermission = 0,
    }, State)
end

function State:addPlayer(id, team)
    assert(team == 1 or team == 2)
    self.players[id] = self.players[id] or {
        team = team, resources = self.config.StartResources, weapon = 1,
        power = nil, powerLeft = 0, mineAt = -1e9, attackAt = -1e9,
        raidAt = -1e9, onPlanet = team,
    }
    return self.players[id]
end

function State:awardXP(p, amount)
    p.xp = p.xp + amount
    while p.xp >= p.level * 100 do
        p.xp = p.xp - p.level * 100
        p.level = p.level + 1
    end
end

function State:roll(pool)
    local total = 0
    for _, item in ipairs(pool) do total = total + item.weight end
    local n = self.random(1, total)
    for i, item in ipairs(pool) do
        n = n - item.weight
        if n <= 0 then return i end
    end
    return #pool
end

function State:mine(id, now)
    local p = self.players[id]
    if not p or self.phase ~= "ACTIVE" or p.onPlanet ~= p.team then return false end
    if now - p.mineAt < self.config.MiningCooldown then return false end
    p.mineAt = now
    local world = self.planets[p.team]
    p.resources = p.resources + self.config.MiningYield + world.tech * 5
    self:awardXP(world, 10)
    return true
end

function State:buy(id, item)
    local p = self.players[id]
    if not p or self.phase ~= "ACTIVE" or p.onPlanet ~= p.team then return false end
    local w, c = self.planets[p.team], self.config
    local cost
    if item == "weapon" then cost = c.WeaponRollCost
    elseif item == "power" then cost = c.PowerRollCost
    elseif item == "tech" then cost = c.TechCost * (w.tech + 1)
    elseif item == "shield" or item == "air" or item == "arc" then
        if w[item] >= c.MaxDefenseLevel then return false end
        cost = c.DefenseCost * (w[item] + 1)
    else return false end
    if p.resources < cost then return false end
    p.resources = p.resources - cost
    if item == "weapon" then
        -- Duplicate/worse weapon rolls preserve the player's best unlocked grade.
        p.weapon = math.max(p.weapon, self:roll(c.WeaponTable))
    elseif item == "power" then
        p.power = self:roll(c.PowerTable)
        p.powerLeft = c.PowerSeconds
    else
        w[item] = w[item] + 1
        self:awardXP(w, 30)
    end
    return true
end

function State:attack(id, mode, now)
    local p = self.players[id]
    if not p or self.phase ~= "ACTIVE" or now - p.attackAt < self.config.AttackCooldown then return false end
    local c, w, target = self.config, self.planets[p.team], self.planets[3 - p.team]
    local damage, mitigation
    if mode == "weapon" then
        damage = c.WeaponTable[p.weapon].damage + w.tech * 5
        mitigation = target.shield * 0.06 + target.air * 0.07
    elseif mode == "power" and p.power and p.powerLeft > 0 then
        damage = c.PowerTable[p.power].damage + w.tech * 4
        mitigation = target.shield * 0.06 + target.arc * 0.07
    else return false end
    p.attackAt = now
    damage = math.max(1, math.floor(damage * (1 - math.min(0.75, mitigation))))
    target.hp = math.max(0, target.hp - damage)
    self:awardXP(w, math.floor(damage / 4))
    if target.hp == 0 then self:finish(p.team) end
    return true, damage, 3 - p.team
end

function State:raid(id, now)
    local p = self.players[id]
    if not p or self.phase ~= "ACTIVE" or now - p.raidAt < self.config.RaidCooldown then return false end
    if p.onPlanet == p.team and (not p.power or p.powerLeft <= 0) then return false end
    p.raidAt = now
    p.onPlanet = 3 - p.onPlanet
    return true
end

function State:finish(winner)
    if self.phase ~= "ACTIVE" then return end
    self.phase = winner and "VICTORY" or "COLLISION"
    self.winner = winner
    self.intermission = self.config.IntermissionSeconds
    if winner then self:awardXP(self.planets[winner], 100) end
end

function State:nextRound()
    local c, winner = self.config, self.winner
    if winner then
        local survivor = self.planets[winner]
        survivor.hp = survivor.maxHp
        self.planets[3 - winner] = planet(survivor.level, c)
    else
        local level = math.max(self.planets[1].level, self.planets[2].level)
        self.planets = { planet(level, c), planet(level, c) }
    end
    for _, p in pairs(self.players) do
        p.power, p.powerLeft, p.onPlanet = nil, 0, p.team
    end
    self.round, self.phase, self.elapsed, self.winner = self.round + 1, "ACTIVE", 0, nil
end

function State:tick(dt)
    assert(dt >= 0)
    for _, p in pairs(self.players) do
        p.powerLeft = math.max(0, p.powerLeft - dt)
        if p.powerLeft == 0 then p.power = nil end
    end
    if self.phase == "ACTIVE" then
        self.elapsed = math.min(self.config.RoundSeconds, self.elapsed + dt)
        if self.elapsed >= self.config.RoundSeconds then self:finish(nil) end
    else
        self.intermission = self.intermission - dt
        if self.intermission <= 0 then self:nextRound() end
    end
end

function State:remaining()
    return math.max(0, self.config.RoundSeconds - self.elapsed)
end
return State
