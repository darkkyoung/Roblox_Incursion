local Art={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local pi=math.pi
local rgb=Color3.fromRGB
local M=Enum.Material
local snow,slate,ink,steel=rgb(222,238,249),rgb(61,82,111),rgb(21,36,60),rgb(114,142,166)
local neon=M.Neon
function Art.tint(side) return side==1 and rgb(40,225,255) or rgb(255,142,56) end
local function block(parent,name,size,cf,color,material,shape)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    p.CanQuery=name=="Tower" or name=="Rock" or name=="Surface"
    if shape then p.Shape=shape end
    p.Size=size; p.CFrame=cf; p.Color=color
    p.Material=material or M.SmoothPlastic
    p.TopSurface=Enum.SurfaceType.Smooth
    p.BottomSurface=Enum.SurfaceType.Smooth
    p.CastShadow=material~=neon and name~="Ocean" and name~="Land"
    p.Parent=parent
    return p
end
local function disc(m,name,cf,r,h,color,mat)
    return block(m,name,V(h,r*2,r*2),cf*A(0,0,pi/2),color,mat,Enum.PartType.Cylinder)
end
local function spokes(n,fn)
    for k=0,n-1 do fn(A(0,2*pi*k/n,0),k) end
end
local function beacon(m,x,z,tint)
    local base=C(x,0,z)
    local function layer(y,r,h,color,mat) disc(m,"Tower",base*C(0,y,0),r,h,color,mat) end
    layer(.4,20,.8,slate);layer(1.1,17,.7,snow);layer(2.1,14,1.6,ink)
    layer(3,13,.5,tint,neon);layer(5,11,3.5,slate);layer(7,11,.65,snow)
    layer(8,7,2,ink);layer(9.3,6,.6,tint,neon)
    layer(15,3.4,12,tint,neon);layer(21,5.5,1,steel)
    layer(22,6,.65,tint,neon);layer(23,4,1.5,snow)
    layer(27,1.1,8,ink);layer(34,.36,7,snow);layer(38,.5,1,tint,neon)
    spokes(8,function(cf)
        local b=base*cf
        block(m,"Tower",V(4,7,4),b*C(0,4,-11)*A(-.28,0,0),snow)
        block(m,"Tower",V(2,1.6,.8),b*C(0,4,-13.1)*A(-.28,0,0),ink)
        block(m,"Band",V(1.5,.6,.5),b*C(0,4,-13.55),tint,neon)
        block(m,"Tower",V(1.4,13,1.4),b*C(0,15,-4.6),ink)
        block(m,"Pad",V(2,.12,3),b*C(0,.1,-22),tint,neon)
    end)
end
local function mine(m,x,z,crystal,random)
    local b=C(x,0,z)
    local color=crystal and rgb(133,111,255) or rgb(255,177,84)
    disc(m,"Pad",b*C(0,.35,0),16,.7,slate)
    spokes(11,function(turn,k)
        local h=random:NextNumber(5,10)
        block(m,"Rock",V(7,h,8),b*turn*C(0,h*.38,10)*A(.32,k*.1,.12),k%2==1 and steel or slate,M.Slate)
    end)
    spokes(7,function(turn,k)
        local h=random:NextNumber(11,crystal and 21 or 17)
        local t=b*turn*C(0,h*.45,5)*A(.16+k*.045,.6,0)
        block(m,"Rock",V(3.8,h,3.8),t,color,k%3==0 and neon or M.SmoothPlastic)
        block(m,"Facet",V(2.65,2.65,2.65),t*C(0,h*.5,0)*A(.7,0,.75),color,neon)
    end)
end
function Art.planet(sim,r,side)
    local random=Random.new(810+side)
    local m=Instance.new("Model")
    m.Name=side==1 and "AERIS" or "CINDER"
    local tint=Art.tint(side)
    local depth=sim.depth(r)
    -- Stacked parallels stop precisely at the tangent playfield.
    local h=(depth+650-5)/72
    for j=0,71 do
        local y=depth-5-(j+.5)*h
        local radius=math.sqrt(650^2-y^2)
        disc(m,"Ocean",C(0,y-depth,0),radius,h+.05,
            rgb(22,89,164):Lerp(rgb(26,157,210),.5+.3*math.sin(j*.44)),M.SmoothPlastic)
    end
    -- Low-poly continents follow the ocean curvature, away from the flat cap.
    for j=0,20 do
        local phi=math.acos(r/650)-.11-j*.125
        if phi< -1.51 then break end
        local n=math.max(5,math.floor(2*pi*650*math.cos(phi)/80))
        for k=1,n do
            local lon=2*pi*k/n
            local noise=math.noise(math.cos(lon)*1.68+side*3,math.sin(lon)*1.68,phi*2.3)
            if noise>-.015 or phi< -1.26 then
                local basis=C(0,-depth,0)*A(0,lon,0)*A(0,0,phi)
                local color=phi< -1.26 and snow or (noise>.19 and rgb(37,129,91) or rgb(92,171,83))
                block(m,"Land",V(26,89,88),basis*C(651,0,0),color)
            end
        end
    end
    disc(m,"Land",C(0,-4,0),r+4,7,slate)
    disc(m,"Surface",C(0,-1.25,0),r,2.5,side==1 and rgb(99,168,91) or rgb(145,166,84),M.Grass)
    spokes(96,function(turn,k)
        local width=2*math.pi*r/96
        block(m,"Border",V(width+.16,.15,1.35),turn*C(0,.08,r-4),tint,neon)
        if k%3==0 then
            block(m,"Edge",V(4,2.4,2.5),turn*C(0,1.1,r-2),ink)
            block(m,"Light",V(3,.3,2.6),turn*C(0,2.3,r-2),tint,neon)
        end
        local h1=random:NextNumber(8,24)
        block(m,"Cliff",V(width+1,h1,12),turn*C(0,-h1*.5-1,r+3),k%3==0 and steel or slate,M.Slate)
    end)
    for _,a in ipairs(sim.nodes(r)) do
        if a[5]=="CORE" then beacon(m,0,0,tint)
        else mine(m,a[1]*side,a[2],a[5]=="CRYSTAL",random) end
    end
    local pad=C(0,0,68)
    disc(m,"Pad",pad*C(0,.035,0),14,.07,ink)
    disc(m,"Pad",pad*C(0,.09,0),13,.05,tint,neon)
    disc(m,"Pad",pad*C(0,.135,0),12.5,.05,slate)
    spokes(12,function(t,k)
        block(m,"Pad",V(.55,.04,k%3==0 and 3 or 1.3),pad*t*C(0,.18,10),snow)
    end)
    for n=-1,1,2 do
        block(m,"Pad",V(.8,.05,6),pad*C(2*n,.18,0)*A(0,n*.65,0),tint,neon)
    end
    for j=1,160 do
        local x,z=random:NextNumber(-r,r),random:NextNumber(-r,r)
        if x*x+z*z<(r-10)^2 and x*x+(z-68)^2>250 then
            block(m,"Meadow",V(random:NextNumber(2,9),.05,random:NextNumber(1,5)),C(x,.03,z)*A(0,j,0),
                j%2==0 and rgb(122,186,94) or rgb(87,152,79))
        end
    end
    m.WorldPivot=C()
    return m
end
function Art.pose(side,gap)
    return C(0,-side*gap*.5,0)*A(0,0,side==1 and 0 or pi)
end
function Art.pilot(side)
    local tint=Art.tint(side)
    local m=Instance.new("Model"); m.Name="Pilot"
    local parts={}
    local function piece(name,x,y,z,w,h,d,color,mat)
        local t=C(x,y,z)
        local p=block(m,name,V(w,h,d),t,color,mat)
        parts[name]={p,t}
    end
    piece("Torso",0,.18,0,2,2,1.12,ink)
    piece("Armor",0,.6,0,2.1,1.1,1.26,snow)
    piece("Harness",0,-.28,0,2.14,.25,1.24,tint,neon)
    piece("Helmet",0,1.93,0,1.68,1.52,1.48,snow)
    piece("Visor",0,1.98,-.47,1.76,.7,.68,ink)
    piece("Lens",0,2,-.837,1.35,.14,.06,tint,neon)
    piece("Pack",0,.4,.88,1.52,1.7,.56,slate)
    piece("Power",0,.51,1.18,.96,.2,.06,tint,neon)
    for _,s in ipairs({-1,1}) do
        piece("Arm"..s,s*1.46,.06,0,.84,2.05,1,steel)
        piece("Cuff"..s,s*1.46,.74,0,.94,.64,1.06,tint)
        piece("Leg"..s,s*.51,-1.85,0,.94,2.04,1,slate)
        piece("Boot"..s,s*.51,-2.6,-.08,.98,.58,1.18,ink)
        piece("Jet"..s,s*.58,.16,1.16,.48,1.58,.52,ink)
        piece("Fire"..s,s*.58,-1.75,1.16,.29,2.3,.29,tint,neon)
    end
    m.WorldPivot=C()
    return {model=m,parts=parts}
end
function Art.animate(rig,cf,p,t)
    local flying=p.mode=="flight"
    local stride=math.min(1,math.sqrt(p.vx^2+p.vz^2)/18)
    local swing=math.sin(t*11)*stride*.58
    for _,s in ipairs({-1,1}) do
        local arm=C(0,1,0)*A(flying and 2.6 or -s*swing,0,s*(flying and .18 or .04))*C(0,-1,0)
        local leg=C(0,-.83,0)*A(flying and -.18 or s*swing,0,0)*C(0,.83,0)
        for _,name in ipairs({"Arm","Cuff","Leg","Boot"}) do
            local a=rig.parts[name..s]
            a[1].CFrame=cf*((name=="Arm" or name=="Cuff") and arm or leg)*a[2]
        end
        local flame=rig.parts["Fire"..s][1]
        flame.Transparency=flying and .14 or 1
    end
    for name,a in pairs(rig.parts) do
        if not string.match(name,"^Arm%-?%d") and not string.match(name,"^Cuff") and not string.match(name,"^Leg") and not string.match(name,"^Boot") then a[1].CFrame=cf*a[2] end
    end
end
return Art
