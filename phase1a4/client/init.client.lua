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
Light.ClockTime=14;Light.Brightness=2.5;Light.ExposureCompensation=.25
Light.Ambient=Color3.fromRGB(155,168,186)
Light.OutdoorAmbient=Color3.fromRGB(195,205,218)
Light.GlobalShadows=true
Light.FogStart=2100;Light.FogEnd=11000;Light.FogColor=Color3.fromRGB(84,139,186)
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
local bodyRotation=nil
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
        if shown[side]~=m or not last or (last.Position-pose.Position).Magnitude>.15 or last.UpVector:Dot(pose.UpVector)<.99 then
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
    drift=V();smoothUp=nil;bodyRotation=nil;lastTap=-100;nativeCamera=false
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
                    bodyRotation=nil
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

-- Local additive poses after Animator evaluation. Motor6D.Transform is local,
-- so every client evaluates the replicated flight state for every avatar.
local poses={}
local function jointRotation(motor,speed,mode)
    local key=motor.Name:gsub(" ","")
    local spread=math.rad(8)
    local tilt=math.clamp(speed/S.FLIGHT,0,1)
    local x,z
    if key=="RightShoulder" then x,z=math.rad(14+151*tilt),-spread
    elseif key=="LeftShoulder" then x,z=math.rad(10+135*tilt),spread
    elseif key=="RightElbow" then x,z=math.rad(-6),0
    elseif key=="LeftElbow" then x,z=math.rad(-20),0
    elseif key=="RightHip" then x,z=math.rad(-5),math.rad(2)
    elseif key=="LeftHip" then x,z=math.rad(4),math.rad(-2)
    elseif key=="RightKnee" or key=="LeftKnee" then x,z=math.rad(8),0
    elseif key=="Neck" then x,z=math.rad(44*tilt),0
    elseif key=="Waist" or key=="Root" or key=="RootJoint" then x,z=0,0
    else return nil end
    -- R6 and R15 bind joints have different axes. Express the movement in
    -- the Part0 frame and convert to the Motor6D's local C0 basis.
    local bind=motor.C0.Rotation
    return bind:Inverse()*A(0,0,z)*A(x,0,0)*bind
end
Run.PreSimulation:Connect(function(dt)
    local live={}
    for _,pl in ipairs(Players:GetPlayers()) do
        local char=pl.Character
        local st=pl==me and mine or (rigs[pl.UserId] and rigs[pl.UserId].state)
        if char and st then
            live[char]=true
            local rig=poses[char]
            if not rig then rig={weight=0,motors={}};poses[char]=rig end
            local flying=st.mode=="flight"
            if flying or rig.weight>.005 then
                rig.weight+=( (flying and 1 or 0)-rig.weight)*(1-math.exp(-dt*(flying and 8 or 12)))
                if #rig.motors==0 then
                    for _,obj in ipairs(char:GetDescendants()) do
                        if obj:IsA("Motor6D") and jointRotation(obj,0,"flight") then table.insert(rig.motors,obj) end
                    end
                end
                local speed=S.mag(st.vel)
                for _,motor in ipairs(rig.motors) do
                    if motor.Parent then
                        local target=jointRotation(motor,speed,st.mode)
                        if target then motor.Transform=motor.Transform:Lerp(target,rig.weight) end
                    end
                end
            elseif #rig.motors>0 then
                -- Animator has already supplied the normal walk/fall poses.
                rig.weight=0;table.clear(rig.motors)
            end
        end
    end
    for char in pairs(poses) do if not live[char] then poses[char]=nil end end
end)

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
    if lastStage~=viewSide then lastStage=viewSide;nativeCamera=false;smoothUp=nil;bodyRotation=nil end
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
        fast=math.max(down("LeftShift"),down("RightShift"))>0,yaw=yaw,pitch=pitch,toggle=flightToggle,jump=jump}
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
        local f,right,up=S.bodyBasis(mine,d)
        local target=CFrame.fromMatrix(V(),vec(right),vec(up),-vec(f))
        bodyRotation=bodyRotation and bodyRotation:Lerp(target,1-math.exp(-dt*10)) or target
        local pose=frame*C(vec(mine.pos)+drift)*bodyRotation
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
        cam.CFrame=frame*C(eye)*look
        cam.Focus=frame*C(focus+look.LookVector*6)
    end
    if not orbit then
        local rootCanonical=native and plain(frame:PointToObjectSpace(hr.Position)) or S.add(mine.pos,plain(drift))
        local up=S.up(mine,d)
        local focus=S.add(rootCanonical,S.mul(up,1.5))
        local desired=plain(frame:PointToObjectSpace(cam.CFrame.Position))
        local corrected=S.cameraClip(focus,desired,d,radius,.85)
        local origin=frame:PointToWorldSpace(vec(focus))
        local safe=frame:PointToWorldSpace(vec(corrected))
        local ray=safe-origin
        if ray.Magnitude>.05 then
            local models={}
            for _,side in ipairs({1,-1}) do
                if shown[side]==near[side] and near[side].Parent then table.insert(models,near[side]) end
            end
            if #models>0 then
                local params=RaycastParams.new()
                params.FilterType=Enum.RaycastFilterType.Include
                params.FilterDescendantsInstances=models
                local hit=workspace:Raycast(origin,ray,params)
                if hit then safe=origin+ray.Unit*math.max(0,hit.Distance-.9) end
            end
        end
        cam.CFrame=C(safe)*cam.CFrame.Rotation
    end
    renderWorlds(cam,d,frame)
    draw(mine,elapsed,radius,paused,d,orbit,count,first,native and not first and os.clock()-opening<2.4)
end)
