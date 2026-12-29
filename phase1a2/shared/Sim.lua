-- CLI-compatible authoritative movement. World coordinates, spherical surfaces.
local S={DURATION=600,RADIUS=650,WALK=18,RUN=28,FLIGHT=185,GRAVITY=160,
    GRAVITY_RANGE=340,SWITCH_MARGIN=20,VOID_LIMIT=22,DEATH_DISTANCE=4900,ROOT=3,
    SEGMENTS={{0,2200},{120,1900},{360,1200},{480,720},{600,120}}}
local sqrt,clamp,min,max=math.sqrt,math.clamp,math.min,math.max
local function v(x,y,z) return {x=x,y=y,z=z} end
local function add(a,b) return v(a.x+b.x,a.y+b.y,a.z+b.z) end
local function sub(a,b) return v(a.x-b.x,a.y-b.y,a.z-b.z) end
local function mul(a,n) return v(a.x*n,a.y*n,a.z*n) end
local function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
local function cross(a,b) return v(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x) end
local function mag(a) return sqrt(dot(a,a)) end
local function norm(a,fallback) local m=mag(a);return m>1e-8 and mul(a,1/m) or fallback or v(0,1,0) end
local function toward(a,b,limit) local dif=sub(b,a);local m=mag(dif);return m>limit and add(a,mul(dif,limit/m)) or b end
S.v,S.add,S.sub,S.mul,S.dot,S.mag,S.norm=v,add,sub,mul,dot,mag,norm
function S.gap(t)
    t=clamp(t,0,600)
    for i=2,#S.SEGMENTS do
        local a,b=S.SEGMENTS[i-1],S.SEGMENTS[i]
        if t<=b[1] then return a[2]+(b[2]-a[2])*(t-a[1])/(b[1]-a[1]) end
    end
    return 120
end
function S.center(side,d) return v(0,-side*(S.RADIUS+d/2),0) end
function S.height(x,z) return sqrt(max(0,S.RADIUS^2-x*x-z*z))-S.RADIUS end
function S.nodes(r) return {{0,0,22,42,"CORE"},{-r*.48,r*.17,18,23,"IRON 01"},{r*.46,-r*.28,18,23,"IRON 02"},{-r*.12,-r*.55,18,26,"CRYSTAL"}} end
function S.nearest(pos,d,preferred)
    local a,b=mag(sub(pos,S.center(1,d)))-S.RADIUS,mag(sub(pos,S.center(-1,d)))-S.RADIUS
    if math.abs(a-b)<.001 then return preferred or 1,min(a,b) end
    if a<b then return 1,a else return -1,b end
end
-- Gravity ownership and the nearest collision surface are separate concepts.
-- Equal radii and symmetric centers put the bisector at y=0 even off-axis.
-- +1 is the lower planet; it yields at +20. The upper one yields at -20.
function S.gravitySide(pos,d,previous)
    local a=mag(sub(pos,S.center(1,d)))-S.RADIUS
    local b=mag(sub(pos,S.center(-1,d)))-S.RADIUS
    local hasA,hasB=a<=S.GRAVITY_RANGE,b<=S.GRAVITY_RANGE
    if not hasA and not hasB then return nil,min(a,b) end
    if not hasA then return -1,b end
    if not hasB then return 1,a end
    local side=previous
    if pos.y*previous>=S.SWITCH_MARGIN then side=-previous end
    return side,side==1 and a or b
end
function S.basis(up,yaw)
    -- North is tangent to the sphere, including polar regions.
    local ref=math.abs(up.z)>.95 and v(1,0,0) or v(0,0,-1)
    local right=norm(cross(ref,up))
    local forward=norm(cross(up,right))
    local c,s=math.cos(yaw),math.sin(yaw)
    return add(mul(forward,c),mul(right,-s)),add(mul(right,c),mul(forward,s))
end
function S.up(p,d)
    if p.mode=="flight" then return p.flightUp end
    local side=p.mode=="ground" and p.side or S.gravitySide(p.pos,d,p.side)
    if side then return norm(sub(p.pos,S.center(side,d))) end
    return p.flightUp
end
local function root(p) return S.RADIUS+(p.root or S.ROOT) end
function S.spawn(side,d,h,life)
    local n=norm(v(side*5,side*sqrt(S.RADIUS^2-68^2-25),68))
    local up=n
    local p={side=side,home=side,pos=add(S.center(side,d),mul(n,S.RADIUS+(h or S.ROOT))),
        vel=v(0,0,0),lastGround=side,mode="ground",root=h or S.ROOT,flightUp=up,yaw=0,void=0,
        life=life or 0,arrivals=0,groundSpeed=0}
    return p
end
local function surface(p,side,d,pos)
    local center=S.center(side,d)
    return add(center,mul(norm(sub(pos,center),p.flightUp),root(p)))
