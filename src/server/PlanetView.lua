-- Voxel visualization for the first proof of concept.
-- Geometry is cosmetic; shared HP is authoritative in RoundState.
local PlanetView = {}
PlanetView.__index = PlanetView

local function part(parent, name, size, cf, material, color, collide)
    local p = Instance.new("Part")
    p.Name, p.Size, p.CFrame = name, size, cf
    p.Anchored, p.CanCollide, p.CanTouch = true, collide, false
    p.Material, p.Color = material, color
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    p.Parent = parent
    return p
end

function PlanetView.new(world, team, pos, radius)
    local self = setmetatable({ team = team, radius = radius, chunks = {}, pos = pos }, PlanetView)
    local m = Instance.new("Model")
    m.Name = "Earth_" .. team
    m.Parent = world
    self.model = m
    local base = CFrame.new(pos)
    local step = 24
    local bite = Vector3.new(team == 1 and radius or -radius, 8, -16)
    local colors = {Color3.fromRGB(52,116,158), Color3.fromRGB(68,137,93)}
    for x = -3, 3 do
        for y = -3, 3 do
            for z = -3, 3 do
                local v = Vector3.new(x,y,z) * step
                if v.Magnitude <= radius then
                    local c = (math.noise(x * .55, z * .55, team) > -.12) and colors[2] or colors[1]
                    if y < -1 then c = Color3.fromRGB(80,76,77) end
                    if v.Magnitude < radius * .60 then c = Color3.fromRGB(185,83,43) end
                    local p = part(m,"Crust",Vector3.new(step+.05,step+.05,step+.05),base+v,Enum.Material.Slate,c,false)
                    table.insert(self.chunks,{ p=p, order=(v-bite).Magnitude })
                end
            end
        end
    end
    table.sort(self.chunks,function(a,b) return a.order < b.order end)
    self.platform = part(m,"Settlement",Vector3.new(94,4,94),base+Vector3.new(0,radius+4,0),Enum.Material.Grass,Color3.fromRGB(61,113,80),true)
    self.ore = part(m,"Ore",Vector3.new(9,7,9),base+Vector3.new(-23,radius+10,0),Enum.Material.Neon,Color3.fromRGB(72,204,240),true)
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText, prompt.ObjectText = "Mine", "Crystal ore"
    prompt.MaxActivationDistance, prompt.HoldDuration = 12, .2
    prompt.Parent = self.ore
    self.prompt = prompt
    self.factory = part(m,"Factory",Vector3.new(15,12,14),base+Vector3.new(14,radius+12,-16),Enum.Material.Metal,Color3.fromRGB(60,72,95),true)
    self.shield = part(m,"Shield",Vector3.new(80,80,80),base+Vector3.new(0,radius+6,0),Enum.Material.ForceField,Color3.fromRGB(44,181,246),false)
    self.shield.Shape, self.shield.Transparency = Enum.PartType.Ball, 1
    self.shield.CanQuery = false
    self.air = part(m,"InterceptorTower",Vector3.new(6,18,6),base+Vector3.new(27,radius+15,22),Enum.Material.Metal,Color3.fromRGB(112,132,151),false)
    self.arc = part(m,"ArcTower",Vector3.new(6,18,6),base+Vector3.new(-27,radius+15,22),Enum.Material.Neon,Color3.fromRGB(135,113,255),false)
    self.air.Transparency, self.arc.Transparency = 1,1
    m.WorldPivot = base
    return self
end

function PlanetView:landing()
    return CFrame.new(self.pos + Vector3.new(0,self.radius+10,0))
end

function PlanetView:move(newPos)
    local delta = newPos-self.pos
    self.pos = newPos
    self.model:PivotTo(CFrame.new(newPos))
    return delta
end

function PlanetView:render(world, destroyed)
    local hp = math.clamp(world.hp/world.maxHp,0,1)
    local missing = destroyed and #self.chunks or math.floor((1-hp)*#self.chunks*.85)
    for i, c in ipairs(self.chunks) do
        c.p.Transparency = i <= missing and 1 or 0
        c.p.CanQuery = i > missing
    end
    self.shield.Transparency = world.shield > 0 and .65 or 1
    self.air.Transparency = world.air > 0 and 0 or 1
    self.arc.Transparency = world.arc > 0 and 0 or 1
    self.factory.Size = Vector3.new(15,12+math.min(world.tech,8)*2,14)
    self.factory.CFrame = CFrame.new(self.pos+Vector3.new(14,self.radius+12+math.min(world.tech,8),-16))
    self.platform.Transparency = destroyed and 1 or 0
    self.platform.CanCollide = true -- invisible safe staging during result
    self.ore.Transparency, self.factory.Transparency = destroyed and 1 or 0, destroyed and 1 or 0
    self.ore.CanCollide, self.factory.CanCollide = not destroyed, not destroyed
    self.prompt.Enabled = not destroyed
    if destroyed then self.shield.Transparency, self.air.Transparency, self.arc.Transparency = 1,1,1 end
end
return PlanetView
