local S=require("../shared/Sim")
local abs=math.abs
local function close(a,b,eps) assert(abs(a-b)<(eps or .001),tostring(a).." vs "..tostring(b)) end
for _,v in ipairs(S.SEGMENTS) do close(S.gap(v[1]),v[2]) end
for t=1,600 do assert(S.gap(t)<S.gap(t-1)) end
local trips=0
for _,r in ipairs({300,400}) do
    for _,side in ipairs({1,-1}) do
        for _,hz in ipairs({20,30,60,120}) do
            local dt=1/hz
            local t=0
            local p=S.spawn(side,S.gap(0))
            local function step(i) t+=dt; S.advance(p,i,dt,t,r) end
            for j=1,hz do step({right=1}) end
            close(p.x,(5+18)*side)
            step({jump=true}); assert(p.h>0)
            for j=1,hz do step({}) end
            close(p.h,0)
            p.z=104
            for j=1,hz*23 do step({fast=true,right=1}) end
            close(math.sqrt(p.x^2+p.z^2),r-5)
            for _,start in ipairs({0,120,360,480,570,599}) do
                t=start
                p=S.spawn(side,S.gap(t))
                for j=1,4 do
                    local origin=p.side
                    local guided=j%2==0
                    step({guide=guided,fly=not guided,up=1})
                    local count=0
                    while p.mode~="ground" and count<20*hz do
                        local y=p.y
                        step({up=1,fast=j>=3})
                        assert(abs(p.y-y)<310*dt+.1)
                        count+=1
                    end
                    assert(p.mode=="ground" and p.side==-origin and p.arrivals==j,
                        ("trip failed t=%g mode=%s y=%g"):format(t,p.mode,p.y))
                    close(p.y,p.side*(3-S.gap(t)/2))
                    trips+=1
                end
            end
        end
    end
end
print("PASS",trips,"crossings, both gravities, 20/30/60/120 Hz, diameters 600/800")
-- Safe recovery, core collision, and approaches from away from the landing pad.
for _,r in ipairs({300,400}) do
    for _,side in ipairs({-1,1}) do
        for _,t in ipairs({0,480,600}) do
            local d=S.gap(t)
            local p=S.spawn(side,d)
            local function tick(u) S.step(p,u,1/90,d,r) end
            p.x=0
            for _=1,270 do tick({forward=1}) end
            close(p.z,22)
            p.x,p.z=-r*.55,-r*.62
            tick({guide=true})
            for _=1,1800 do tick({}) end
            assert(p.mode=="ground" and p.side==-side and p.arrivals==1)
            assert(abs(p.x-side*5)<2 and abs(p.z-68)<2)
            tick({fly=true})
            for _=1,55 do tick({}) end
            assert(p.mode=="flight" and not p.auto)
            tick({fly=true})
            for _=1,250 do tick({}) end
            assert(p.mode=="ground" and p.side==-side and p.arrivals==1)
        end
    end
end
print("PASS core, off-axis guidance and local landing at fixed gaps")
