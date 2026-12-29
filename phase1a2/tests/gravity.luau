local S=require("../shared/Sim")
assert(S.SWITCH_MARGIN==20 and S.GRAVITY_RANGE==340)
local count=0
local function expect(pos,d,previous,want)
    local side,h=S.gravitySide(pos,d,previous)
    assert(side==want,("y=%.5f, gap=%g, was=%d, got=%s, want=%s"):format(
        pos.y,d,previous,tostring(side),tostring(want)))
    if side then
        assert(math.abs(h-(S.mag(S.sub(pos,S.center(side,d)))-S.RADIUS))<1e-6)
        assert(h<=340)
    else
        assert(h>340)
    end
    count+=1
    return side
end
for _,home in ipairs({1,-1}) do
    local function at(y,z) return S.v(0,home*y,z or 0) end
    for _,d in ipairs({120,300,600}) do
        for _,z in ipairs({0,72,155}) do
            local side=home
            for _=1,50 do
                for _,y in ipairs({-19.999,0,19.999,1,-1}) do
                    side=expect(at(y,z),d,side,home)
                end
            end
            side=expect(at(20,z),d,side,-home)
            for _,y in ipairs({24,19,0,-15,-19.999}) do
                side=expect(at(y,z),d,side,-home)
            end
            expect(at(-20,z),d,side,home)
        end
        -- Resting release from a hover: the initial acceleration, body up,
        -- current gravity source and eventual touchdown must agree.
        for _,y in ipairs({0,10,19.99,20,20.01}) do
            local p=S.spawn(home,d)
            p.mode="flight";p.pos=at(y,72)
            local desired=y<20 and home or -home
            local initialUp=p.flightUp
            S.step(p,{},1/90,d,300,d)
            assert(p.side==desired and S.up(p,d)==initialUp)
            S.step(p,{toggle=true},1/90,d,300,d)
            assert(p.mode=="fall" and p.side==desired)
            assert(p.vel.y*desired<0 and S.up(p,d).y*desired>0)
            for _=1,360 do
                if p.mode=="ground" then break end
                S.step(p,{},1/90,d,300,d)
            end
            assert(p.mode=="ground" and p.side==desired)
        end
    end
    -- 660 gap: only ten studs of the old field extend beyond the midpoint.
    expect(at(10),660,home,home)
    expect(at(10.01),660,home,-home)
    expect(at(0),680,home,home)
    expect(at(.01),680,home,-home)
    expect(at(0),681,home,nil)
    expect(at(10,600),600,home,nil)
    expect(at(20),2200,home,nil)
    -- Only the opposite field is valid at this lateral offset.
    expect(at(15,265),600,home,-home)
    -- Once crossed, returning to the exact middle retains the new source.
    local p=S.spawn(home,300)
    p.mode="flight";p.pos=at(21,72)
    S.step(p,{},1/90,300,300,300)
    assert(p.side==-home)
    p.pos=at(0,72)
    S.step(p,{toggle=true},1/90,300,300,300)
    assert(p.side==-home and p.vel.y*home>0)
    -- Momentum can carry a released player over the switching boundary.
    for _,rate in ipairs({20,30,60,120}) do
        local q=S.spawn(home,300)
        q.mode="flight";q.pos=at(10,72);q.vel=at(110)
        local changes=0
        for j=1,rate*3 do
            local last=q.side
            S.advance(q,{toggle=j==1},1/rate,564,300,564)
            if last~=q.side then changes+=1 end
            if q.mode=="ground" then break end
        end
        assert(changes==1 and q.side==-home and q.mode=="ground")
    end
end
print("PASS",count,"field checks; 30 hover releases; 8 inertial crossings; reverse, tie, thin and off-axis overlap")
