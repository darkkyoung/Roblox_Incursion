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
    p.CanQuery=false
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

local function wedge(parent,name,cf,size,color)
    local w=Instance.new("WedgePart")
    w.Name=name;w.Anchored=true;w.CanCollide=false;w.CanTouch=false;w.CanQuery=false
    w.Size=size;w.CFrame=cf;w.Color=color;w.Material=M.SmoothPlastic
    w.CastShadow=false;w.Parent=parent
end
local function triangle(m,a,b,c,color)
    local ab,ac,bc=b-a,c-a,c-b
    local ab2,ac2,bc2=ab:Dot(ab),ac:Dot(ac),bc:Dot(bc)
    if ab2>ac2 and ab2>bc2 then c,a=a,c elseif ac2>bc2 and ac2>ab2 then a,b=b,a end
    ab,ac,bc=b-a,c-a,c-b
    if bc.Magnitude<.01 then return end
    local cross=ac:Cross(ab)
    if cross.Magnitude<.001 then return end
    local right=cross.Unit
    local back=bc.Unit
    local up=bc:Cross(right).Unit
    local h=math.max(.05,math.abs(ab:Dot(up)))
    local p=(a+b)*.5
    wedge(m,"Ocean",CFrame.fromMatrix(p,right,up,back),V(.35,h,math.max(.05,math.abs(ab:Dot(back)))),color)
    p=(a+c)*.5
    wedge(m,"Ocean",CFrame.fromMatrix(p,-right,up,-back),V(.35,h,math.max(.05,math.abs(ac:Dot(back)))),color)
end
function Art.planet(sim,r,side,low)
    local random=Random.new(810+side)
    local m=Instance.new("Model")
    m.Name=(side==1 and "AERIS" or "CINDER")..(low and "_Sky" or "")
    local tint=Art.tint(side)
    local R=sim.RADIUS
    local base=side==1 and rgb(89,157,86) or rgb(105,161,82)
    block(m,"Globe",V(2*R,2*R,2*R),C(0,-R,0),base,M.SmoothPlastic,Enum.PartType.Ball)
    -- Native sphere gives exact continuous hill geometry. Blue ocean panels
    -- cover the other latitudes; the playable cap remains a smooth green sphere.
    local rows=low and 12 or 24
    local function point(theta,lon)
        local rad=R+(low and 15 or 3.2)
        return V(rad*math.sin(theta)*math.cos(lon),rad*math.cos(theta)-R,rad*math.sin(theta)*math.sin(lon))
    end
    for j=1,rows do
        local a,b=(j-1)*pi/rows,j*pi/rows
        local t=(a+b)*.5
        if a>math.asin(r/R)+.06 then
            local n=math.max(8,math.ceil(2*rows*math.sin(t)))
            for k=0,n-1 do
                local l1,l2=k*2*pi/n,(k+1)*2*pi/n
                local lon=(l1+l2)*.5
                local noise=math.noise(math.cos(lon)*2.8+side*3,math.sin(lon)*2.8,t*1.2)
                if noise<.13 or b>pi-.2 then
                    local color=b>pi-.2 and rgb(210,229,240) or rgb(22,99+math.floor(23*math.sin(t*3+lon)),174)
                    local p,q,u,w=point(a,l1),point(a,l2),point(b,l1),point(b,l2)
                    triangle(m,p,q,u,color);triangle(m,q,w,u,color)
                end
            end
        end
    end
    if not low then
        local function mount(x,z)
            local y=sim.height(x,z)
            local up=V(x,y+R,z).Unit
            local forward=(V(0,0,-1)-up*up:Dot(V(0,0,-1))).Unit
            return CFrame.fromMatrix(V(x,y,z),forward:Cross(up),up,-forward)
        end
        local function place(x,z,fn)
            local sub=Instance.new("Model");sub.Name="Feature";fn(sub)
            sub.WorldPivot=C()
            sub:PivotTo(mount(x,z))
            sub.Parent=m
        end
        for _,a in ipairs(sim.nodes(r)) do
            place(a[1]*side,a[2],function(sub)
                if a[5]=="CORE" then beacon(sub,0,0,tint) else mine(sub,0,0,a[5]=="CRYSTAL",random) end
            end)
        end
        place(0,68,function(sub)
            disc(sub,"Pad",C(0,.22,0),14,.44,ink)
            disc(sub,"Pad",C(0,.47,0),13,.08,tint,neon)
            disc(sub,"Pad",C(0,.53,0),12.5,.08,slate)
        end)
        for k=0,95 do
            local a=k*2*pi/96
            local x,z=r*math.cos(a),r*math.sin(a)
            block(m,"CapMarker",V(1.15,2.5,1.15),mount(x,z)*C(0,1.2,0),tint,neon)
        end
    end
    m.WorldPivot=C(0,-R,0) -- all distances and scale are measured from sphere centre
    return m
end
function Art.pose(sim,side,d)
    local c=sim.center(side,d)
    return C(c.x,c.y,c.z)*A(0,0,side==1 and 0 or pi)
end
return Art
