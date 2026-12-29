# INCURSION

> **FILAMENT** · Roblox · 원형 행성 생존 경쟁 (Planet Survival RPG / Tycoon PvP)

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

콘셉트 이미지는 목표 아트 방향을 보여주는 AI 생성 시안이며, 현재 엔진의 실제 촬영 화면이 아닙니다.

## 문서
- [Phase 1 — Planetary Warfare 상세 구현 설계 (개발 전)](docs/PHASE_1_PLANETARY_WARFARE.md)
- [게임 디자인 문서](docs/GAME_DESIGN.md)
- [행성·중력·10분 라운드 상세 설계 (초안)](docs/PLANET_COMBAT_DESIGN_V0_2.md)
- [1v1 경제·성장·라운드 지속 설계 (초안)](docs/ECONOMY_PROGRESSION_V0_3.md)
- [아트 방향 및 장면별 명세](docs/ART_DIRECTION.md)
- [개발 로드맵·검증 및 구현 범위](docs/ROADMAP.md)

## 초기 기술 PoC (v0.0.1)
Rojo에서 연결할 수 있는 규칙 및 저충실도 그레이박스입니다. 실제 출시 게임이 아닙니다.
- 행성 두 개, 점진적 거리 단축, HP에 비례한 복셀 지형 소실
- 채굴/재화/공유 행성 기술, 초능력·무기 가챠
- 쉴드 돔·대공 미사일 타워·전기 타워의 피해 완화
- 시간 제한·승리·양측 충돌·연속 라운드
- 서버 권한 규칙 및 기본 HUD
- 초능력 보유 시 상대 지구 이동 또는 자유 귀환 (실제 자유 비행 / 전투기 물리 / 탄도 / 게임 서버 간 매칭 / 저장은 후속 개발)

### 실행
1. Rojo CLI와 Roblox Studio의 Rojo 플러그인을 설치합니다.
2. 저장소 루트에서 `rojo serve`를 실행합니다.
3. Studio의 **새 빈 Baseplate**에서 Rojo 플러그인 → Connect. 베이스플레이트를 제거합니다.
4. Studio Test 탭에서 서버 및 클라이언트 2개를 실행합니다.
5. 파란 광석에 가까이 접근하여 E로 채굴, HUD 버튼으로 가챠/건설/공격.
6. 로컬 독립 규칙 테스트: Lua 5.4 환경에서 `lua tests/round_state.lua` 또는 Linux의 liblua5.4 환경에서 `python3 tests/run_lua.py`.

Studio 클라이언트·멀티플레이 실기 검증은 아직 수행되지 않았습니다. 수치와 그래픽은 모두 미확정입니다.
