"""Exercise the real server callbacks with a CLI event adapter, outside Studio."""
from pathlib import Path
import tempfile
import subprocess
root=Path(__file__).resolve().parents[2]
adapter=r'''
local function signal()
    local obj={}
    function obj:Connect(fn) self.fire=fn end
    return obj
end
local workspace={FindFirstChild=function() end}
local players={PlayerAdded=signal(), PlayerRemoving=signal(),GetPlayers=function() return {} end}
local heartbeat=signal()
local run={Heartbeat=heartbeat,IsStudio=function() return true end}
local shared={WaitForChild=function() return "../phase1a/shared/Sim" end}
local services={Players=players, RunService=run, ReplicatedStorage={WaitForChild=function() return shared end}}
local game={GetService=function(_,s) return services[s] end}
local snap
local remote={OnServerEvent=signal(),FireAllClients=function(_,...)
    local e,t,r,b,a=...
    local states={}
    for _,s in ipairs(a) do states[s.id]=table.clone(s.p) end
    snap={e=e,t=t,r=r,b=b,states=states}
end}
local Instance={new=function() return remote end}
local os={clock=function() return 10 end}
'''
checks=r'''
local a,b={UserId=1},{UserId=2}
local function step(n)
    for _=1,n do heartbeat.fire(1/60) end
end
players.PlayerAdded.fire(a)
step(60)
assert(snap.states[1].side==1 and snap.states[2]==nil)
local old=snap.e
players.PlayerAdded.fire(b)
step(10)
assert(snap.e~=old and snap.t<1 and snap.states[2].side==-1)
local function command(id,epoch,n,f)
    remote.OnServerEvent.fire(id,epoch,n,{forward=f,right=0,up=0,yaw=0,pitch=0,guide=true})
end
command(a,old,1,0)
command(b,snap.e,1,0/0)
step(10)
assert(snap.states[1].mode=="ground" and snap.states[2].mode=="ground")
command(a,snap.e,2,0)
command(b,snap.e,2,0)
step(60*15)
assert(snap.states[1].side==-1 and snap.states[2].side==1)
assert(snap.states[1].arrivals==1 and snap.states[2].arrivals==1)
remote.OnServerEvent.fire(a,snap.e,"size")
step(10)
assert(snap.r==400 and snap.states[1].side==1 and snap.states[2].side==-1)
local before=snap.e
step(60*600)
assert(snap.t==600 and snap.e==before)
step(60*7)
assert(snap.t<2 and snap.e~=before and snap.states[1].arrivals==0)
players.PlayerRemoving.fire(b)
step(10)
assert(not snap.states[2])
print("PASS simulated server: solo, join, stale/invalid input, simultaneous transfers, resize, 600s, restart, leave")
'''
with tempfile.TemporaryDirectory(dir=root) as temp:
    test=Path(temp)/'server.luau'
    test.write_text(adapter+(root/'phase1a/server/init.server.lua').read_text(encoding='utf8')+checks,encoding='utf8')
    subprocess.run(['luau',str(test)],check=True,cwd=root)
