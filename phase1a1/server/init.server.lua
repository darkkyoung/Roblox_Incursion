local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("PlanetLab")
local S=require(shared:WaitForChild("Sim"))
Players.CharacterAutoLoads=false
workspace.Gravity=0
local preview=workspace:FindFirstChild("EditorPreview")
if preview then preview:Destroy() end
local event=Instance.new("RemoteEvent")
event.Name="State"
local people={}
local epoch,elapsed,radius,paused=1,0,300,false
local hold=0
local function vec(a) return Vector3.new(a.x,a.y,a.z) end
local function pose(p,gap)
    local up=S.up(p,gap)
    local f,right=S.basis(up,p.yaw)
    return CFrame.fromMatrix(vec(p.pos),vec(right),vec(up),-vec(f))
end
local function spawn(rec)
    rec.p=S.spawn(rec.side,S.gap(elapsed),rec.root or S.ROOT,(rec.p and rec.p.life or 0)+1)
    rec.latest={};rec.ack=0;rec.age=0
    if rec.hr then rec.hr.CFrame=pose(rec.p,S.gap(elapsed)) end
end
local function reset(t,r)
    epoch,elapsed,radius,paused,hold=epoch+1,t,r,false,0
    for _,rec in pairs(people) do spawn(rec) end
end
local function prepare(pl,rec,char)
    local hr=char:WaitForChild("HumanoidRootPart",10)
    local hum=char:WaitForChild("Humanoid",10)
    if not hr or not hum or people[pl]~=rec or char~=pl.Character then return end
    rec.root=math.clamp(hr.Size.Y/2+(hum.RigType==Enum.HumanoidRigType.R6 and 2 or hum.HipHeight),2,6)
    rec.hr,rec.hum,rec.dead=hr,hum,false
    hr.Anchored=true
    hum.AutoRotate=false;hum.WalkSpeed=0;hum.JumpPower=0
    hum.PlatformStand=true
    local function disable(obj)
        if obj:IsA("BasePart") then obj.CanCollide=false;obj.CanTouch=false;obj.CanQuery=false
        elseif obj.Name=="Animate" and obj:IsA("LocalScript") then obj.Disabled=true end
    end
    char.DescendantAdded:Connect(disable)
    for _,obj in ipairs(char:GetDescendants()) do disable(obj) end
    hum.Died:Connect(function()
        if people[pl]~=rec or pl.Character~=char then return end
        rec.hr,rec.hum,rec.dead=nil,nil,true
        task.delay(1,function()
            if pl.Parent==Players and people[pl]==rec then pl:LoadCharacter() end
        end)
    end)
    spawn(rec)
end
local function add(pl)
    if people[pl] then return end
    local a,b=true,true
    for _,rec in pairs(people) do
        if rec.side==1 then a=false else b=false end
    end
    if not a and not b then pl:Kick("INCURSION • 2 players maximum.");return end
    local rec={side=a and 1 or -1,credit=50,adminAt=-5}
    people[pl]=rec
    spawn(rec)
    pl.CharacterAdded:Connect(function(char) task.spawn(prepare,pl,rec,char) end)
    if pl.Character then task.spawn(prepare,pl,rec,pl.Character) else task.spawn(function() pl:LoadCharacter() end) end
    if not a or not b then reset(0,radius) end
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(pl) people[pl]=nil end)
for _,pl in ipairs(Players:GetPlayers()) do add(pl) end
local function valid(x,limit) return type(x)=="number" and math.abs(x)<=limit end
event.OnServerEvent:Connect(function(pl,e,seq,u)
    local rec=people[pl]
    if not rec or rec.credit<1 or e~=epoch then return end
    rec.credit-=1
    if Run:IsStudio() and type(seq)=="string" and os.clock()-rec.adminAt>.25 then
        rec.adminAt=os.clock()
        if seq=="reset" then reset(0,radius)
        elseif seq=="size" then reset(0,radius==300 and 400 or 300)
        elseif seq=="pause" and elapsed<600 then paused=not paused
        elseif seq=="seek" and valid(u,600) then reset(math.clamp(u,0,600),radius)
        elseif seq=="swap" then
            local count=0
            for _ in pairs(people) do count+=1 end
            if count==1 then rec.side=-rec.side;reset(elapsed,radius) end
        end
        return
    end
    if rec.dead or not valid(seq,1e9) or seq%1~=0 or seq<=rec.ack or type(u)~="table" then return end
    if not (valid(u.forward,1) and valid(u.right,1) and valid(u.up,1) and valid(u.yaw,1e5)) then return end
    local prev=rec.latest
    rec.latest={forward=u.forward,right=u.right,up=u.up,yaw=u.yaw,fast=u.fast==true,
        toggle=prev.toggle or u.toggle==true,jump=prev.jump or u.jump==true}
    rec.ack,rec.age=seq,0
end)
event.Parent=shared
local sendTimer=0
Run.Heartbeat:Connect(function(dt)
    if not next(people) then return end
    local previous=elapsed
    if not paused then elapsed=math.min(600,elapsed+dt) end
    if elapsed>=600 then
        hold+=dt
        if hold>=6 then reset(0,radius);previous=0 end
    end
    sendTimer+=dt
    local send=sendTimer>=.05
    if send then sendTimer%=.05 end
    local states={}
    for pl,rec in pairs(people) do
        rec.credit=math.min(50,rec.credit+60*dt)
        rec.age+=dt
        if rec.age>.4 then rec.latest={yaw=rec.p.yaw} end
        local p=rec.p
        local oldLife=p.life
        S.advance(p,rec.dead and {} or rec.latest,math.min(dt,.1),elapsed,radius,previous)
        if p.life~=oldLife and rec.hum and rec.hum.Health>0 then
            -- A space death is a real avatar death; simulation has already
            -- reserved the home spawn. CharacterAdded rebuilds the avatar.
            local hum=rec.hum
            rec.hr,rec.hum,rec.dead=nil,nil,true
            hum.Health=0
        end
        rec.latest.jump,rec.latest.toggle=false,false
        if rec.hr and rec.hr.Parent then
            rec.hr.CFrame=pose(p,S.gap(elapsed))
        end
        if send then table.insert(states,{id=pl.UserId,p=p,ack=rec.ack}) end
    end
    if send then event:FireAllClients(epoch,elapsed,radius,paused,states) end
end)
