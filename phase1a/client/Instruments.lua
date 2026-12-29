local Gui={}
local rgb=Color3.fromRGB
local white,muted,navy,ice=rgb(239,247,255),rgb(181,208,227),rgb(7,18,35),rgb(82,224,245)
local function box(parent,x,y,w,h,anchorX,anchorY)
    local f=Instance.new("Frame")
    f.AnchorPoint=Vector2.new(anchorX or 0,anchorY or 0)
    f.Position=UDim2.new(anchorX or 0,x,anchorY or 0,y)
    f.Size=UDim2.fromOffset(w,h)
    f.BackgroundColor3=navy; f.BackgroundTransparency=.14; f.BorderSizePixel=0
    local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,9); c.Parent=f
    local b=Instance.new("UIStroke"); b.Color=rgb(64,105,135); b.Transparency=.3; b.Parent=f
    f.Parent=parent
    return f
end
local function text(f,x,y,w,h,str,size,color,center)
    local t=Instance.new("TextLabel")
    t.Position=UDim2.fromOffset(x,y); t.Size=UDim2.fromOffset(w,h)
    t.BackgroundTransparency=1; t.Font=Enum.Font.GothamBold; t.TextSize=size
    t.TextXAlignment=center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    t.TextColor3=color; t.Text=str; t.TextStrokeTransparency=.85; t.Parent=f
    return t
end
function Gui.create(studio)
    local me=game:GetService("Players").LocalPlayer
    local gui=Instance.new("ScreenGui")
    gui.Name="FlightHUD"; gui.ResetOnSpawn=false
    gui.Parent=me:WaitForChild("PlayerGui")
    local panel=Instance.new("Frame"); panel.Size=UDim2.fromScale(1,1);panel.BackgroundTransparency=1; panel.Parent=gui
    local scale=Instance.new("UIScale");scale.Parent=panel
    local top=box(panel,0,12,394,72,.5,0)
    text(top,16,9,154,18,"INCURSION",16,white)
    text(top,16,30,153,18,"P1-A    /    v0.1.0",12,muted)
    local clock=text(top,127,8,132,37,"10:00",29,white,true)
    local distance=text(top,258,14,128,26,"2,200 st",20,ice,true)
    text(top,258,38,128,15,"지표면 간 거리",12,muted,true)
    local track=box(top,13,58,368,4);track.BackgroundColor3=rgb(28,55,82)
    local progress=Instance.new("Frame"); progress.BackgroundColor3=ice; progress.BorderSizePixel=0;progress.Parent=track
    local nav=box(panel,18,-18,280,108,0,1)
    local place=text(nav,15,7,260,26,"",17,ice)
    local sub=text(nav,15,35,255,19,"",14,white)
    local speed=text(nav,15,60,253,17,"",13,muted)
    local trip=text(nav,15,82,253,17,"",12,muted)
    local keys=box(panel,-18,-18,320,108,1,1)
    text(keys,15,10,295,19,"WASD   이동     SHIFT   가속     V   하늘 보기",13,white)
    local help=text(keys,15,34,295,19,"",13,white)
    text(keys,15,58,295,19,"G   유도 비행 / 해제       O   궤도 시점",13,white)
    text(keys,15,82,295,17,studio and "H   시험 메뉴        마우스 휠   거리 조절" or "마우스 휠   거리 조절",12,muted)
    local test=box(panel,18,18,230,175)
    test.Visible=false
    text(test,14,10,211,20,"STUDIO    /    TEST",14,ice)
    text(test,14,34,210,20,"1–5     0 / 2 / 6 / 8 / 10분",13,white)
    text(test,14,56,210,20,"T        600 ↔ 800 stud  · 초기화",13,white)
    text(test,14,78,210,20,"Y        반대편 시작  ·  혼자 플레이",13,white)
    text(test,14,100,210,20,"P        접근 정지       R   재시작",13,white)
    text(test,14,122,210,20,"시간 이동 시 양쪽 위치 초기화",12,muted)
    text(test,14,144,210,20,"C        카메라 초기화",13,white)
    local hint=box(panel,0,-145,434,35,.5,1)
    local hintText=text(hint,5,0,424,35,"두 지구를 불러오는 중",14,white,true)
    local reticle=text(panel,0,0,32,32,"+",25,white,true)
    reticle.AnchorPoint=Vector2.new(.5,.5);reticle.Position=UDim2.fromScale(.5,.5)
    local function draw(p,t,r,paused,d,orbit,count)
        local size=workspace.CurrentCamera.ViewportSize
        local k=math.min(1,size.X/970,size.Y/590)
        scale.Scale=k;panel.Size=UDim2.fromScale(1/k,1/k)
        local n=math.ceil(600-t)
        clock.Text=string.format("%02d:%02d",math.floor(n/60),n%60)
        clock.TextColor3=paused and rgb(255,190,72) or white
        distance.Text=string.format("%d st",math.floor(d+.5))
        progress.Size=UDim2.fromScale(t/600,1)
        local here=p.side==1 and "AERIS" or "CINDER"
        local mode=p.mode=="land" and "착륙 중" or p.mode=="flight" and (p.auto and "유도 비행" or "자유 비행") or (p.h>0 and "점프" or "지상")
        place.Text=here.."    /    "..mode
        place.TextColor3=p.side==1 and ice or rgb(255,159,83)
        local alt=math.max(0,d/2+p.side*p.y-3)
        sub.Text=string.format("기준면 고도 %d st    ·    속도 %d st/s",alt,math.sqrt(p.vx^2+p.vy^2+p.vz^2))
        speed.Text=string.format("전장 Ø %d    /    %s    /    %d인",2*r,p.side==p.home and "본진" or "상대편",count)
        trip.Text=string.format("행성 간 착륙 %d회   %s",p.arrivals,paused and "접근 정지" or "")
        help.Text=p.mode=="flight" and "SPACE / CTRL   상승·하강     F   근처 착륙" or "SPACE   점프      F   시험 비행"
        reticle.Visible=not orbit
        hint.Visible=t>=600 or orbit or p.auto or p.mode=="land" or (p.arrivals==0 and p.mode=="ground")
        hintText.Text= t>=600 and "최종 간격 120 st   ·   6초 후 시험 재시작" or orbit and "궤도 관찰 중   ·   O 키로 복귀" or p.mode=="land" and "착륙 보조   /   지면에 자세 정렬 중" or p.auto and "유도 비행 중   ·   G 키로 수동 조종" or "V 키로 머리 위 지구 확인   ·   G 키로 첫 비행"
    end
    return draw,function() test.Visible=studio and not test.Visible end
end
return Gui
