local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Light=game:GetService("Lighting")
local GuiService=game:GetService("GuiService")
local me=Players.LocalPlayer
local shared=game:GetService("ReplicatedStorage"):WaitForChild("PlanetLab")
local S=require(shared:WaitForChild("Sim"))
local Art=require(shared:WaitForChild("Art"))
local draw,toggleMenu=require(script:WaitForChild("Instruments")).create(Run:IsStudio(),S)
local event=shared:WaitForChild("State")
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local function vec(a) return V(a.x,a.y,a.z) end
local function plain(a) return S.v(a.X,a.Y,a.Z) end
local function stage(side,d)
    return C(side*S.STAGE,d/2,0)*A(0,0,side==1 and 0 or math.pi)
end
Light.ClockTime=0;Light.Brightness=2.2
Light.Ambient=Color3.fromRGB(134,151,174)
Light.OutdoorAmbient=Color3.fromRGB(178,190,205)
Light.GlobalShadows=true
Light.FogStart=380;Light.FogEnd=4500;Light.FogColor=Color3.fromRGB(84,139,186)
local sky=Instance.new("Sky");sky.StarCount=2400;sky.CelestialBodiesShown=true;sky.SunAngularSize=0;sky.MoonAngularSize=0;sky.Parent=Light
local bloom=Instance.new("BloomEffect");bloom.Intensity=.16;bloom.Size=22;bloom.Threshold=1.6;bloom.Parent=Light
local preview=workspace:FindFirstChild("EditorPreview")
if preview then preview:Destroy() end
local near,far,shown,lastPose={},{},{},{}
local rigs={}
local radius,epoch,elapsed,paused,count=0,-1,0,false,0
local mine=nil
local yaw,pitch,zoom,first,orbit=0,0,14,false,false
local drift=V()
local seq,lastButton,interval,lastTap=0,0,0,-100
local jump,flightToggle=false,false
local smoothUp=nil
local opening=0
local nativeCamera=false
local lastStage=nil
me.CameraMaxZoomDistance=34
local function build(r)
    radius=r
    for _,side in ipairs({1,-1}) do
        if near[side] then near[side]:Destroy();far[side]:Destroy() end
        near[side]=Art.planet(S,r,side,false)
        far[side]=Art.planet(S,r,side,true)
        far[side]:ScaleTo(.30)
        shown[side]=nil;lastPose[side]=nil
    end
end
-- The active surface is fixed in native walking coordinates. Its counterpart
-- follows the shared approach curve. Project far shells around the eye.
local function renderWorlds(cam,d,frame)
    local eye=cam.CFrame.Position
    for _,side in ipairs({1,-1}) do
        local pose=frame*Art.pose(S,side,d)
        local center=pose:PointToWorldSpace(V(0,-S.RADIUS,0))
        local useFar=(center-eye).Magnitude-S.RADIUS>830
        local m=useFar and far[side] or near[side]
        if useFar then pose=C(eye+(pose.Position-eye)*.30)*pose.Rotation end
        local last=lastPose[side]
        if shown[side]~=m or not last or (last.Position-pose.Position).Magnitude>.005 or last.UpVector:Dot(pose.UpVector)<.99 then
            m:PivotTo(pose)
            lastPose[side]=pose
        end
        if shown[side]~=m then
            if shown[side] then shown[side].Parent=nil end
            m.Parent=workspace;shown[side]=m
        end
    end
end
local function resetView()
    yaw,pitch,zoom,orbit=0,0,14,false
    drift=V();smoothUp=nil;lastTap=-100;nativeCamera=false
    opening=os.clock()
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
                drift=not p.native and not mine.native and delta.Magnitude<70 and delta or V()
                if p.native~=mine.native then
                    nativeCamera=false;opening=-100
                    if not p.native then smoothUp=nil end
                end
                mine=p
            end
        end
    end
    for id,rig in pairs(rigs) do
        if not alive[id] then
            if rig.mirror then rig.mirror:Destroy() end
            rigs[id]=nil
        end
    end
