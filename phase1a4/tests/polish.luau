local S=require("../shared/Sim")
local function close(a,b,e) assert(math.abs(a-b)<(e or 1e-5),tostring(a).." vs "..tostring(b)) end
local views,landings,poseChecks=0,0,0
for _,r in ipairs({300,400}) do
    for _,side in ipairs({1,-1}) do
        for _,d in ipairs({120,720,2200}) do
            -- Ground, near mountain, and airborne views. The path and eye must clear both planets.
            for _,z in ipairs({0,100,r-8}) do
                local focus=S.worldPosition(S.v(5,S.height(5,z)+4.5,z),side,d)
                for _,yaw in ipairs({0,.9,2,3.14,4.6}) do
                    for _,pitch in ipairs({-1.55,-.6,0,.15,.5,1,1.55}) do
                        local f=S.basis(S.v(0,side,0),yaw)
                        local look=S.add(S.mul(f,math.cos(pitch)),S.v(0,side*math.sin(pitch),0))
                        for _,zoom in ipairs({6,14,34}) do
                            local eye=S.sub(focus,S.mul(look,zoom))
                            local fixed,t=S.cameraClip(focus,eye,d,r,.85)
                            assert(t>=0 and t<=1)
                            for _,world in ipairs({1,-1}) do
                                assert(S.clearance(fixed,world,d,r)>=.85-1e-5)
                            end
                            for k=0,10 do
                                local q=S.add(focus,S.mul(S.sub(fixed,focus),k/10))
                                assert(S.clearance(q,1,d,r)>=.85-.001 and S.clearance(q,-1,d,r)>=.85-.001)
                            end
                            views+=1
                        end
                    end
                end
            end
            -- Full-thrust surface contact, with no manual toggle, on both world surfaces.
            for _,target in ipairs({side,-side}) do
                local p=S.spawn(side,d,3,0,r)
                p.mode="flight";p.pos=S.worldPosition(S.v(80,S.height(80,120)+50,120),target,d)
                p.vel=S.v(0,-target*160,0);p.flightUp=S.v(0,side,0)
                for _=1,180 do
                    S.step(p,{up=-target*side},1/90,d,r,d)
                    if p.mode=="ground" then break end
                end
                assert(p.mode=="ground" and p.side==target and p.arrivals==(target==side and 0 or 1))
                close(S.clearance(p.pos,target,d,r),p.root)
                landings+=1
            end
        end
        -- Look up and down with W; release from hover under gravity must fall quickly.
        for _,pitch in ipairs({-1,-.5,0,.5,1}) do
            local p=S.spawn(side,2200,3,0,r)
            p.mode="flight";p.pos=S.v(0,0,0)
            for _=1,60 do S.step(p,{forward=1,pitch=pitch},1/60,2200,r,2200) end
            assert(math.abs(S.mag(p.vel)-185)<13)
            close(p.vel.y*side/S.mag(p.vel),math.sin(pitch),.001)
            local before=S.mag(p.vel)
            S.step(p,{},1/60,2200,r,2200)
            assert(S.mag(p.vel)<before and S.mag(p.vel)>before*.90)
            -- Flight body orientation is valid at arbitrary pitch, direction and speed.
            local front,right,up=S.bodyBasis(p,2200)
            close(S.mag(front),1);close(S.mag(right),1);close(S.mag(up),1)
            close(S.dot(front,right),0);close(S.dot(front,up),0);close(S.dot(right,up),0)
            assert(S.dot(S.cross(front,up),right)>.9999)
            poseChecks+=1
            if math.abs(pitch)<.01 then
                assert(S.dot(up,S.norm(p.vel))>.95)
            end
        end
        local p=S.spawn(side,2200,3,0,r)
        p.mode="flight";p.pos=S.worldPosition(S.v(80,S.height(80,120)+72+3,120),side,2200)
        local elapsed=0
        while elapsed<2 and p.mode~="ground" do
            S.step(p,{toggle=elapsed==0},1/120,2200,r,2200)
            elapsed+=1/120
        end
        assert(p.mode=="ground" and elapsed<.8,elapsed)
        p=S.spawn(side,2200,3,0,r);p.mode="flight";p.pos=S.v(0,0,0);p.vel=S.v(24,12,0)
        S.step(p,{toggle=true},1/60,2200,r,2200)
        close(p.vel.x,24);close(p.vel.y,12)
        -- Taking off while standing should not be mistaken for an impact.
        p=S.spawn(side,2200,3,0,r)
        S.step(p,{toggle=true},1/60,2200,r,2200)
        for _=1,90 do S.step(p,{},1/90,2200,r,2200) end
        assert(p.mode=="flight" and S.clearance(p.pos,side,2200,r)>p.root)
    end
end
print("PASS",views,"camera paths;",landings,"automatic touchdowns;",poseChecks,"orthonormal flight poses; pitch, drift, gravity and takeoff")
