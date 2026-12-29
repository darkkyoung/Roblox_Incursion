local S=require("../shared/Sim")
local function close(a,b) assert(math.abs(a-b)<.00001) end
local cap=S.RADIUS+S.SAFE_PADDING
assert(cap==1840 and S.VOID_LIMIT==10)
for _,r in ipairs({300,400}) do
    assert(math.abs(S.height(r,0))<13)
    for i=0,359 do
        local theta=math.rad(i)
        local function at(t) return S.profile(r,t,theta) end
        close(at(r),S.height(r,0))
        assert(at(r+76)>15 and at(r+76)<=56)
        for _,t in ipairs({r+4,r+36,r+76,r+169}) do
            close(at(t-1e-6),at(t+1e-6))
        end
    end
    for _,side in ipairs({1,-1}) do
        for _,gap in ipairs({120,600,2200}) do
            local center=S.center(side,gap)
            local bottom=math.abs(center.y)+cap
            assert(S.inside(S.v(cap,0,0),gap))
            assert(not S.inside(S.v(cap+.01,0,0),gap))
            assert(S.inside(S.v(0,side*bottom,0),gap))
            assert(not S.inside(S.v(0,side*(bottom+.01),0),gap))
            for _,node in ipairs(S.nodes(r)) do
                local a=S.v(node[1],S.height(node[1],node[2]),node[2])
                local b=S.worldPosition(a,side,gap)
                close(S.mag(S.sub(a,S.localPosition(b,side,gap))),0)
                close(S.clearance(b,side,gap,r),0)
            end
            local p=S.spawn(side,gap,3,22,r)
            p.mode="flight"
            local function tick(n)
                for _=1,n do S.step(p,{},1/60,gap,r,gap) end
            end
            p.pos=S.v(cap+1,0,0)
            tick(599);assert(p.void>9.9 and p.life==22)
            p.pos=S.v(cap,0,0)
            tick(1);assert(p.void==0 and p.life==22)
            p.pos=S.v(cap+1,0,0)
            tick(599);assert(p.life==22)
            tick(1);assert(p.life==23 and p.stage==side and p.mode=="ground" and p.void==0)
        end
        local p=S.spawn(side,2200,3,77,r)
        p.mode="flight";p.pos=S.v(50,0,60)
        for k=1,600*60 do
            S.step(p,{},1/60,S.gap(k/60),r,S.gap((k-1)/60))
            assert(p.void==0 and p.life==77 and p.mode=="flight")
        end
    end
end
print("PASS meadow / ridge joins, local frames, capsule sides and ends, 600s safe flight, return, 10s timeout and home respawn")
