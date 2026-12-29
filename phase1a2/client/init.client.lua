local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Context=game:GetService("ContextActionService")
local Light=game:GetService("Lighting")
local GuiService=game:GetService("GuiService")
local me=Players.LocalPlayer
local shared=game:GetService("ReplicatedStorage"):WaitForChild("PlanetLab")
local S=require(shared:WaitForChild("Sim"))
local Art=require(script:WaitForChild("Art"))
local draw,toggleMenu=require(script:WaitForChild("Instruments")).create(Run:IsStudio(),S)
local event=shared:WaitForChild("State")
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local function vec(a) return V(a.x,a.y,a.z) end
local function plain(a) return S.v(a.X,a.Y,a.Z) end

Light.ClockTime=0;Light.Brightness=2
Light.Ambient=Color3.fromRGB(145,155,180)
Light.OutdoorAmbient=Color3.fromRGB(185,192,210)
Light.GlobalShadows=false
Light.FogStart=15000;Light.FogEnd=30000
local sky=Instance.new("Sky");sky.StarCount=3000;sky.CelestialBodiesShown=false;sky.Parent=Light
local preview=workspace:FindFirstChild("EditorPreview")
if preview then preview:Destroy() end
local near,far,shown,scaleCache={},{},{},{}
local rigs={}
local radius,epoch,elapsed,paused,count=0,-1,0,false,0
local mine=nil
local yaw,pitch,zoom,first,orbit=0,math.rad(48),12,false,false
local drift=V()
local seq,lastButton,interval,lastTap=0,0,0,-100
local jump,flightToggle=false,false
local smoothUp=nil

local function build(r)
    radius=r
    for _,side in ipairs({1,-1}) do
        if near[side] then near[side]:Destroy();far[side]:Destroy() end
        near[side]=Art.planet(S,r,side,false)
        far[side]=Art.planet(S,r,side,true)
        scaleCache[side]=nil;shown[side]=nil
    end
end
-- Far planets are world-space geometry viewed at identical angular size, but
-- drawn inside a safe distance. They never participate in gameplay/physics.
local function renderWorlds(cam,d)
    local eye=cam.CFrame.Position
    for _,side in ipairs({1,-1}) do
        local pose=Art.pose(S,side,d)
        local delta=pose.Position-eye
        -- The far shell is contained within ~1,100 studs of the camera.
        local useFar=delta.Magnitude-S.RADIUS>600
        local m=useFar and far[side] or near[side]
        local other=useFar and near[side] or far[side]
        if shown[side]~=m then
            other.Parent=nil;m.Parent=workspace;shown[side]=m
        end
        if useFar then
            local scale=math.min(1,730/delta.Magnitude)
            if not scaleCache[side] or math.abs(scale-scaleCache[side])>.0009 then
                m:ScaleTo(scale);scaleCache[side]=scale
            end
            m:PivotTo(C(eye+delta*scaleCache[side])*pose.Rotation)
        else
            m:PivotTo(pose)
        end
    end
end
local function resetView()
    yaw,pitch,zoom,orbit=0,math.rad(48),12,false
    drift=V();smoothUp=nil;lastTap=-100
end
event.OnClientEvent:Connect(function(e,t,r,frozen,states)
    if e<epoch then return end
    local fresh=e~=epoch
    epoch,elapsed,paused,count=e,t,frozen,#states
    if r~=radius then build(r) end
    local alive={}
    for _,a in ipairs(states) do
        local id,p=a.id,a.p
        alive[id]=true
        local rig=rigs[id] or {};rigs[id]=rig
        rig.state=p
        if fresh or not rig.pos or rig.life~=p.life then rig.pos=vec(p.pos) end
        rig.life=p.life
        if id==me.UserId then
            if fresh or not mine or mine.life~=p.life then
                resetView();mine=p;lastButton=0;jump,flightToggle=false,false
            elseif a.ack>=lastButton then
                local delta=vec(mine.pos)+drift-vec(p.pos)
                drift=delta.Magnitude<70 and delta or V()
                mine=p
            end
        end
    end
    for id in pairs(rigs) do if not alive[id] then rigs[id]=nil end end
end)
local times={One=0,Two=120,Three=360,Four=480,Five=600}
local commands={R="reset",T="size",Y="swap",P="pause"}
local function playing() return mine and not GuiService.MenuIsOpen and not Input:GetFocusedTextBox() end
-- Custom controls replace the default character controller; avatar appearance is unchanged.
Context:BindActionAtPriority("PlanetSpace",function(_,state)
    if state==Enum.UserInputState.Begin and playing() then
        local now=os.clock()
        if now-lastTap<=.32 then flightToggle=true;jump=false;lastTap=-100
        else jump=mine.mode=="ground";lastTap=now end
    end
    return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+50,Enum.KeyCode.Space)
Input.InputBegan:Connect(function(key,handled)
    if not playing() then return end
    local k=key.KeyCode.Name
    if k=="V" and not handled then first=not first;orbit=false
    elseif Run:IsStudio() then
        if k=="H" then toggleMenu()
        elseif k=="O" then orbit=not orbit
        elseif k=="C" then resetView()
        elseif times[k] then event:FireServer(epoch,"seek",times[k])
        elseif commands[k] then event:FireServer(epoch,commands[k]) end
    end
end)
Input.InputChanged:Connect(function(key,handled)
    if not handled and key.UserInputType==Enum.UserInputType.MouseWheel then
        zoom=math.clamp(zoom-key.Position.Z*2,6,28)
    end
end)
local function down(k) return playing() and Input:IsKeyDown(Enum.KeyCode[k]) and 1 or 0 end
local function avatar(id)
    if id==me.UserId then return me.Character end
    local p=Players:GetPlayerByUserId(id)
    return p and p.Character
