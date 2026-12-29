-- Minimal CLI geometry adapter; run the actual Art module during the edit-mode bake.
local list={}
local VM={}
local function vec(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},VM) end
function VM.__add(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function VM.__sub(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function VM.__unm(a) return vec(-a.X,-a.Y,-a.Z) end
function VM.__mul(a,b) return vec(a.X*b,a.Y*b,a.Z*b) end
function VM.__div(a,b) return a*(1/b) end
local function dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local function cross(a,b) return vec(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X) end
function VM.__index(a,k)
    if k=="Dot" then return dot elseif k=="Cross" then return cross
    elseif k=="Magnitude" then return math.sqrt(dot(a,a))
    elseif k=="Unit" then return a/a.Magnitude end
end
local Vector3={new=vec}
local FM={}
local function frame(x,y,z,...) return setmetatable({x or 0,y or 0,z or 0,...},FM) end
function FM.__mul(a,b)
    local c=frame(0,0,0)
    for i=0,2 do
        local j=4+3*i
        c[i+1]=a[i+1]+a[j]*b[1]+a[j+1]*b[2]+a[j+2]*b[3]
        for k=4,6 do c[j+k-4]=a[j]*b[k]+a[j+1]*b[k+3]+a[j+2]*b[k+6] end
    end
    return c
end
local function inv(a)
    return frame(-a[4]*a[1]-a[7]*a[2]-a[10]*a[3],-a[5]*a[1]-a[8]*a[2]-a[11]*a[3],-a[6]*a[1]-a[9]*a[2]-a[12]*a[3],
        a[4],a[7],a[10],a[5],a[8],a[11],a[6],a[9],a[12])
end
local CFrame={}
function CFrame.new(x,y,z)
    if type(x)=="table" then x,y,z=x.X,x.Y,x.Z end
    return frame(x,y,z,1,0,0,0,1,0,0,0,1)
end
function CFrame.Angles(x,y,z)
    local c,s=math.cos,math.sin
    return frame(0,0,0,1,0,0,0,c(x),-s(x),0,s(x),c(x))
        *frame(0,0,0,c(y),0,s(y),0,1,0,-s(y),0,c(y))
        *frame(0,0,0,c(z),-s(z),0,s(z),c(z),0,0,0,1)
end
function CFrame.fromMatrix(p,r,u,b)
    return frame(p.X,p.Y,p.Z,r.X,u.X,b.X,r.Y,u.Y,b.Y,r.Z,u.Z,b.Z)
end
local function child(o,m)
    while o.Parent do
        if o.Parent==m then return true end
        o=o.Parent
    end
    return false
end
local Instance={new=function(class)
    local o={ClassName=class}
    if class=="Model" then
        o.WorldPivot=CFrame.new()
        function o:PivotTo(cf)
            local move=cf*inv(self.WorldPivot)
            for _,p in ipairs(list) do if child(p,self) then p.CFrame=move*p.CFrame end end
            self.WorldPivot=cf
        end
    else table.insert(list,o) end
    return o
end}
local Color3={fromRGB=function(r,g,b) return {r,g,b} end}
local Random={new=function(seed)
    math.randomseed(seed)
    return {NextNumber=function(_,a,b) return a+(b-a)*math.random() end}
end}
local enum=setmetatable({},{__index=function(_,key) return key end})
local Enum={Material=enum,PartType=enum,SurfaceType=enum}
local Sim=require("../shared/Sim")
local Art=(function()
-- ART_SOURCE
end)()
for _,side in ipairs({1,-1}) do
    table.clear(list)
    local m=Art.planet(Sim,300,side,false)
    m:PivotTo(Art.pose(Sim,side,720))
    for _,p in ipairs(list) do
        assert(#p.CFrame==12)
        for _,n in ipairs(p.CFrame) do assert(n==n and math.abs(n)<10000) end
        print(m.Name,p.ClassName,p.Name,p.Shape or "-",p.Material,table.concat({p.Size.X,p.Size.Y,p.Size.Z},","),
            table.concat(p.CFrame,","),table.concat(p.Color,","))
    end
end
-- Exercise the far path too without printing its preview.
table.clear(list)
Art.planet(Sim,300,1,true)
assert(#list>100 and #list<2000)
-- Make sure every walkable tile has the same rendered orientation and height.
for _,r in ipairs({300,400}) do
    for _,side in ipairs({1,-1}) do
        table.clear(list)
        Art.planet(Sim,r,side,false)
        local visual={}
        for _,p in ipairs(list) do
            if p.Name=="Meadow" then table.insert(visual,p) end
        end
        table.clear(list)
        Art.collision(Sim,r,side)
        local tiles,walls,facilities,pads=0,0,0,0
        for _,p in ipairs(list) do
            assert(p.CanCollide and p.Transparency==1)
            if p.Name=="Meadow" then
                tiles+=1
                for j,v in ipairs(visual[tiles].CFrame) do
                    local shift=j==1 and side*Sim.STAGE or 0
                    assert(math.abs(p.CFrame[j]-v-shift)<.0001)
                end
            elseif p.Name=="RockFace" then walls+=1
            elseif p.Name=="Footprint" then facilities+=1
            elseif p.Name=="SpawnFloor" then pads+=1 end
        end
        assert(tiles==#visual and tiles>200 and walls==96 and facilities==4 and pads==1)
    end
end
