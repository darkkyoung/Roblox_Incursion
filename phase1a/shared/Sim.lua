-- A and B share one coordinate system. side = +1 for the lower world.
-- Ground height is relative to the moving cap. Flight y is inertial.
local S = {DURATION=600, RADIUS=650, WALK=18, RUN=28, GRAVITY=160, CRUISE=185,
    BOOST=285, TURN=1, SEGMENTS={{0,2200},{120,1900},{360,1200},{480,720},{600,120}}}
local sqrt, min, max = math.sqrt, math.min, math.max
local function length(x,z) return sqrt(x*x+z*z) end
local function approach(a,b,n) return a+math.clamp(b-a,-n,n) end
function S.gap(t)
    t=math.clamp(t,0,600)
    for i=2,#S.SEGMENTS do
        local a,b=S.SEGMENTS[i-1],S.SEGMENTS[i]
        if t<=b[1] then return a[2]+(b[2]-a[2])*(t-a[1])/(b[1]-a[1]) end
    end
    return 120
end
function S.depth(r) return sqrt(S.RADIUS^2-r^2) end
function S.nodes(r)
    return {{0,0,22,42,"CORE"},{-r*.48,r*.17,18,23,"IRON 01"},
        {r*.46,-r*.28,18,23,"IRON 02"},{-r*.12,-r*.55,18,26,"CRYSTAL"}}
end
local nodes={[300]=S.nodes(300),[400]=S.nodes(400)}
function S.spawn(side,d)
    return {x=side*5,z=68,y=side*(3-d/2),side=side,home=side,h=0,vy=0,
        vx=0,vz=0,yaw=0,pitch=0,mode="ground",auto=false,target=side,
        clock=0,arrivals=0,turn=0,boost=false}
end
local function slide(p,r)
    for _,a in ipairs(nodes[r]) do
        local x,z=p.x-a[1],p.z-a[2]
        local m=length(x,z)
        if m<a[3] then
            if m<.001 then x,z,m=0,1,1 end
            p.x,p.z=a[1]+x*a[3]/m,a[2]+z*a[3]/m
        end
    end
    local m=length(p.x,p.z)
    if m>r-5 then p.x,p.z=p.x*(r-5)/m,p.z*(r-5)/m end
end
function S.step(p,i,dt,d,r)
    local side=p.side
    local up=i.up or 0
    p.clock+=dt
    p.boost=false
    if p.mode=="land" then
        p.turn=min(1,p.clock/S.TURN)
        local s=p.turn*p.turn*(3-2*p.turn)
        p.y=p.target*(3-d/2+p.from*(1-s))
        p.pitch=p.startPitch*(1-s)
        if p.turn>=1 then
            if side~=p.target then p.arrivals+=1 end
            p.side=p.target
            p.mode,p.clock,p.turn,p.h="ground",0,0,0
        end
        return
    end
    p.yaw=i.yaw or p.yaw
    p.pitch=i.pitch or 0
    if p.mode=="ground" and (i.fly or i.guide) then
        p.mode,p.target,p.clock,p.auto="flight",-side,0,i.guide==true
        p.vy=side*78
    elseif p.mode=="flight" then
        if i.guide then p.auto=not p.auto; p.target=-side end
        if i.fly then
            p.target=p.y>=0 and -1 or 1
            p.auto=true
        end
    end
    local f,b=i.forward or 0,i.right or 0
    local sy,cy=math.sin(p.yaw),math.cos(p.yaw)
    if p.mode=="ground" then
        local speed=(i.fast and S.RUN or S.WALK)/max(1,length(f,b))
        p.vx=(-sy*f+cy*b*side)*speed
        p.vz=(-cy*f-sy*b*side)*speed
        if i.jump and p.h==0 then p.vy=52 end
        p.h=max(0,p.h+p.vy*dt-S.GRAVITY*dt*dt/2)
        p.vy=p.h==0 and 0 or p.vy-S.GRAVITY*dt
        p.y=side*(3+p.h-d/2)
        p.x+=p.vx*dt
        p.z+=p.vz*dt
        slide(p,r)
        return
    end
    local speed=i.fast and S.BOOST or S.CRUISE
    p.boost=i.fast==true
    local cf=f*math.cos(p.pitch)
    local x,y,z=-sy*cf+cy*b*side,side*(up+f*math.sin(p.pitch)),-cy*cf-sy*b*side
    local scale=speed/max(1,sqrt(x*x+y*y+z*z))
    x,y,z=x*scale,y*scale,z*scale
    if p.auto then
        -- A guided trip still crosses every intervening point.
        local dy=p.target*(3-d/2)-p.y
        local dx=p.home*5-p.x
        local k=min(3,speed/max(1,sqrt(dx^2+(68-p.z)^2+dy*dy)))
        x,y,z=dx*k,dy*k,(68-p.z)*k
    elseif p.clock<.28 then
        y=side*max(75,y*side)
    end
    local accel=dt*530
    p.vx,p.vy,p.vz=approach(p.vx,x,accel),approach(p.vy,y,accel),approach(p.vz,z,accel)
    local mag=sqrt(p.vx^2+p.vy^2+p.vz^2)
    if mag>speed then
        p.vx,p.vy,p.vz=p.vx*speed/mag,p.vy*speed/mag,p.vz*speed/mag
    end
    local prevX,prevZ=p.x,p.z
    p.x+=p.vx*dt; p.y+=p.vy*dt; p.z+=p.vz*dt
    local radial=length(p.x,p.z)
    local lim=r+160
    if radial>lim then p.x,p.z=p.x*lim/radial,p.z*lim/radial end
    local near=p.y>0 and -1 or 1
    local height=d/2+near*p.y-3
    local onCap=radial<=r-5
    local clearance=0
    for _,a in ipairs(nodes[r]) do
        if length(p.x-a[1],p.z-a[2])<a[3] then
            -- Block a lateral entry instead of jumping up onto the roof.
            if height<a[4]+3 and length(prevX-a[1],prevZ-a[2])>=a[3] then
                p.x,p.z=prevX,prevZ
                p.vx,p.vz=0,0
            else
                clearance=a[4]+3
            end
        end
    end
    if not onCap then clearance=12 end
    if height<clearance then
        p.y=near*(3+clearance-d/2)
        if p.vy*near<0 then p.vy=0 end
        height=clearance
    end
    if p.clock>.26 and clearance==0 and height<=32 and
        ((p.auto and p.target==near and length(p.x-p.home*5,p.z-68)<2)
          or (not p.auto and (near~=side or up<0 or height<=1) and p.vy*near<=0)) then
        p.mode,p.clock,p.target,p.turn,p.auto="land",0,near,0,false
        p.from,p.startPitch=height,p.pitch
        p.vx,p.vy,p.vz=0,0,0
    end
end
function S.advance(p,i,dt,t,r)
    local n=math.max(1,math.ceil(dt*90))
    for k=1,n do
        S.step(p,i,dt/n,S.gap(t-dt+dt*k/n),r)
        if k==1 and (i.fly or i.guide or i.jump) then
            i=table.clone(i); i.fly,i.guide,i.jump=false,false,false
        end
    end
end
return S
