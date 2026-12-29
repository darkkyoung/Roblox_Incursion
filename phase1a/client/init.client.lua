local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Light=game:GetService("Lighting")
local me=Players.LocalPlayer
local shared=game:GetService("ReplicatedStorage"):WaitForChild("FlightLab")
local Sim=require(shared:WaitForChild("Sim"))
local Art=require(script:WaitForChild("Art"))
local draw,toggle=require(script:WaitForChild("Instruments")).create(Run:IsStudio())
local event=shared:WaitForChild("Flight")
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local pi=math.pi
Light.ClockTime=0
Light.Brightness=1.3
Light.Ambient=Color3.fromRGB(128,145,173)
Light.OutdoorAmbient=Color3.fromRGB(158,171,190)
Light.GlobalShadows=false
Light.FogStart=4500; Light.FogEnd=17000; Light.FogColor=Color3.fromRGB(10,19,40)
local sky=Instance.new("Sky");sky.StarCount=3000;sky.CelestialBodiesShown=true
sky.SunAngularSize=0; sky.MoonAngularSize=0; sky.Parent=Light
local bloom=Instance.new("BloomEffect");bloom.Intensity=.24;bloom.Size=28;bloom.Threshold=1.22;bloom.Parent=Light
local initial=workspace:FindFirstChild("EditorPreview")
if initial then initial:Destroy() end
local worlds,rigs={},{}
local mine,epoch,radius,elapsed,paused,count=nil,-1,0,0,false,0
local yaw,pitch,zoom,orbit=0,.12,14,false
local jump,guide,fly=false,false,false
local seq,interval,lastButton=0,0,0
local drift=V()
local function build(r)
    radius=r
    for _,side in ipairs({1,-1}) do
        if worlds[side] then worlds[side]:Destroy() end
        local m=Art.planet(Sim,r,side)
        worlds[side]=m
        m:PivotTo(Art.pose(side,Sim.gap(elapsed)))
        m.Parent=workspace
    end
end
local function vec(p) return V(p.x,p.y,p.z) end
local function roll(p)
    local angle=p.side==1 and 0 or pi
    if p.mode=="land" and p.target~=p.side then
        local k=p.turn*p.turn*(3-2*p.turn)
        angle+=p.side*pi*k
    end
    return angle
end
event.OnClientEvent:Connect(function(e,t,r,frozen,states)
    if e<epoch then return end
    local fresh=e~=epoch
    epoch,elapsed,paused,count=e,t,frozen,#states
    if r~=radius then build(r) end
    local alive={}
    for _,s in ipairs(states) do
        local id,p=s.id,s.p
        alive[id]=true
        local rig=rigs[id]
        if rig and rig.home~=p.home then rig.model:Destroy();rig=nil end
        if not rig then
            rig=Art.pilot(p.home); rigs[id]=rig
            rig.home=p.home; rig.model.Parent=workspace
        end
        rig.state=p
        if fresh or not rig.pos then rig.pos=vec(p) end
        if id==me.UserId then
            if fresh or not mine then
                yaw,pitch,drift,orbit=0,.12,V(),false
                jump,guide,fly=false,false,false
                lastButton=0
                mine=p
            elseif s.ack>=lastButton then
                local delta=vec(mine)+drift-vec(p)
                drift=delta.Magnitude<100 and delta or V()
                if p.mode=="land" or (p.mode=="ground" and mine.mode~="ground") then pitch=0 end
                mine=p
            end
        end
    end
    for id,rig in pairs(rigs) do
        if not alive[id] then rig.model:Destroy();rigs[id]=nil end
    end
end)
local times={One=0,Two=120,Three=360,Four=480,Five=600}
local commands={R="reset",T="size",Y="swap",P="pause"}
Input.InputBegan:Connect(function(key,handled)
    if not mine or Input:GetFocusedTextBox() or game:GetService("GuiService").MenuIsOpen then return end
    local k=key.KeyCode.Name
    if handled and k~="Space" and k~="O" and not times[k] then return end
    if k=="H" then toggle()
    elseif Run:IsStudio() and k=="C" then yaw,pitch,zoom,orbit=0,.12,14,false
    elseif k=="O" then orbit=not orbit
    elseif k=="V" then pitch=pitch>1.3 and .08 or 1.548
    elseif k=="Space" then jump=true
    elseif k=="F" then fly=true
    elseif k=="G" then guide=true
    elseif Run:IsStudio() and times[k] then event:FireServer(epoch,"seek",times[k])
    elseif Run:IsStudio() and commands[k] then event:FireServer(epoch,commands[k]) end
end)
Input.InputChanged:Connect(function(key,handled)
    if not handled and key.UserInputType==Enum.UserInputType.MouseWheel then
        zoom=math.clamp(zoom-key.Position.Z*2,8,32)
    end
end)
local function down(k) return Input:IsKeyDown(Enum.KeyCode[k]) and not Input:GetFocusedTextBox() and 1 or 0 end
local function pose(p,pos)
    local yawFrame=A(0,p.yaw,0)*A(0,0,roll(p))
    local tilt=0
    if p.mode=="flight" then
        tilt=math.clamp(math.sqrt(p.vx^2+p.vz^2)/185,0,1)*-.75
    end
    return C(pos)*yawFrame*A(tilt,0,0)