end
local function poseAvatar(id,rig,p,pos,d,hide)
    local char=avatar(id)
    local hr=char and char:FindFirstChild("HumanoidRootPart")
    if not hr then return end
    local up=vec(S.up(p,d))
    local f,right=S.basis(plain(up),p.yaw)
    local rot=CFrame.fromMatrix(V(),vec(right),up,-vec(f))
    hr.CFrame=C(pos)*rot
    if rig.char~=char then
        rig.char=char;rig.parts={};rig.joints={}
        local function register(obj)
            if obj:IsA("BasePart") then table.insert(rig.parts,obj)
            elseif obj:IsA("Motor6D") then rig.joints[obj.Name]=obj end
        end
        for _,obj in ipairs(char:GetDescendants()) do register(obj) end
        char.DescendantAdded:Connect(function(obj) if rig.char==char then register(obj) end end)
    end
    if id==me.UserId then
        for _,part in ipairs(rig.parts) do if part.Parent then part.LocalTransparencyModifier=hide and 1 or 0 end end
    end
    -- Simple locomotion animates the ordinary R6/R15 joints.
    local stride=math.min(1,(p.groundSpeed or 0)/18)
    local s=math.sin(os.clock()*11)*stride*.58
    if p.mode=="flight" then s=0 end
    for _,key in ipairs({"LeftHip","RightHip","Left Hip","Right Hip","LeftShoulder","RightShoulder","Left Shoulder","Right Shoulder"}) do
        local joint=rig.joints[key]
        if joint then
            local sign=string.sub(key,1,4)=="Left" and 1 or -1
            local arm=string.find(key,"Shoulder")~=nil
            joint.Transform=A((arm and -1 or 1)*sign*s,0,0)
        end
    end
end
local function slerpUp(a,b,dt)
    local alpha=1-math.exp(-dt*9)
    local dot=math.clamp(a:Dot(b),-1,1)
    if dot>.999 then return b end
    local axis=a:Cross(b)
    if axis.Magnitude<.001 then
        axis=a:Cross(V(0,0,1))
        if axis.Magnitude<.001 then axis=a:Cross(V(1,0,0)) end
    end
    return CFrame.fromAxisAngle(axis.Unit,math.acos(dot)*alpha):VectorToWorldSpace(a).Unit
end
Run:BindToRenderStep("PlanetView",Enum.RenderPriority.Camera.Value+2,function(dt)
    if not mine or not workspace.CurrentCamera then return end
    local cam=workspace.CurrentCamera;cam.CameraType=Enum.CameraType.Scriptable
    local locked=playing()
    Input.MouseBehavior=locked and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
    Input.MouseIconEnabled=not locked
    if locked and not orbit then
        local delta=Input:GetMouseDelta()
        yaw=(yaw-delta.X*.003)%(2*math.pi)
        pitch=math.clamp(pitch-delta.Y*.003,-1.55,1.55)
    end
    local u={forward=down("W")-down("S"),right=down("D")-down("A"),up=down("Space")-math.max(down("LeftShift"),down("RightShift")),
        fast=math.max(down("LeftShift"),down("RightShift"))>0,yaw=yaw,toggle=flightToggle,jump=jump}
    interval+=dt
    if interval>=1/30 or flightToggle or jump then
        interval=0;seq+=1;event:FireServer(epoch,seq,u)
        if flightToggle or jump then lastButton=seq end
    end
    jump,flightToggle=false,false
    local previous=elapsed
    if not paused then elapsed=math.min(600,elapsed+dt) end
    local d=S.gap(elapsed)
    local life=mine.life
    S.advance(mine,u,math.min(dt,.075),elapsed,radius,previous)
    if life~=mine.life then resetView() end
    drift*=math.exp(-dt*15)
    local p=vec(mine.pos)+drift
    local up=vec(S.up(mine,d))
    if mine.mode=="ground" then
        local center=vec(S.center(mine.side,d));p=center+(p-center).Unit*(S.RADIUS+mine.root)
    end
    for id,rig in pairs(rigs) do
        local own=id==me.UserId
        local st=own and mine or rig.state
        rig.pos=own and p or rig.pos:Lerp(vec(st.pos),1-math.exp(-dt*22))
        poseAvatar(id,rig,st,rig.pos,d,first and not orbit)
    end
    smoothUp=smoothUp and slerpUp(smoothUp,up,dt) or up
    local f,right=S.basis(plain(smoothUp),yaw)
    local basis=CFrame.fromMatrix(V(),vec(right),smoothUp,-vec(f))
    local look=basis*A(pitch,0,0)
    local focus=p+up*1.55
    if orbit then
        local dist=(d+4*S.RADIUS)*.88
        cam.CFrame=CFrame.lookAt(V(dist*.4,0,dist),V());cam.Focus=C();cam.FieldOfView=70
    else
        local eye=first and focus+look.LookVector*.15 or focus-look.LookVector*zoom+smoothUp*1.6
        -- Camera stays outside both actual spherical bodies.
        for _,side in ipairs({1,-1}) do
            local center=vec(S.center(side,d))
            local rel=eye-center
            if rel.Magnitude<S.RADIUS+.8 then eye=center+rel.Unit*(S.RADIUS+.8) end
        end
        cam.CFrame=C(eye)*look
        cam.Focus=C(focus+look.LookVector*6);cam.FieldOfView=90
    end
    renderWorlds(cam,d)
    draw(mine,elapsed,radius,paused,d,orbit,count,first)
end)
