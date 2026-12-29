-- CLI-compatible authoritative movement. World coordinates, spherical surfaces.
local S={DURATION=600,RADIUS=1500,MEADOW_RADIUS=6500,STAGE=12000,SPAWN_Z=138,WALK=18,RUN=28,FLIGHT=185,GRAVITY=160,FALL_GRAVITY=280,FALL_MAX=460,FLIGHT_RESPONSE=.36,FLIGHT_DRAG=.32,
    GRAVITY_RANGE=340,SWITCH_MARGIN=20,VOID_LIMIT=10,SAFE_PADDING=340,ROOT=3,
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
S.v,S.add,S.sub,S.mul,S.dot,S.mag,S.norm=v,add,sub,mul,dot,mag,norm
S.cross=cross
function S.gap(t)
    t=clamp(t,0,600)
    for i=2,#S.SEGMENTS do
        local a,b=S.SEGMENTS[i-1],S.SEGMENTS[i]
        if t<=b[1] then return a[2]+(b[2]-a[2])*(t-a[1])/(b[1]-a[1]) end
    end
    return 120
end
function S.center(side,d) return v(0,-side*(S.RADIUS+d/2),0) end
-- The visible sphere, the siege meadow and the playable space have independent radii.
function S.height(x,z) return -(x*x+z*z)/(2*S.MEADOW_RADIUS) end
function S.nodes(r)
    return {{0,0,22,42,"CORE"},{-r*.61,-r*.39,18,23,"IRON 01"},
        {r*.56,r*.56,18,23,"IRON 02"},{r*.64,-r*.42,18,26,"CRYSTAL"}}
end
function S.ridge(theta)
    return clamp(35+10*math.sin(3*theta+.6)+7*math.sin(7*theta+.2)+5*math.sin(13*theta)+4*math.cos(21*theta),17,56)
end
function S.profile(r,t,theta)
    local inner=r+4
    local base=S.height(inner,0)
    local peak=S.ridge(theta)
    if t<=inner then return S.height(t,0) end
    local u=t-inner
    local detail=(math.sin(theta*19+u*.11)*2.1+math.cos(theta*11-u*.13)*1.7)
    local innerDetail=math.sin(math.pi*u/72)^2*detail
    if u<32 then return base+(peak-base)*.33*u/32+innerDetail end
    if u<72 then return base+(peak-base)*(.33+.67*(u-32)/40)+innerDetail end
    local y=math.sqrt(math.max(0,S.RADIUS^2-(inner+165)^2))-S.RADIUS
    if u<165 then return peak+(y-peak)*(u-72)/93+math.sin(math.pi*(u-72)/93)^2*detail end
    return math.sqrt(math.max(0,S.RADIUS^2-t*t))-S.RADIUS
end
function S.inside(pos,d)
    -- Distance to the segment joining planet centers, including both end caps.
    local dy=max(0,math.abs(pos.y)-(S.RADIUS+d/2))
    return pos.x^2+dy^2+pos.z^2<=(S.RADIUS+S.SAFE_PADDING)^2
end
function S.localPosition(pos,side,d)
    return v(side*pos.x,side*pos.y+d/2,pos.z)
end
function S.worldPosition(pos,side,d)
    return v(side*pos.x,side*(pos.y-d/2),pos.z)
end
function S.onField(pos,side,d,r)
    return side*pos.y+d/2 > -S.RADIUS and pos.x^2+pos.z^2<=(r+4)^2
end
function S.floorAt(pos,side,d,r)
    local t=sqrt(pos.x^2+pos.z^2)
    if t<=r+169 and side*pos.y+d/2 > -S.RADIUS then
        return S.profile(r,t,math.atan2(pos.z,pos.x*side))
    end
    return nil
end
function S.clearance(pos,side,d,r)
    local y=S.floorAt(pos,side,d,r)
    if y then return pos.y*side+d/2-y end
    return mag(sub(pos,S.center(side,d)))-S.RADIUS
end
function S.normal(pos,side,d,r)
    if S.onField(pos,side,d,r) then return norm(v(pos.x/S.MEADOW_RADIUS,side,pos.z/S.MEADOW_RADIUS)) end
    return norm(sub(pos,S.center(side,d)))
end
-- Shorten the view ray before either planet's surface. Include a near-plane
-- margin, and sample intermediate points for the mountain ring.
function S.cameraClip(focus,eye,d,r,padding)
    local ray=sub(eye,focus)
    local function safe(p)
        return S.clearance(p,1,d,r)>=padding and S.clearance(p,-1,d,r)>=padding
    end
    if not safe(focus) then
        local side=S.clearance(focus,1,d,r)<S.clearance(focus,-1,d,r) and 1 or -1
        local h=S.clearance(focus,side,d,r)
        focus=add(focus,mul(S.normal(focus,side,d,r),padding-h+.1))
        ray=sub(eye,focus)
    end
    local steps=math.clamp(math.ceil(mag(ray)/2),1,48)
    local last=0
    for k=1,steps do
        local t=k/steps
        if not safe(add(focus,mul(ray,t))) then
            local lo,hi=last,t
            for _=1,14 do
                local m=(lo+hi)*.5
                if safe(add(focus,mul(ray,m))) then lo=m else hi=m end
            end
            return add(focus,mul(ray,lo)),lo
        end
        last=t
    end
    return eye,1
end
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
    if side then return S.normal(p.pos,side,d,p.r or 300) end
    return p.flightUp
end
function S.look(p,d)
    local up=S.up(p,d)
    local f,right=S.basis(up,p.yaw)
    local pitch=p.pitch or 0
    return add(mul(f,math.cos(pitch)),mul(up,math.sin(pitch))),right
end
-- Orient an ordinary avatar's head-to-feet axis in the direction of flight.
-- The camera keeps its separate upright reference frame.
function S.bodyBasis(p,d)
    local up=S.up(p,d)
    local f,right=S.basis(up,p.yaw)
    if p.mode~="flight" then return f,right,up end
    local speed=mag(p.vel)
    local vertical=dot(p.vel,up)
    local planar=sub(p.vel,mul(up,vertical))
    local horizontal=mag(planar)
    local heading=norm(planar,f)
    local amount=clamp(speed/135,0,1)
    local angle=math.atan2(horizontal,vertical)*amount*.94
    local bodyUp=norm(add(mul(up,math.cos(angle)),mul(heading,math.sin(angle))))
    local front=norm(add(mul(heading,math.cos(angle)),mul(up,-math.sin(angle))))
    local r=norm(cross(front,bodyUp),right)
    -- A small roll follows lateral motion without flipping the camera.
    local bank=clamp(dot(p.vel,right)/S.FLIGHT,-1,1)*.22*amount
    front=norm(add(mul(front,math.cos(bank)),mul(r,math.sin(bank))))
    r=norm(cross(front,bodyUp),r)
    return front,r,bodyUp
end
local function root(p) return S.RADIUS+(p.root or S.ROOT) end
function S.spawn(side,d,h,life,r)
    local pos=S.worldPosition(v(5,S.height(5,S.SPAWN_Z)+(h or S.ROOT)+.35,S.SPAWN_Z),side,d)
    return {side=side,stage=side,native=false,home=side,pos=pos,r=r or 300,
        vel=v(0,0,0),lastGround=side,mode="ground",root=h or S.ROOT,
        flightUp=v(0,side,0),yaw=0,pitch=0,liftGrace=0,void=0,life=life or 0,arrivals=0,groundSpeed=0}
end
local function surface(p,side,d,pos)
    local floor=S.floorAt(pos,side,d,p.r)
    if floor then return v(pos.x,side*(floor+p.root-d/2),pos.z) end
    local center=S.center(side,d)
    return add(center,mul(norm(sub(pos,center),p.flightUp),root(p)))
end
local function clearNodes(p,side,d,r,prior)
    -- The scenery has a fixed footprint in local cap coordinates.
    local center=S.center(side,d)
    local rel=sub(p.pos,center)
    if rel.y*side<=0 then return end
    local height=S.clearance(p.pos,side,d,r)-p.root
    for _,a in ipairs(S.nodes(r)) do
        local dx,dz=rel.x-a[1]*side,rel.z-a[2]
        local dist=sqrt(dx*dx+dz*dz)
        if dist<a[3] and height<a[4]+1 then
            if prior then
                local old=sub(prior,center)
                local ox,oz=old.x-a[1]*side,old.z-a[2]
                if sqrt(ox*ox+oz*oz)>=a[3] then p.pos=prior;p.vel=v(0,0,0);return end
            end
            if dist<.001 then dx,dz,dist=0,1,1 end
            local x,z=a[1]*side+dx*a[3]/dist,a[2]+dz*a[3]/dist
            p.pos=v(x,side*(S.height(x,z)+p.root+max(0,height)-d/2),z)
        end
    end
end
local function respawn(p,d)
    local fresh=S.spawn(p.home,d,p.root,p.life+1,p.r)
    fresh.arrivals=p.arrivals
    for k,x in pairs(fresh) do p[k]=x end
end
function S.step(p,i,dt,d,r,oldD)
    p.r=r
    local oldSide=p.side
    local prior=p.pos
    p.yaw=i.yaw or p.yaw
    p.pitch=i.pitch or p.pitch or 0
    p.liftGrace=max(0,(p.liftGrace or 0)-dt)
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
            p.liftGrace=0
        else
            if p.mode=="ground" then
                -- A short lift avoids an immediate contact cancellation on takeoff.
                p.vel=add(p.vel,mul(up,26))
                p.pos=add(p.pos,mul(up,.65))
                p.liftGrace=.20
            end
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
        -- WASD follows mouse heading and pitch; Space and Shift remain vertical.
        local look=S.look(p,d)
        local command=add(add(mul(look,f),mul(right,b)),mul(p.flightUp,i.up or 0))
        local target=mul(command,S.FLIGHT/max(1,mag(command)))
        local tau=mag(command)>.001 and S.FLIGHT_RESPONSE or S.FLIGHT_DRAG
        p.vel=add(p.vel,mul(sub(target,p.vel),1-math.exp(-dt/tau)))
        if mag(command)<.001 and mag(p.vel)<.35 then p.vel=v(0,0,0) end
    end
    p.groundSpeed=0
    -- Released flight uses ballistic, inertial movement in the gap.
    if p.mode=="fall" then
        local side=S.gravitySide(p.pos,d,p.side)
        if side then
            local pull=mul(S.normal(p.pos,side,d,r),-1)
            p.vel=add(p.vel,mul(pull,S.FALL_GRAVITY*dt))
            local speed=mag(p.vel)
            if speed>S.FALL_MAX then p.vel=mul(p.vel,S.FALL_MAX/speed) end
        end
    end
    p.pos=add(p.pos,mul(p.vel,dt))
    local side,h=S.nearest(p.pos,d,p.side)
    if S.clearance(p.pos,side,d,r)<=p.root then
        local n=S.normal(p.pos,side,d,r)
        p.pos=surface(p,side,d,p.pos)
        p.vel=sub(p.vel,mul(n,min(0,dot(p.vel,n))))
        if p.mode=="fall" or (p.mode=="flight" and p.liftGrace<=0) then
            if p.lastGround and side~=p.lastGround then p.arrivals+=1 end
            p.mode,p.side,p.flightUp="ground",side,n
            p.pitch=0;p.liftGrace=0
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
    if S.inside(p.pos,d) then p.void=0 else p.void+=dt end
    if p.void+1e-8>=S.VOID_LIMIT then respawn(p,d) end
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