end
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
local camPitch=.12
Run:BindToRenderStep("IncursionView",Enum.RenderPriority.Camera.Value+1,function(dt)
    if not mine or not workspace.CurrentCamera then return end
    local cam=workspace.CurrentCamera
    cam.CameraType=Enum.CameraType.Scriptable
    local menu=game:GetService("GuiService").MenuIsOpen
    local locked=not menu and not Input:GetFocusedTextBox()
    Input.MouseBehavior=locked and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
    Input.MouseIconEnabled=not locked
    local delta=Input:GetMouseDelta()
    if locked and mine.mode~="land" and not orbit then
        yaw-=delta.X*.003*mine.side
        pitch=math.clamp(pitch-delta.Y*.003,-1.48,1.556)
    end
    local u={forward=down("W")-down("S"),right=down("D")-down("A"),up=down("Space")-down("LeftControl"),
        fast=down("LeftShift")+down("RightShift")>0, yaw=yaw,pitch=pitch,fly=fly,guide=guide,jump=jump}
    if menu then u.forward,u.right,u.up=0,0,0 end
    interval+=dt
    if interval>=1/30 or fly or guide or jump then
        interval=0; seq+=1
        event:FireServer(epoch,seq,u)
        if fly or guide or jump then lastButton=seq end
    end
    jump,guide,fly=false,false,false
    if not paused then elapsed=math.min(600,elapsed+dt) end
    local gap=Sim.gap(elapsed)
    local was=mine.mode
    Sim.advance(mine,u,math.min(dt,.075),elapsed,radius)
    if was=="land" and mine.mode=="ground" then pitch=0 end
    drift*=math.exp(-dt*12)
    local pos=vec(mine)+drift
    if mine.mode=="ground" and mine.h==0 then pos=V(pos.X,mine.y,pos.Z) end
    for side,m in pairs(worlds) do
        if not paused or m:GetPivot().Position.Y~=-side*gap*.5 then m:PivotTo(Art.pose(side,gap)) end
    end
    for id,rig in pairs(rigs) do
        local own=id==me.UserId
        local p=own and mine or rig.state
        rig.pos=own and pos or rig.pos:Lerp(vec(p),1-math.exp(-dt*20))
        Art.animate(rig,pose(p,rig.pos),p,os.clock())
    end
    local basis=A(0,yaw,0)*A(0,0,roll(mine))
    local aim=mine.mode=="land" and mine.pitch or pitch
    if mine.auto then aim=mine.target==mine.side and -.98 or 1.35 end
    camPitch+=(aim-camPitch)*(1-math.exp(-dt*13))
    local look=basis*A(camPitch,0,0)
    local focus=pos+basis.UpVector*1.8
    local eye=focus-look.LookVector*zoom+look.UpVector*2.2+look.RightVector*2.3
    if orbit then
        local dist=(gap+2*Sim.depth(radius)+1300)*.9
        cam.CFrame=CFrame.lookAt(V(dist*.48,0,dist),V())
        cam.Focus=C()
        cam.FieldOfView=65
    else
        local floor=-mine.side*gap*.5
        if mine.mode=="ground" then
            eye=V(eye.X,floor+mine.side*math.max(2,(eye.Y-floor)*mine.side),eye.Z)
        end
        params.FilterDescendantsInstances={worlds[1],worlds[-1]}
        local hit=workspace:Raycast(focus,eye-focus,params)
        if hit then eye=hit.Position+(focus-eye).Unit*.45 end
        cam.CFrame=C(eye)*look
        cam.Focus=C(focus+look.LookVector*6)
        cam.FieldOfView+=((mine.boost and 83 or 70)-cam.FieldOfView)*(1-math.exp(-dt*6))
    end
    draw(mine,elapsed,radius,paused,gap,orbit,count)
end)
