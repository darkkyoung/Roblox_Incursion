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
    p.CanQuery=name=="Meadow" or name=="Tower" or name=="Foundation" or name=="Rock" or name=="Pad" or name=="Gantry"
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
    local color=crystal and rgb(133,111,255) or rgb(190,131,82)
    disc(m,"Pad",b*C(0,.35,0),16,.7,slate)
    spokes(11,function(turn,k)
        local h=random:NextNumber(5,10)
        block(m,"Rock",V(7,h,8),b*turn*C(0,h*.38,10)*A(.32,k*.1,.12),k%2==1 and steel or slate,M.Slate)
    end)
    spokes(7,function(turn,k)
        local h=random:NextNumber(11,crystal and 21 or 17)
        local t=b*turn*C(0,h*.45,5)*A(.16+k*.045,.6,0)
        block(m,"Rock",V(3.8,h,3.8),t,color,crystal and k%3==0 and neon or M.Metal)
        block(m,"Facet",V(2.65,2.65,2.65),t*C(0,h*.5,0)*A(.7,0,.75),color,crystal and neon or M.Metal)
    end)
end

local surfaceName,surfaceMat="Ocean",M.SmoothPlastic
local function wedge(parent,name,cf,size,color)
    local w=Instance.new("WedgePart")
    w.Name=surfaceName;w.Anchored=true;w.CanCollide=false;w.CanTouch=false;w.CanQuery=surfaceName=="Ridge"
    w.Size=size;w.CFrame=cf;w.Color=color;w.Material=surfaceMat
    w.CastShadow=surfaceName=="Ridge";w.Parent=parent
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
local function mount(S,x,z)
    local up=V(x/S.MEADOW_RADIUS,1,z/S.MEADOW_RADIUS).Unit
    local right=V(1,-x/S.MEADOW_RADIUS,0).Unit
    return CFrame.fromMatrix(V(x,S.height(x,z),z),right,up,right:Cross(up))
end
-- The same tangent tiles are used by the live Humanoid and the visual preview.
-- At 36 studs per tile the maximum corner error is under 0.051 stud.
local function tiles(m,S,r,physics)
    local size=36
    local n=math.ceil((r+24)/size)
    local grass=rgb(125,172,82)
    for ix=-n,n do
        for iz=-n,n do
            local x,z=ix*size,iz*size
            if x*x+z*z<=(r+31)^2 then
                local cf=mount(S,x,z)*C(0,-1.52,0)
                local delta=math.noise(x/180,z/180,.36)*9
                local tint=physics and grass or rgb(125+delta,172+delta,82+delta)
                local w=block(m,"Meadow",V(size+.34,3,size+.34),cf,tint,M.Grass)
                if physics then w.Transparency=1;w.CanCollide=true;w.CanQuery=true end
            end
        end
    end
end
function Art.collision(S,r,side)
    local m=Instance.new("Model");m.Name=side==1 and "WalkA" or "WalkB"
    tiles(m,S,r,true)
    local function solid(p)
        p.Transparency=1;p.CanCollide=true;p.CanQuery=true
    end
    for _,a in ipairs(S.nodes(r)) do
        local h=a[4]
        solid(disc(m,"Footprint",mount(S,a[1],a[2])*C(0,h/2-1,0),a[3]-1,h+2,slate))
    end
    solid(disc(m,"SpawnFloor",mount(S,0,S.SPAWN_Z)*C(0,-.08,0),14,.86,slate))
    spokes(96,function(t)
        solid(block(m,"RockFace",V((r+6)*pi/48+1,53,6),t*C(0,S.height(r,0)+21,r+5),slate))
    end)
    m.WorldPivot=C()
    m:PivotTo(C(side*S.STAGE,0,0))
    return m