end
local function clearNodes(p,side,d,r,prior)
    -- The scenery has a fixed footprint in local cap coordinates.
    local center=S.center(side,d)
    local rel=sub(p.pos,center)
    if rel.y*side<=0 then return end
    local height=mag(rel)-root(p)
    for _,a in ipairs(S.nodes(r)) do
        local dx,dz=rel.x-a[1],rel.z-a[2]
        local dist=sqrt(dx*dx+dz*dz)
        if dist<a[3] and height<a[4]+1 then
            if prior then
                local old=sub(prior,center)
                local ox,oz=old.x-a[1],old.z-a[2]
                if sqrt(ox*ox+oz*oz)>=a[3] then p.pos=prior;p.vel=v(0,0,0);return end
            end
            if dist<.001 then dx,dz,dist=0,1,1 end
            local x,z=a[1]+dx*a[3]/dist,a[2]+dz*a[3]/dist
            local n=norm(v(x,side*sqrt(max(0,S.RADIUS^2-x*x-z*z)),z))
            p.pos=add(center,mul(n,root(p)+max(0,height)))
        end
    end
end
local function respawn(p,d)
    local fresh=S.spawn(p.home,d,p.root,p.life+1)
    fresh.arrivals=p.arrivals
    for k,x in pairs(fresh) do p[k]=x end
end
function S.step(p,i,dt,d,r,oldD)
    local oldSide=p.side
    local prior=p.pos
    p.yaw=i.yaw or p.yaw
    -- A supported player travels with the moving sphere. Others retain world velocity.
    if p.mode=="ground" then
        p.pos=add(p.pos,sub(S.center(p.side,d),S.center(p.side,oldD or d)))
    else
        -- Track the release target in flight without changing thrust or camera.
        p.side=S.gravitySide(p.pos,d,p.side) or p.side
    end
    local up=S.up(p,d)
    local f,b=i.forward or 0,i.right or 0
    local forward,right=S.basis(up,p.yaw)
    local move=add(mul(forward,f),mul(right,b))
    if i.toggle then
        if p.mode=="flight" then
            p.mode="fall"
        else
            p.flightUp=up
            p.mode="flight"
        end
    end
    if p.mode=="ground" then
        local speed=i.fast and S.RUN or S.WALK
        p.vel=mul(move,speed/max(1,mag(move)))
        p.groundSpeed=mag(p.vel)
        if i.jump then
            p.mode="fall";p.flightUp=up;p.vel=add(p.vel,mul(up,52))
        else
            local old=p.pos
            p.pos=surface(p,p.side,d,add(p.pos,mul(p.vel,dt)))
            clearNodes(p,p.side,d,r,old)
            p.void=0
            return
        end
    elseif p.mode=="flight" then
        -- Minecraft-style flight: look horizontally, Space up, Shift down.
        local command=add(move,mul(p.flightUp,i.up or 0))
        p.vel=toward(p.vel,mul(command,S.FLIGHT/max(1,mag(command))),650*dt)
    end
    p.groundSpeed=0
    -- Released flight uses ballistic, inertial movement in the gap.
    if p.mode=="fall" then
        local side=S.gravitySide(p.pos,d,p.side)
        if side then
            local pull=norm(sub(S.center(side,d),p.pos))
            p.vel=add(p.vel,mul(pull,S.GRAVITY*dt))
            local speed=mag(p.vel)
            if speed>310 then p.vel=mul(p.vel,310/speed) end
        end
    end
    p.pos=add(p.pos,mul(p.vel,dt))
    local side,h=S.nearest(p.pos,d,p.side)
    if h<=p.root then
        local n=norm(sub(p.pos,S.center(side,d)),p.flightUp)
        p.pos=surface(p,side,d,p.pos)
        p.vel=sub(p.vel,mul(n,min(0,dot(p.vel,n))))
        if p.mode=="fall" then
            if p.lastGround and side~=p.lastGround then p.arrivals+=1 end
            p.mode,p.side,p.flightUp="ground",side,n
            p.lastGround=side
            p.groundSpeed=0
        end
    end
    if p.mode=="ground" then
        clearNodes(p,p.side,d,r,nil)
    elseif h<S.GRAVITY_RANGE then
        clearNodes(p,side,d,r,prior)
    end
    -- Commit crossings made during this substep before publishing a snapshot.
    if p.mode~="ground" then p.side=S.gravitySide(p.pos,d,p.side) or p.side end
    if h>S.GRAVITY_RANGE then p.void+=dt else p.void=0 end
    if p.void>=S.VOID_LIMIT or mag(p.pos)>S.DEATH_DISTANCE then respawn(p,d) end
    if p.mode=="ground" and not p.lastGround then p.lastGround=oldSide end
end
function S.advance(p,i,dt,t,r,previous)
    local n=max(1,math.ceil(dt*90))
    local start=previous or t-dt
    for k=1,n do
        S.step(p,i,dt/n,S.gap(start+(t-start)*k/n),r,S.gap(start+(t-start)*(k-1)/n))
        if k==1 and (i.toggle or i.jump) then i=table.clone(i);i.toggle,i.jump=false,false end
    end
end
return S