end)
local times={One=0,Two=120,Three=360,Four=480,Five=600}
local commands={R="reset",T="size",Y="swap",P="pause"}
local function playing() return mine and not GuiService.MenuIsOpen and not Input:GetFocusedTextBox() end
-- Observe Space without swallowing the native controller's jump.
Input.InputBegan:Connect(function(key,handled)
    if not playing() then return end
    local k=key.KeyCode.Name
    if k=="Space" then
        local now=os.clock()
        if now-lastTap<=.32 then flightToggle=true;jump=false;lastTap=-100
        else jump=not mine.native and mine.mode=="ground";lastTap=now end
    elseif k=="V" and not handled then
        first=not first;orbit=false;opening=-100
        me.CameraMode=first and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
        if not first then
            me.CameraMinZoomDistance=zoom
            task.delay(.12,function() me.CameraMinZoomDistance=.5 end)
        end
        nativeCamera=false
    elseif Run:IsStudio() then
        if k=="H" then toggleMenu()
        elseif k=="O" then orbit=not orbit;nativeCamera=false;opening=-100
        elseif k=="C" then resetView()
        elseif times[k] then event:FireServer(epoch,"seek",times[k])
        elseif commands[k] then event:FireServer(epoch,commands[k]) end
    end
    if key.UserInputType==Enum.UserInputType.MouseButton2 then opening=-100 end
end)
Input.InputChanged:Connect(function(key,handled)
    if not handled and key.UserInputType==Enum.UserInputType.MouseWheel and mine and not mine.native then
        zoom=math.clamp(zoom-key.Position.Z*2,6,28)
    end
end)
local function down(k) return playing() and Input:IsKeyDown(Enum.KeyCode[k]) and 1 or 0 end
-- Only the other player's image is projected when their physical stage differs.
-- Copy the animated body part transforms, never reparent or steer their character.
local function otherPlayer(id,rig,frame,d,viewSide)
    local owner=Players:GetPlayerByUserId(id)
    local char=owner and owner.Character
    local st=rig.state
    if not char or st.stage==viewSide then
        if rig.mirror then rig.mirror:Destroy();rig.mirror=nil end
        return
    end
    if not rig.mirror or rig.source~=char or #char:GetDescendants()~=rig.partsCount then
        if rig.mirror then rig.mirror:Destroy() end
        rig.mirror=Instance.new("Model");rig.mirror.Name="Visitor"
        rig.source=char;rig.copies={}
        local all=char:GetDescendants()
        rig.partsCount=#all
        for _,obj in ipairs(all) do
            if obj:IsA("BasePart") and obj.Archivable and obj.Name~="HumanoidRootPart" then
                local copy=obj:Clone()
                for _,child in ipairs(copy:GetDescendants()) do
                    if child:IsA("JointInstance") or child:IsA("Constraint") or child:IsA("BaseScript") or child:IsA("BasePart") then child:Destroy() end
                end
                copy.CanCollide=false;copy.CanTouch=false;copy.CanQuery=false;copy.Anchored=true
                copy.Parent=rig.mirror
                rig.copies[obj]=copy
            end
        end
        rig.mirror.Parent=workspace
    end
    local transform=frame*stage(st.stage,d):Inverse()
    for obj,copy in pairs(rig.copies) do
        if obj.Parent then copy.CFrame=transform*obj.CFrame end
    end
end
local function slerpUp(a,b,dt)
    local dot=math.clamp(a:Dot(b),-1,1)
    if dot>.999 then return b end
    local axis=a:Cross(b)
    if axis.Magnitude<.001 then
        axis=a:Cross(V(0,0,1))
        if axis.Magnitude<.001 then axis=a:Cross(V(1,0,0)) end
    end
    return CFrame.fromAxisAngle(axis.Unit,math.acos(dot)*(1-math.exp(-dt*9))):VectorToWorldSpace(a).Unit
end
local function visibility(char,hide)
    for _,obj in ipairs(char:GetDescendants()) do
        if obj:IsA("BasePart") then obj.LocalTransparencyModifier=hide and 1 or 0 end
    end
