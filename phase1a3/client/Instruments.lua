local Gui={}
local rgb=Color3.fromRGB
local white,muted,navy,ice=rgb(239,247,255),rgb(181,208,227),rgb(7,18,35),rgb(82,224,245)
local function box(parent,x,y,w,h,ax,ay)
    local f=Instance.new("Frame")
    f.AnchorPoint=Vector2.new(ax or 0,ay or 0);f.Position=UDim2.new(ax or 0,x,ay or 0,y)
    f.Size=UDim2.fromOffset(w,h);f.BackgroundColor3=navy;f.BackgroundTransparency=.14;f.BorderSizePixel=0
    local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,8);c.Parent=f
    local b=Instance.new("UIStroke");b.Color=rgb(64,105,135);b.Transparency=.3;b.Parent=f
    f.Parent=parent;return f
end
local function text(f,x,y,w,h,str,size,color,center)
    local t=Instance.new("TextLabel");t.Position=UDim2.fromOffset(x,y);t.Size=UDim2.fromOffset(w,h)
    t.BackgroundTransparency=1;t.Font=Enum.Font.GothamBold;t.TextSize=size
    t.TextXAlignment=center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    t.TextColor3=color;t.Text=str;t.Parent=f;return t
end
function Gui.create(studio,S)
    local gui=Instance.new("ScreenGui");gui.Name="PlanetHUD";gui.ResetOnSpawn=false
    gui.Parent=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local panel=Instance.new("Frame");panel.Size=UDim2.fromScale(1,1);panel.BackgroundTransparency=1;panel.Parent=gui
    local scale=Instance.new("UIScale");scale.Parent=panel
    local top=box(panel,0,10,380,65,.5,0)
    text(top,13,8,138,18,"INCURSION",16,white)
    text(top,13,27,138,17,"P1-A  /  v0.1.3",12,muted)
    local clock=text(top,138,8,104,39,"10:00",28,white,true)
    local distance=text(top,247,8,120,28,"2200 st",19,ice,true)
    text(top,247,35,120,15,"지표면 간 거리",11,muted,true)
    local track=box(top,12,55,356,3);track.BackgroundColor3=rgb(28,55,82)
    local progress=Instance.new("Frame");progress.BackgroundColor3=ice;progress.BorderSizePixel=0;progress.Parent=track
    local nav=box(panel,15,-15,256,88,0,1)
    local place=text(nav,12,7,232,23,"",16,ice)
    local alt=text(nav,12,34,232,19,"",13,white)
    local state=text(nav,12,58,232,19,"",12,muted)
    local keys=box(panel,-15,-15,290,88,1,1)
    text(keys,12,8,270,19,"WASD 이동   ·   SPACE 두 번 비행 전환",13,white)
    local actions=text(keys,12,33,266,19,"",13,white)
    text(keys,12,58,266,18,studio and "V 시점   ·   H 테스트" or "V  1인칭 / 3인칭",12,muted)
    local notice=box(panel,0,-121,390,34,.5,1)
    local msg=text(notice,5,0,380,34,"",14,white,true)
    notice.Visible=false
    local test=box(panel,12,88,255,204)
    test.Visible=false
    text(test,12,9,233,20,"STUDIO  /  TEST",14,ice)
    text(test,12,33,233,19,"1–5   0 / 2 / 6 / 8 / 10분",13,white)
    text(test,12,57,233,19,"T   600 / 800 stud 전장",13,white)
    text(test,12,81,233,19,"Y   시작 행성 전환 (혼자)",13,white)
    text(test,12,105,233,19,"P   접근 정지 / 재개",13,white)
    text(test,12,129,233,19,"O   전체 관찰    C   시선 초기화",13,white)
    text(test,12,153,233,19,"R   시험 재시작",13,white)
    local gravity=text(test,12,177,233,19,"",12,ice)
    local ret=text(panel,0,0,20,20,"+",20,white,true)
    ret.AnchorPoint=Vector2.new(.5,.5);ret.Position=UDim2.fromScale(.5,.5)
    local function draw(p,t,r,paused,d,orbit,count,first,reveal)
        local size=workspace.CurrentCamera.ViewportSize
        local k=math.min(1,size.X/920,size.Y/540)
        scale.Scale=k;panel.Size=UDim2.fromScale(1/k,1/k)
        top.AnchorPoint=Vector2.new(reveal and 0 or .5,0)
        top.Position=reveal and UDim2.fromOffset(12,10) or UDim2.new(.5,0,0,10)
        local n=math.ceil(600-t)
        clock.Text=string.format("%02d:%02d",math.floor(n/60),n%60)
        clock.TextColor3=paused and rgb(255,190,72) or white
        distance.Text=string.format("%d st",math.floor(d+.5))
        progress.Size=UDim2.fromScale(t/600,1)
        local side,height=S.gravitySide(p.pos,d,p.side)
        if side then height=S.clearance(p.pos,side,d,r) end
        if test.Visible then
            local offset=p.pos.y
            local region=offset>=0 and "B" or "A"
            local target=not side and "—" or side==1 and "A" or "B"
            gravity.Text=string.format("중앙면에서 %s 쪽 %.1f st   ·   중력 %s",region,math.abs(offset),target)
        end
        local label=p.mode=="flight" and "자유 비행" or p.mode=="fall" and (not side and "무중력 표류" or "중력 낙하") or "지상"
        place.Text=(not side and "SPACE" or side==1 and "AERIS" or "CINDER").."  /  "..label
        place.TextColor3=not side and white or side==1 and ice or rgb(255,159,83)
        alt.Text=string.format("고도 %d st    ·    속도 %d st/s",math.max(0,height-p.root),S.mag(p.vel))
        state.Text=string.format("전장 Ø%d   ·   %d인   ·   %s",r*2,count,first and "1인칭" or "3인칭")
        actions.Text=p.mode=="flight" and "SPACE 상승   ·   SHIFT 하강" or "SPACE 점프   ·   SHIFT 달리기"
        ret.Visible=not orbit
        notice.Visible=orbit or p.void>0 or t>=600
        msg.Text=t>=600 and "최종 간격 · 6초 후 재시작" or orbit and "O 키로 플레이 시점 복귀" or string.format("전장 이탈   ·   %.1f초 안에 복귀하세요",math.max(0,S.VOID_LIMIT-p.void))
    end
    return draw,function() test.Visible=studio and not test.Visible end
end
return Gui
