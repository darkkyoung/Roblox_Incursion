-- Small CLI adapter to bake the same planet builder into Studio edit mode.
-- Runtime always recreates both worlds using the native Roblox APIs.
local pieces={}
local Instance={new=function(class)
    local o={}
    if class=="Part" then table.insert(pieces,o) end
    return o
end}
local Vector3={new=function(x,y,z) return {x,y,z} end}
local mt={}
local function frame(x,y,z,...)
    return setmetatable({x or 0,y or 0,z or 0,...},mt)
end
mt.__mul=function(a,b)
    local c=frame(0,0,0)
    for i=0,2 do
        local j=4+3*i
        c[i+1]=a[i+1]+a[j]*b[1]+a[j+1]*b[2]+a[j+2]*b[3]
        for k=4,6 do c[j+k-4]=a[j]*b[k]+a[j+1]*b[k+3]+a[j+2]*b[k+6] end
    end
    return c
end
local CFrame={}
function CFrame.new(x,y,z) return frame(x,y,z,1,0,0,0,1,0,0,0,1) end
function CFrame.Angles(x,y,z)
    local c,s=math.cos,math.sin
    return frame(0,0,0,1,0,0,0,c(x),-s(x),0,s(x),c(x))
        *frame(0,0,0,c(y),0,s(y),0,1,0,-s(y),0,c(y))
        *frame(0,0,0,c(z),-s(z),0,s(z),c(z),0,0,0,1)
end
local function color(r,g,b)
    return {r,g,b,Lerp=function(a,v,t)
        return {a[1]+(v[1]-a[1])*t,a[2]+(v[2]-a[2])*t,a[3]+(v[3]-a[3])*t}
    end}
end
local Color3={fromRGB=color}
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
    table.clear(pieces)
    local m=Art.planet(Sim,300,side)
    local pose=Art.pose(side,Sim.gap(480))
    for _,part in ipairs(pieces) do
        local cf=pose*part.CFrame
        assert(#cf==12)
        print(m.Name,part.Name,part.Shape or "Block",part.Material,table.concat(part.Size,","),
            table.concat(cf,","),table.concat(part.Color,","))
    end
    local pilot=Art.pilot(side)
    Art.animate(pilot,pose,Sim.spawn(side,720),0)
    for _,a in pairs(pilot.parts) do assert(#a[1].CFrame==12) end
end
