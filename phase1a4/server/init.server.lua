local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("PlanetLab")
local S=require(shared:WaitForChild("Sim"))
Players.CharacterAutoLoads=false
workspace.Gravity=S.GRAVITY
local floors={}
local function stageGround(r)
    local Art=require(shared:WaitForChild("Art"))
    for _,side in ipairs({1,-1}) do
        local old=floors[side]
        floors[side]=Art.collision(S,r,side)
        floors[side].Parent=workspace
        if old then old:Destroy() end
    end
end
stageGround(300)
local preview=workspace:FindFirstChild("EditorPreview")
if preview then preview:Destroy() end
local event=Instance.new("RemoteEvent")
event.Name="State"
local people={}
local epoch,elapsed,radius,paused=1,0,300,false
local hold=0
local function vec(a) return Vector3.new(a.x,a.y,a.z) end
-- The two static walking surfaces each have their own +Y for the native Humanoid.
-- Flight, gravity and the network use one canonical pair of approaching planets.
local function toStage(side,gap)
    return CFrame.new(side*S.STAGE,gap/2,0)*CFrame.Angles(0,0,side==1 and 0 or math.pi)
end
local function pose(p,gap,rec,dt)
    local f,right,up=S.bodyBasis(p,gap)
    local target=CFrame.fromMatrix(Vector3.zero,vec(right),vec(up),-vec(f))
    rec.bodyRotation=rec.bodyRotation and rec.bodyRotation:Lerp(target,1-math.exp(-dt*10)) or target
    return toStage(p.stage,gap)*CFrame.new(vec(p.pos))*rec.bodyRotation
end
local function land(rec)
    local p,hr=rec.p,rec.hr
    p.stage=p.side;rec.bodyRotation=nil
    if not hr or not hr.Parent then return end
    local gap=S.gap(elapsed)
    local localPos=S.localPosition(p.pos,p.side,gap)
    local pad=localPos.x^2+(localPos.z-S.SPAWN_Z)^2<15^2 and .36 or 0
    local y=S.height(localPos.x,localPos.z)+p.root+pad+.12
    hr.CFrame=CFrame.new(p.side*S.STAGE+localPos.x,y,localPos.z)*CFrame.Angles(0,p.yaw,0)
    hr.Anchored=false
    hr.AssemblyLinearVelocity=Vector3.zero
    hr.AssemblyAngularVelocity=Vector3.zero
    rec.hum.AutoRotate=true
    rec.hum.WalkSpeed=S.WALK
    p.native=true
end
local function spawn(rec)
    rec.p=S.spawn(rec.side,S.gap(elapsed),rec.root or S.ROOT,(rec.p and rec.p.life or 0)+1,radius)
    rec.latest={};rec.ack=0;rec.age=0
    land(rec)
end
local function reset(t,r)
    if radius~=r then stageGround(r) end
    elapsed,radius,epoch,paused,hold=t,r,epoch+1,false,0
    for _,rec in pairs(people) do spawn(rec) end
end
local function prepare(pl,rec,char)
    local hr=char:WaitForChild("HumanoidRootPart",10)
    local hum=char:WaitForChild("Humanoid",10)
    if not hr or not hum or people[pl]~=rec or char~=pl.Character then return end
    local function updateHip()
        if rec.hr~=hr then return end
        local leg=char:FindFirstChild("Left Leg")
        local hip=hum.RigType==Enum.HumanoidRigType.R6 and (leg and leg.Size.Y or 2) or hum.HipHeight
        rec.root=math.clamp(hr.Size.Y/2+hip,2,6)
        rec.p.root=rec.root
    end
    rec.hr,rec.hum,rec.dead=hr,hum,false
    updateHip()
    hum:GetPropertyChangedSignal("HipHeight"):Connect(updateHip)
    hum.Died:Connect(function()
        if people[pl]~=rec or pl.Character~=char then return end
        rec.hr,rec.hum,rec.dead=nil,nil,true
        task.delay(1,function()
            if pl.Parent==Players and people[pl]==rec and rec.dead then pl:LoadCharacter() end
        end)
    end)
    spawn(rec)
end
local function sampleGround(rec,u,d)
    local p,hr=rec.p,rec.hr
    local a=hr.Position
    local x,z=a.X-p.side*S.STAGE,a.Z
    local h=a.Y-S.height(x,z)
    if x*x+z*z>(radius+4)^2 or h< -6 or h>65 or a.Y~=a.Y then
        land(rec)
        return false
    end
    local vel=hr.AssemblyLinearVelocity
    local dir=hr.CFrame.LookVector
    p.pos=S.worldPosition(S.v(x,a.Y,z),p.side,d)
    p.yaw=math.atan2(-dir.X,-dir.Z)
    p.vel=S.v(p.side*math.clamp(vel.X,-30,30),p.side*math.clamp(vel.Y,-80,80),math.clamp(vel.Z,-30,30))
    p.groundSpeed=math.sqrt(vel.X^2+vel.Z^2)
    rec.hum.WalkSpeed=u.fast and S.RUN or S.WALK
    if not u.toggle then return false end
    p.native=false
    rec.bodyRotation=nil
    hr.Anchored=true
    rec.hum.AutoRotate=false
    return true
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
    if not (valid(u.forward,1) and valid(u.right,1) and valid(u.up,1) and valid(u.yaw,1e5) and valid(u.pitch or 0,1.56)) then return end
    local prev=rec.latest
    rec.latest={forward=u.forward,right=u.right,up=u.up,yaw=u.yaw,pitch=u.pitch or 0,fast=u.fast==true,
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
        local gap=S.gap(elapsed)
        if not rec.dead then
            local native=p.native
            if not native or sampleGround(rec,rec.latest,gap) then
                S.advance(p,rec.latest,math.min(dt,.1),elapsed,radius,native and elapsed or previous)
                if p.life~=oldLife and rec.hum and rec.hum.Health>0 then
                    rec.dead=true
                    rec.hr.Anchored=false
                    rec.hum.Health=0
                elseif p.mode=="ground" and S.onField(p.pos,p.side,gap,radius) then
                    land(rec)
                elseif rec.hr and rec.hr.Parent then
                    rec.hr.CFrame=pose(p,gap,rec,dt)
                end
            end
        end
        rec.latest.jump,rec.latest.toggle=false,false
        if send then table.insert(states,{id=pl.UserId,p=p,ack=rec.ack}) end
    end
    if send then event:FireAllClients(epoch,elapsed,radius,paused,states) end
end)
