# INCURSION

> **FILAMENT** · Roblox · 원형 행성 생존 경쟁 (Planet Survival RPG / Tycoon PvP)

## v0.1.4 · 자유 비행 및 행성 외관 개선

**[INCURSION-v0.1.4.rbxl 바로 다운로드](https://raw.githubusercontent.com/darkkyoung/Roblox_Incursion/main/builds/INCURSION-v0.1.4.rbxl)** · [조작법 및 검증 기록](docs/PHASE_1A_V0_1_4.md)

Roblox Studio에서 RBXL을 열고 **F5**로 시작합니다. 두 지구의 기본 보행, 산맥으로 둘러싸인 초원, 10분 접근, 20 stud 중력 전환, 생존 범위를 유지합니다.

3인칭 카메라는 지형 아래로 내려가지 않도록 시선 경로를 제한합니다. Space 두 번으로 비행을 켜고 끄며, WASD와 마우스 시선 방향으로 비행합니다. Space는 상승, Shift는 하강입니다. 이동할 때 몸이 시선과 속도 변화에 맞춰 기울고 팔을 앞으로 뻗습니다. 비행에는 가감속과 관성이 적용되며 지면 접촉 시 자동으로 해제됩니다.

비행 해제 후 중력권에서는 빠르게 낙하하고 그 밖에서는 관성으로 이동합니다. 두 지구 사이에서 체류할 수 있으며 범위를 벗어나면 10초 복귀 시간이 주어집니다. 최종 충돌과 파괴 연출은 아직 구현하지 않았습니다.

### 이전 빌드

- [v0.1.3 RBXL](https://raw.githubusercontent.com/darkkyoung/Roblox_Incursion/main/builds/INCURSION-v0.1.3.rbxl) · [문서](docs/PHASE_1A_V0_1_3.md) (보존)

- [v0.1.2 RBXL](https://raw.githubusercontent.com/darkkyoung/Roblox_Incursion/main/builds/INCURSION-v0.1.2.rbxl) · [문서](docs/PHASE_1A_V0_1_2.md) (보존)
- [v0.1.1 RBXL](https://raw.githubusercontent.com/darkkyoung/Roblox_Incursion/main/builds/INCURSION-v0.1.1.rbxl) · [문서](docs/PHASE_1A_V0_1_1.md) (보존)
- [v0.1.0 RBXL](https://raw.githubusercontent.com/darkkyoung/Roblox_Incursion/main/builds/INCURSION-v0.1.0.rbxl) · [문서](docs/PHASE_1A_V0_1_0.md) (보존)
- [v0.0.1 RBXL](https://raw.githubusercontent.com/darkkyoung/Roblox_Incursion/main/builds/INCURSION-v0.0.1.rbxl) (보존)

이 시험판은 Phase 1-A 이동과 중력을 검증하기 위한 독립 빌드입니다. 채굴·건설·전투 및 승패 처리는 후속 단계입니다. 실제 Studio 렌더링 및 멀티플레이 실기 검증은 아직 남아 있습니다.

## 게임 목표

메인 모드는 **1 VS 1**입니다. 두 평행 지구가 시간 제한 안에 충돌합니다. 플레이어는 자원을 채굴하고 기술·무기·방어 시설을 강화하며, 일시적 초능력으로 상대 지구를 공격합니다. 상대 지구를 먼저 파괴한 행성은 성장 상태를 유지한 채 비슷한 레벨의 새 상대와 만나 경쟁을 이어갑니다.

![INCURSION key art](docs/concept-art/01_key_art.webp)

## 콘셉트 갤러리
- [01 — 키 아트](docs/concept-art/01_key_art.webp)
- [02 — 지구 접근 및 채굴·시설 확장](docs/concept-art/02_approach_and_industry.webp)
- [03 — 장비 가챠·출격 및 방어](docs/concept-art/03_arsenal_and_defense.webp)
- [04 — 초능력 가챠 및 상대 지구 비행](docs/concept-art/04_power_gacha_and_flight.webp)
- [05 — 파괴·충돌·다음 인커전](docs/concept-art/05_endings_and_next_round.webp)
- [06 — 인게임 HUD](docs/concept-art/06_hud_design.webp)
- [07 — B 방식: 실제 플레이 영역](docs/concept-art/07_playable_cap.webp)
- [08 — B 방식: 두 지구의 대향 전장](docs/concept-art/08_facing_planets.webp)
- [09 — B 방식: 플레이어 시점](docs/concept-art/09_ground_view.webp)
- [10 — 수직 상하 대치](docs/concept-art/10_vertical_opposition.webp)
- [11 — 45도 대각선 대치](docs/concept-art/11_diagonal_opposition.webp)
- [12 — 산맥과 완만한 초원, 시작 시점](docs/concept-art/12_spawn_meadow_mountains.webp)

콘셉트 이미지는 목표 아트 방향을 보여주는 AI 생성 시안이며, 현재 엔진의 실제 촬영 화면이 아닙니다.

## 문서
- [Phase 1-A 후속 개선 목록 및 다음 단계 (시승 피드백, 개발 전)](docs/PHASE_1A_V0_1_5_BACKLOG.md)
- [v0.1.4 카메라, 비행, 지형 개선 및 검증](docs/PHASE_1A_V0_1_4.md)
- [v0.1.3 구현 범위, 조작과 시험 방법](docs/PHASE_1A_V0_1_3.md)
- [v0.1.3 지상 시작 화면 콘셉트 및 지형 개선 설계 (개발 전)](docs/PHASE_1A_V0_1_3_TERRAIN_DESIGN.md)
- [Phase 1 — Planetary Warfare 상세 구현 설계](docs/PHASE_1_PLANETARY_WARFARE.md)
- [게임 디자인 문서](docs/GAME_DESIGN.md)
- [행성·중력·10분 라운드 상세 설계 (초안)](docs/PLANET_COMBAT_DESIGN_V0_2.md)
- [1v1 경제·성장·라운드 지속 설계 (초안)](docs/ECONOMY_PROGRESSION_V0_3.md)
- [아트 방향 및 장면별 명세](docs/ART_DIRECTION.md)
- [개발 로드맵·검증 및 구현 범위](docs/ROADMAP.md)

## 초기 기술 PoC (v0.0.1)
[원본 소스로 재빌드한 INCURSION-v0.0.1.rbxl](https://raw.githubusercontent.com/darkkyoung/Roblox_Incursion/main/builds/INCURSION-v0.0.1.rbxl)

Rojo에서 연결할 수 있는 규칙 및 저충실도 그레이박스입니다. 실제 출시 게임이 아닙니다.
- 행성 두 개, 점진적 거리 단축, HP에 비례한 복셀 지형 소실
- 채굴/재화/공유 행성 기술, 초능력·무기 가챠
- 쉴드 돔·대공 미사일 타워·전기 타워의 피해 완화
- 시간 제한·승리·양측 충돌·연속 라운드
- 서버 권한 규칙 및 기본 HUD
- 초능력 보유 시 상대 지구 이동 또는 자유 귀환 (실제 자유 비행 / 전투기 물리 / 탄도 / 게임 서버 간 매칭 / 저장은 후속 개발)

### v0.0.1 소스에서 실행
1. Rojo CLI와 Roblox Studio의 Rojo 플러그인을 설치합니다.
2. 저장소 루트에서 `rojo serve`를 실행합니다.
3. Studio의 **새 빈 Baseplate**에서 Rojo 플러그인 → Connect. 베이스플레이트를 제거합니다.
4. Studio Test 탭에서 서버 및 클라이언트 2개를 실행합니다.
5. 파란 광석에 가까이 접근하여 E로 채굴, HUD 버튼으로 가챠/건설/공격.
6. 로컬 독립 규칙 테스트: Lua 5.4 환경에서 `lua tests/round_state.lua` 또는 Linux의 liblua5.4 환경에서 `python3 tests/run_lua.py`.

Studio 클라이언트·멀티플레이 실기 검증은 아직 수행되지 않았습니다. 수치와 그래픽은 모두 미확정입니다.
