local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("FlightLab")
local Sim=require(shared:WaitForChild("Sim"))
Players.CharacterAutoLoads=false
workspace.Gravity=0
local preview=workspace:FindFirstChild("EditorPreview")
if preview then preview:Destroy() end
local event=Instance.new("RemoteEvent")
event.Name="Flight"
local people={}
local studio=Run:IsStudio()
local epoch,elapsed,radius,paused=1,0,300,false
local function spawn(rec)
    rec.p=Sim.spawn(rec.side,Sim.gap(elapsed))
    rec.latest={}; rec.age=0; rec.ack=0
end
local function reset(t,r)
    elapsed,radius,epoch,paused=t,r,epoch+1,false
    for _,rec in pairs(people) do spawn(rec) end
end
local function add(player)
    if people[player] then return end
    local a,b=true,true
    for _,rec in pairs(people) do
        if rec.side==1 then a=false else b=false end
    end
    if not a and not b then player:Kick("INCURSION • This test supports 2 players.") return end
    local rec={side=a and 1 or -1,credit=50,adminAt=-5}
    people[player]=rec
    spawn(rec)
    if not a or not b then reset(0,radius) end
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(player) people[player]=nil end)
for _,pl in ipairs(Players:GetPlayers()) do add(pl) end
local function valid(x,lim) return type(x)=="number" and math.abs(x)<=lim end
event.OnServerEvent:Connect(function(player,e,seq,u)
    local rec=people[player]
    if not rec or rec.credit<1 or e~=epoch then return end
    rec.credit-=1
    if studio and type(seq)=="string" and os.clock()-rec.adminAt>.25 then
        rec.adminAt=os.clock()
        if seq=="reset" then reset(0,radius)
        elseif seq=="size" then reset(0,radius==300 and 400 or 300)
        elseif seq=="pause" and elapsed<600 then paused=not paused
        elseif seq=="seek" and valid(u,600) then reset(math.clamp(u,0,600),radius)
        elseif seq=="swap" then
            local count=0
            for _ in pairs(people) do count+=1 end
            if count==1 then rec.side=-rec.side; reset(elapsed,radius) end
        end
        return
    end
    if not valid(seq,1e9) or seq<=rec.ack or type(u)~="table" then return end
    if not (valid(u.forward,1) and valid(u.right,1) and valid(u.up,1)
        and valid(u.yaw,1e5) and valid(u.pitch,1.571)) then return end
    local prev=rec.latest
    rec.latest={forward=u.forward,right=u.right,up=u.up,yaw=u.yaw,pitch=u.pitch,
        fast=u.fast==true,jump=prev.jump or u.jump==true,fly=prev.fly or u.fly==true,
        guide=prev.guide or u.guide==true}
    rec.ack,rec.age=seq,0
end)
event.Parent=shared
local sendTimer,hold=0,0
Run.Heartbeat:Connect(function(dt)
    if not next(people) then return end
    if not paused then elapsed=math.min(600,elapsed+dt) end
    if elapsed>=600 then
        hold+=dt
        if hold>=6 then hold=0; reset(0,radius) end
    else hold=0 end
    sendTimer+=dt
    local send=sendTimer>=1/20
    if send then sendTimer%=1/20 end
    local states={}
    for pl,rec in pairs(people) do
        rec.credit=math.min(50,rec.credit+60*dt)
        rec.age+=dt
        if rec.age>.4 then rec.latest={yaw=rec.p.yaw,pitch=rec.p.pitch} end
        local u=rec.latest
        Sim.advance(rec.p,u,math.min(dt,.1),elapsed,radius)
        u.fly,u.guide,u.jump=false,false,false
        if send then
            table.insert(states,{id=pl.UserId,p=rec.p,ack=rec.ack})
        end
    end
    if send then event:FireAllClients(epoch,elapsed,radius,paused,states) end
end)