end
local function land(m,S,r,side,low)
    local rand=Random.new(813)
    local tint=Art.tint(side)
    if not low then
        tiles(m,S,r,false)
        local function place(x,z,fn)
            local sub=Instance.new("Model");sub.Name="Feature";fn(sub)
            sub.WorldPivot=C();sub:PivotTo(mount(S,x,z));sub.Parent=m
        end
        for _,a in ipairs(S.nodes(r)) do
            place(a[1],a[2],function(sub)
                disc(sub,"Foundation",C(0,-.75,0),a[3]-.8,1.6,ink,M.Slate)
                if a[5]=="CORE" then beacon(sub,0,0,tint) else
                    local crystal=a[5]=="CRYSTAL"
                    mine(sub,0,0,crystal,rand)
                    if not crystal then
                        block(sub,"Gantry",V(2,13,2),C(-11,7,6),steel,M.Metal)
                        block(sub,"Gantry",V(9,1.5,2),C(-7,14,6),rgb(242,166,55),M.Metal)
                        block(sub,"Drill",V(1,6,1),C(-3,11,6),ink,M.Metal)
                    end
                end
            end)
        end
        place(0,S.SPAWN_Z,function(sub)
            disc(sub,"Pad",C(0,-.4,0),14,1.2,ink)
            disc(sub,"Pad",C(0,.22,0),13,.08,tint,neon)
            disc(sub,"Pad",C(0,.30,0),12.45,.10,slate)
            spokes(12,function(t)
                block(sub,"Guide",V(3,.06,.52),t*C(0,.37,11.6),tint,neon)
            end)
        end)
        -- Short tufts leave building footprints unobstructed.
        for k=1,320 do
            local a=rand:NextNumber(0,2*pi)
            local radius=rand:NextNumber(30,r-5)
            local x,z=radius*math.cos(a),radius*math.sin(a)
            if x*x+(z-S.SPAWN_Z)^2>250 then
                local cf=mount(S,x,z)*A(0,a,0)
                for j=-1,1 do
                    local h=rand:NextNumber(.22,.8)
                    block(m,"Fescue",V(.135,h,.12),cf*C(j*.17,h*.36,0)*A(.15,0,-j*.41),
                        j==1 and rgb(159,188,85) or rgb(80,132,66),M.Grass)
                end
            end
        end
    else
        surfaceName="FarMeadow";surfaceMat=M.Grass
        for i=0,47 do
            local a,b=i*2*pi/48,(i+1)*2*pi/48
            local t=r+4
            triangle(m,V(0,0,0),V(t*math.cos(a),S.height(t,0),t*math.sin(a)),V(t*math.cos(b),S.height(t,0),t*math.sin(b)),rgb(111,170,73))
        end
        disc(m,"Core",C(0,10,0),14,23,tint,neon)
    end
    -- Mountain foothills have several layers of rock and native Grass/Rock
    -- materials with the engine's detail maps. All heights come from Sim.
    local n=low and 48 or 64
    local function at(i,b)
        local a=i*2*pi/n
        local jitter=(b==0 or b==165) and 0 or 4*math.sin(i*2.399+b*.15)+2*math.cos(i*1.67-b*.23)
        if b==72 then jitter=0 end -- keep the real crest at its canonical radius
        local t=r+4+b+jitter
        return V(t*math.cos(a),S.profile(r,t,a),t*math.sin(a))
    end
    local function tone(c,k)
        return rgb(math.clamp(math.floor(c[1]*k+.5),0,255),math.clamp(math.floor(c[2]*k+.5),0,255),math.clamp(math.floor(c[3]*k+.5),0,255))
    end
    surfaceName="Ridge"
    local bands=low and {0,32,72,165} or {0,18,32,48,72,105,165}
    for i=0,n-1 do
        local a=i*2*pi/n
        for j=1,#bands-1 do
            local b0,b=bands[j],bands[j+1]
            local p,q,u,w=at(i,b0),at(i+1,b0),at(i,b),at(i+1,b)
            local detail=math.noise(math.cos(a)*4,math.sin(a)*4,j*.5)
            local stone=(b>=48 and b<=105 and detail>-.22) or (b>=32 and detail>.28)
            local function ridgeFacet(v1,v2,v3)
                local mid=(v1+v2+v3)/3
                local localNoise=math.noise(mid.X*.049,mid.Z*.049,mid.Y*.06)
                local rock=stone or (b>=32 and b<=132 and localNoise>.22)
                local color=rock and tone({116,120,122},.90+detail*.22+localNoise*.14)
                    or tone({103,151,70},.94+detail*.21+localNoise*.12)
                surfaceMat=rock and M.Rock or M.Grass
                triangle(m,v1,v2,v3,color)
            end
            ridgeFacet(p,q,u);ridgeFacet(q,w,u)
        end
    end
    -- Embedded angular boulders give the rocky slopes local geometric relief.
    -- Their points are seated into the same profile as the ridge.
    if not low then
        for i=0,47 do
            local a=i*2*pi/48+rand:NextNumber(-.04,.04)
            local t=r+4+rand:NextNumber(22,116)
            local x,z=t*math.cos(a),t*math.sin(a)
            local width=rand:NextNumber(6,14)
            local function floor(px,pz)
                return S.profile(r,math.sqrt(px*px+pz*pz),math.atan2(pz,px))
            end
            local y=floor(x,z)
            local apex=V(x+rand:NextNumber(-3,3),y+rand:NextNumber(2,5),z+rand:NextNumber(-3,3))
            local ring={}
            for k=1,7 do
                local angle=k*2*pi/7+a
                local rr=width*rand:NextNumber(.65,1.2)
                local px,pz=x+math.cos(angle)*rr,z+math.sin(angle)*rr
                ring[k]=V(px,floor(px,pz)-.85,pz)
            end
            surfaceMat=M.Rock
            for k=1,7 do
                local next=ring[k%7+1]
                triangle(m,ring[k],next,apex,tone({110,117,120},rand:NextNumber(.87,1.1)))
            end
        end
    end
    -- Double the longitude resolution of the old globe. Multi-octave 3D
    -- noise models contiguous ocean, shelves, land, dry regions and polar ice.
    -- Closely spaced latitude rings avoid the old oversized polygon faces.
    surfaceName="Globe";surfaceMat=M.SmoothPlastic
    local R=S.RADIUS
    local cols=low and 48 or 64
    local rows=low and 16 or 24
    local start=math.asin((r+169)/R)
    local function globe(i,j)
        local a=i*2*pi/cols
        local theta=start+(pi-start)*j/rows
        return V(R*math.sin(theta)*math.cos(a),R*math.cos(theta)-R,R*math.sin(theta)*math.sin(a))
    end
    local function climate(v)
        local x,y,z=v.X/R,(v.Y+R)/R,v.Z/R
        local shift=side==1 and 1.2 or -2.4
        local h=math.noise(x*2.8+shift,y*2.8,z*2.8)
            +.42*math.noise(x*6.1-7,y*6.1+shift,z*6.1)
            +.15*math.noise(x*14,y*14+6,z*14+shift)
        local grain=math.noise(x*12+1,y*12,z*12)
        local cold=math.abs(y)
        if cold>.89+grain*.09 and y<0 then
            surfaceMat=M.Glacier
            return tone({221,237,246},.95+.07*grain)
        elseif h>.045 then
            local dry=math.noise(x*5+6,y*5,z*5+shift)
            surfaceMat=low and M.SmoothPlastic or (h>.43 and M.Rock or dry>.18 and M.Sand or M.Grass)
            if h>.46 then return tone({141,147,132},.98+.17*grain) end
            if dry>.18 and cold<.7 then return tone({158,143,93},.94+grain*.19) end
            return tone({66,131,81},.92+math.clamp(h,0,.6)*.28+grain*.14)
        else
            surfaceMat=M.SmoothPlastic
            local shelf=math.max(0,1-math.abs(h-.045)/.25)
            return rgb(19+math.floor(19*shelf),75+math.floor(46*shelf+grain*8),137+math.floor(42*shelf+grain*12))
        end
    end
    local function facet(p,q,u)
        local c=climate((p+q+u)/3)
        triangle(m,p,q,u,c)
    end
    for i=0,cols-1 do
        for j=0,rows-1 do
            local p,q,u,w=globe(i,j),globe(i+1,j),globe(i,j+1),globe(i+1,j+1)
            facet(p,q,u)
            if j<rows-1 then facet(q,w,u) end
        end
    end
    -- Broken multi-width cloud ribbons, with adjacent soft blue/white facets.
    surfaceName="Cirrus";surfaceMat=M.SmoothPlastic
    for i=0,19 do
        local lon=i*2*pi/20
        local arc=start+.13+(i%6)*.35
        local function point(j,width)
            local a=lon+j*.055
            local t=math.min(pi-.10,arc+.065*math.sin(i+j*.65)+width)
            local rho=R+9
            return V(rho*math.sin(t)*math.cos(a),rho*math.cos(t)-R,rho*math.sin(t)*math.sin(a))
        end
        for j=0,7 do
            local width=.023+.016*math.sin(j*1.5+i)
            local p,q,u,w=point(j,0),point(j+1,0),point(j,width),point(j+1,width)
            if (j+i)%5~=0 then
                triangle(m,p,q,u,rgb(164,200,221))
                triangle(m,u,q,w,rgb(211,230,242))
            end
        end
    end
end
function Art.planet(S,r,side,low)
    local m=Instance.new("Model")
    m.Name=(side==1 and "AERIS" or "CINDER")..(low and "_Far" or "")
    land(m,S,r,side,low)
    m.WorldPivot=C()
    return m
end
function Art.pose(_,side,d) return C(0,-side*d/2,0)*A(0,0,side==1 and 0 or pi) end
return Art