end
Run:BindToRenderStep("PlanetView",Enum.RenderPriority.Camera.Value+2,function(dt)
    if not mine or not mine.stage or not workspace.CurrentCamera then return end
    local char=me.Character
    local hr=char and char:FindFirstChild("HumanoidRootPart")
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    if not hr or not hum or hum.Health<=0 then return end
    local cam=workspace.CurrentCamera
    local viewSide=mine.stage
    local native=mine.native
    local locked=playing() and not native and not orbit
    if lastStage~=viewSide then lastStage=viewSide;nativeCamera=false;smoothUp=nil end
    if native then
        local look=cam.CFrame.LookVector
        yaw=math.atan2(-look.X,-look.Z)
        pitch=math.asin(math.clamp(look.Y,-1,1))
    elseif locked then
        local delta=Input:GetMouseDelta()
        yaw=(yaw-delta.X*.003)%(2*math.pi)
        pitch=math.clamp(pitch-delta.Y*.003,-1.55,1.55)
    end
    local u={forward=down("W")-down("S"),right=down("D")-down("A"),up=down("Space")-math.max(down("LeftShift"),down("RightShift")),
        fast=math.max(down("LeftShift"),down("RightShift"))>0,yaw=yaw,toggle=flightToggle,jump=jump}
    if u.forward~=0 or u.right~=0 or u.toggle or u.up~=0 then opening=-100 end
    interval+=dt
    if interval>=1/30 or flightToggle or jump then
        interval=0;seq+=1;event:FireServer(epoch,seq,u)
        if flightToggle or jump then lastButton=seq end
    end
    jump,flightToggle=false,false
    local previous=elapsed
    if not paused then elapsed=math.min(600,elapsed+dt) end
    local d=S.gap(elapsed)
    local frame=stage(viewSide,d)
    if not native then
        local life=mine.life
        S.advance(mine,u,math.min(dt,.075),elapsed,radius,previous)
        if life~=mine.life then resetView();return end
        drift*=math.exp(-dt*15)
        local up=vec(S.up(mine,d))
        local f,right=S.basis(plain(up),yaw)
        local pose=frame*CFrame.fromMatrix(vec(mine.pos)+drift,vec(right),up,-vec(f))
        if hr.Anchored then hr.CFrame=pose end
    end
    for id,rig in pairs(rigs) do
        if id~=me.UserId and rig.state.stage then otherPlayer(id,rig,frame,d,viewSide) end
    end
    if orbit then
        cam.CameraType=Enum.CameraType.Scriptable
        local dist=(d+4*S.RADIUS)*.88
        cam.CFrame=frame*CFrame.lookAt(V(dist*.4,0,dist),V());cam.Focus=frame;cam.FieldOfView=70
        Input.MouseBehavior=Enum.MouseBehavior.Default;Input.MouseIconEnabled=true
        visibility(char,false)
    elseif native then
        local age=os.clock()-opening
        if age<2.4 and not first then
            -- Opening reveal; any movement or right drag immediately gives control back.
            local k=math.clamp((age-1.2)/1.2,0,1);k=k*k*(3-2*k)
            cam.CameraType=Enum.CameraType.Scriptable
            local eye=hr.Position+V(0,1.2+4*k,18-2*k)
            cam.CFrame=C(eye)*A(math.rad(32-46*k),0,0)
            cam.Focus=C(hr.Position+V(0,1.6,0));cam.FieldOfView=96-21*k
            Input.MouseBehavior=Enum.MouseBehavior.Default;Input.MouseIconEnabled=true
            visibility(char,false)
        elseif not nativeCamera then
            visibility(char,false)
            Input.MouseBehavior=Enum.MouseBehavior.Default;Input.MouseIconEnabled=true
            cam.CameraSubject=hum;cam.CameraType=Enum.CameraType.Custom;cam.FieldOfView=75
            local look=A(0,yaw,0)*A(math.clamp(pitch,-.75,.1),0,0)
            local focus=hr.Position+V(0,1.5,0)
            cam.CFrame=C(focus-look.LookVector*(first and .4 or zoom))*look
            cam.Focus=C(focus)
            nativeCamera=true
        end
    else
        nativeCamera=false
        cam.CameraType=Enum.CameraType.Scriptable;cam.FieldOfView=82
        Input.MouseBehavior=locked and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
        Input.MouseIconEnabled=not locked
        visibility(char,first)
        local pos=vec(mine.pos)+drift
        local up=vec(S.up(mine,d))
        smoothUp=smoothUp and slerpUp(smoothUp,up,dt) or up
        local f,right=S.basis(plain(smoothUp),yaw)
        local look=CFrame.fromMatrix(V(),vec(right),smoothUp,-vec(f))*A(pitch,0,0)
        local focus=pos+up*1.45
        local eye=first and focus+look.LookVector*.15 or focus-look.LookVector*zoom+smoothUp*1.6
        for _,side in ipairs({1,-1}) do
            local h=S.clearance(plain(eye),side,d,radius)
            if h<.85 then eye+=vec(S.normal(plain(eye),side,d,radius))*(.85-h) end
        end
        cam.CFrame=frame*C(eye)*look
        cam.Focus=frame*C(focus+look.LookVector*6)
    end
    renderWorlds(cam,d,frame)
    draw(mine,elapsed,radius,paused,d,orbit,count,first,native and not first and os.clock()-opening<2.4)
end)
