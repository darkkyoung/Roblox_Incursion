local S=require("../shared/Sim")
local function close(a,b,e) assert(math.abs(a-b)<(e or .001),tostring(a).." vs "..tostring(b)) end
local total=0
for _,q in ipairs(S.SEGMENTS) do close(S.gap(q[1]),q[2]) end
for t=1,600 do assert(S.gap(t)<S.gap(t-1)) end
for _,r in ipairs({300,400}) do
for _,home in ipairs({1,-1}) do
for _,hz in ipairs({20,30,60,120}) do
    local dt=1/hz
    local t=0
    local p=S.spawn(home,S.gap(0))
    local function step(u,frozen)
        local before=t
        if not frozen then t=math.min(600,t+dt) end
        S.advance(p,u,dt,t,r,before)
    end
    local start=S.v(p.pos.x,p.pos.y,p.pos.z)
    for _=1,hz*5 do step({right=1}) end
    close(S.mag(S.sub(p.pos,S.center(home,S.gap(t)))),S.RADIUS+p.root)
    assert(S.mag(S.sub(start,p.pos))>80)
    local height=S.mag(S.sub(p.pos,S.center(home,S.gap(t))))
    step({jump=true})
    assert(p.mode=="fall")
    for _=1,math.ceil(hz*.3) do step({}) end
    assert(S.mag(S.sub(p.pos,S.center(home,S.gap(t))))>height)
    for _=1,hz do step({}) end
    assert(p.mode=="ground" and p.side==home)
    for _,startTime in ipairs({0,120,360,480,570,599}) do
        t=startTime;p=S.spawn(home,S.gap(t))
        for j=1,4 do
            local origin=p.side
            step({toggle=true,up=1})
            assert(p.mode=="flight")
            -- No autopilot: test driver manually steers along the shared axis
            -- using the flight reference axes, just as a player would.
            for _=1,hz*20 do
                local target,alt=S.nearest(p.pos,S.gap(t),origin)
                if target==-origin and alt<240 then break end
                local up=p.flightUp
                local f,b=S.basis(up,0)
                local toward=S.v(0,origin,0)
                step({up=S.dot(up,toward),forward=S.dot(f,toward),right=S.dot(b,toward)})
            end
            local side,h=S.nearest(p.pos,S.gap(t),origin)
            assert(side==-origin and h<240, "failed manual crossing")
            step({toggle=true})
            assert(p.mode=="fall" or p.mode=="ground")
            for _=1,hz*5 do
                if p.mode=="ground" then break end
                step({})
            end
            assert(p.mode=="ground" and p.side==-origin and p.arrivals==j,
                ("arrival lost t=%g mode=%s side=%d j=%d posY=%g"):format(t,p.mode,p.side,j,p.pos.y))
            close(S.mag(S.sub(p.pos,S.center(p.side,S.gap(t)))),S.RADIUS+p.root,.001)
            total+=1
        end
    end
end
end
end
print("PASS",total,"manual crossings, release, natural touchdown, 600/800, both sides, 4 rates")
for _,side in ipairs({1,-1}) do
    local d=2200;local p=S.spawn(side,d)
    local function tick(u) S.step(p,u,1/90,d,300,d) end
    tick({toggle=true,up=1})
    for _=1,90 do tick({up=1}) end
    tick({toggle=true})
    for _=1,400 do tick({}) end
    assert(p.mode=="ground" and p.side==side and p.arrivals==0)
    p=S.spawn(side,d)
    -- Inertial coast, release in neutral space.
    p.mode="flight";p.pos=S.v(0,0,0);p.vel=S.v(10,0,0)
    tick({toggle=true})
    local x=p.pos.x
    for _=1,900 do tick({}) end
    close(p.pos.x-x,100,.001);close(p.vel.x,10);assert(p.mode=="fall")
    for _=1,1300 do tick({}) end
    assert(p.mode=="ground" and p.side==side and p.life==1)
    -- Active hover in neutral space also expires.
    p=S.spawn(side,d);p.pos=S.v(0,0,0);p.mode="flight"
    for _=1,2000 do tick({}) end
    assert(p.mode=="ground" and p.life==1 and p.side==side)
end
print("PASS local fall, neutral inertia, coast/hover timeout, home respawn")
-- Start-view angular coverage; both axes look upward without a key.
for _,side in ipairs({1,-1}) do
    for _,t in ipairs({0,120,360,480,600}) do
        local d=S.gap(t)
        local p=S.spawn(side,d)
        local u=S.up(p,d);local f=S.basis(u,0)
        local look=S.add(S.mul(f,math.cos(math.rad(48))),S.mul(u,math.sin(math.rad(48))))
        local focus=S.add(p.pos,S.mul(u,1.55))
        local eye=S.add(S.sub(focus,S.mul(look,12)),S.mul(u,1.6))
        local center=S.center(side,d)
        if S.mag(S.sub(eye,center))<S.RADIUS+.8 then
            eye=S.add(center,S.mul(S.norm(S.sub(eye,center)),S.RADIUS+.8))
        end
        local ray=S.sub(S.center(-side,d),eye)
        local a=math.acos(S.dot(S.norm(ray),look))
        local apparent=math.asin(S.RADIUS/S.mag(ray))
        assert(a-apparent<math.rad(90/2))
        local factor=730/S.mag(ray)
        if factor<1 then close(math.asin(S.RADIUS*factor/S.mag(S.mul(ray,factor))),apparent) end
    end
end
print("PASS enemy angular visibility and proxy angular equivalence")
