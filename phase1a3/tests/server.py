"""CLI adapter for actual server callbacks (no Studio engine simulation)."""
from pathlib import Path
import subprocess,tempfile
root=Path(__file__).resolve().parents[2]
pre=r'''
local function signal()
    local t={}
    function t:Connect(f) self.fire=f end
    return t
end
local Vector3={zero={X=0,Y=0,Z=0}}
local CFrame={new=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},{__mul=function(a,b) return a end}) end,
    Angles=function() return {} end}
local rawRequire=require
local function require(path)
    if path=="Art" then return {collision=function() return {Destroy=function() end} end} end
    return rawRequire(path)
end
local workspace={FindFirstChild=function() end}
local players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {} end}
local run={Heartbeat=signal(),IsStudio=function() return true end}
local shared={WaitForChild=function(_,name) if name=="Art" then return "Art" end return "../phase1a3/shared/Sim" end}
local game={GetService=function(_,s)
    return ({Players=players,RunService=run,ReplicatedStorage={WaitForChild=function() return shared end}})[s]
end}
local snap
local remote={OnServerEvent=signal(),FireAllClients=function(_,...)
    local e,t,r,b,a=...
    local states={}
    for _,s in ipairs(a) do states[s.id]=table.clone(s.p) end
    snap={e=e,t=t,r=r,b=b,states=states}
end}
local Instance={new=function() return remote end}
local now=1
local os={clock=function() return now end}
local task={spawn=function() end}
'''
post=r'''
local a,b={UserId=1,CharacterAdded=signal()},{UserId=2,CharacterAdded=signal()}
local function step(n)
    for _=1,n do now+=1/60;run.Heartbeat.fire(1/60) end
end
players.PlayerAdded.fire(a)
step(60)
assert(snap.states[1].side==1 and not snap.states[2])
local old=snap.e
players.PlayerAdded.fire(b)
step(10)
assert(snap.e~=old and snap.states[2].side==-1)
local function send(player,e,n,toggle,up,f)
    remote.OnServerEvent.fire(player,e,n,{forward=f or 0,right=0,up=up or 0,yaw=0,toggle=toggle})
end
send(a,old,1,true,1)
send(b,snap.e,1,true,0,0/0)
step(10)
assert(snap.states[1].mode=="ground" and snap.states[2].mode=="ground")
send(a,snap.e,2,true,1)
send(b,snap.e,2,true,1)
step(6)
assert(snap.states[1].mode=="flight" and snap.states[2].mode=="flight")
local seq=3
local release={}
for _=1,600 do
    for _,pl in ipairs({a,b}) do
        local p=snap.states[pl.UserId]
        local side,h=S.nearest(p.pos,S.gap(snap.t),p.home)
        if side~=p.home and h<240 and not release[pl] then
            send(pl,snap.e,seq,true,0);release[pl]=true
        elseif not release[pl] then send(pl,snap.e,seq,false,1) end
    end
    seq+=1;step(3)
    if snap.states[1].mode=="ground" and snap.states[2].mode=="ground" and release[a] and release[b] then break end
end
assert(snap.states[1].side==-1 and snap.states[2].side==1)
assert(snap.states[1].arrivals==1 and snap.states[2].arrivals==1)
-- Replicated gravity source must remember opposite histories at the same point.
remote.OnServerEvent.fire(a,snap.e,"seek",564)
step(18)
local expected=1
for _,offset in ipairs({0,19.99,20,0,-19.99,-20}) do
    for _,pl in ipairs({a,b}) do
        local p=people[pl].p
        p.pos=S.v(0,p.home*offset,72)
        p.mode="flight";p.vel=S.v(0,0,0)
    end
    step(3)
    if offset==20 then expected=-1 end
    if offset==-20 then expected=1 end
    for _,pl in ipairs({a,b}) do
        local p=snap.states[pl.UserId]
        assert(p.side==expected*p.home)
    end
end
print("PASS two opposing gravity histories through replicated snapshots")
remote.OnServerEvent.fire(a,snap.e,"size")
step(15)
assert(snap.r==400 and snap.states[1].side==1 and snap.states[2].side==-1)
local e=snap.e
step(60*600)
assert(snap.t==600 and e==snap.e)
step(60*7)
assert(snap.t<2 and e~=snap.e)
players.PlayerRemoving.fire(b);step(10)
assert(not snap.states[2])
local rec=people[a]
local hr={Parent=true,Position={X=S.STAGE+10,Y=3,Z=130},AssemblyLinearVelocity=Vector3.zero,
    CFrame={LookVector={X=0,Z=-1}},Anchored=false}
rec.hr=hr;rec.hum={Health=100,AutoRotate=true}
rec.p.native=true
local d=S.gap(elapsed)
assert(not sampleGround(rec,{fast=true},d))
assert(rec.hum.WalkSpeed==28 and not hr.Anchored and rec.p.pos.x==10)
assert(sampleGround(rec,{toggle=true},d))
assert(hr.Anchored and not rec.p.native and not rec.hum.AutoRotate)
rec.p.side=-1
rec.p.pos=S.worldPosition(S.v(5,3,110),-1,d)
land(rec)
assert(hr.CFrame.X==-S.STAGE+5 and not hr.Anchored and rec.hum.AutoRotate and rec.p.native and rec.p.stage==-1)
print("PASS native sample, sprint, detachment, opposite ground handoff (mock rig)")
print("PASS solo, opponent join, epoch/input rejection, simultaneous free flight and release, resize, 600 seconds, restart, leave")
'''
with tempfile.TemporaryDirectory(dir=root) as temp:
    file=Path(temp)/'server.luau'
    file.write_text(pre+(root/'phase1a3/server/init.server.lua').read_text(encoding='utf8')+post,encoding='utf8')
    subprocess.run(['luau',str(file)],check=True,cwd=root)
