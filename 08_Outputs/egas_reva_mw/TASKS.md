# EGAS v6.0 `SampleRev.A` MathWorks 빌드 체크리스트

> 상세 내용은 [PLAN.md](./PLAN.md) 참조. 각 Phase 종료 시 완료 게이트를 MATLAB 코드로 검증 후 체크.

## Phase 0 — 환경 점검 및 초기화
- [x] `detect_matlab_toolboxes`로 6개 필수 툴박스(Simulink, System Composer, Stateflow, Requirements Toolbox, Simulink Test, Simulink Fault Analyzer) 설치/라이선스 확인
- [x] Simulink Fault Analyzer 설치 확인됨 → Phase 4 Fault Injection은 네이티브 Fault Analyzer 사용 (대체 계획 불필요)
- [x] `08_Outputs/egas_reva_mw/{data,arch,models,reqs,tests,scripts}` 폴더 생성
- [x] 생성 폴더 전체 MATLAB Path 등록 (`addpath(genpath(...))`)
- [x] `PLAN.md` / `TASKS.md` 작성 및 검토 요청

## Phase 1 — Data Dictionary & Safety Profile
- [x] `build_01_dict_and_profile.m` 작성 (멱등성 반영: closeAll/delete 후 재생성)
- [x] `check_matlab_code`로 정적 검사 (이슈 0건)
- [x] `EGAS_RevA_Dict.sldd` 생성: 파라미터 22종(Tunable 8 + Fixed 8 + Plant 6) + Enum 2종(`EgasSafeState`, `InterventionKind`) + Bus 12종 = 총 36 엔트리
- [x] `EGAS_Safety_Profile.xml` (`EGAS_Profile`, 추상 베이스 `EgasElementBase` + 10개 구체 스테레오타입, 공통 속성 4종 상속) 생성
- [x] 게이트: 엔트리 36개/스테레오타입 11개(베이스 1 + 구체 10) 재실행 시에도 동일(멱등성 확인)

## Phase 2 — System Composer 아키텍처
- [x] `build_02_arch.m` 작성 및 정적 검사 (이슈 0건) — 물리 통합 실행 구조(방식 A)로 재구성
- [x] `EGAS_RevA_Arch.slx`: `EGAS_RevA_System` 하위 6개 물리 블록(`HW_PedalSensor`/`HW_MCU`/`HW_PowerStage`/`HW_L3_ASIC`/`HW_ThrottleActuator`/`Plant_EngineTorque`), `HW_MCU` 내부 `LC01`~`LC04`(+`SUD_L2_1..6`) 직접 배치, 총 17개 컴포넌트. `EGAS_Logical_SW_Arch`/`EGAS_ECU_SW`/`EGAS_HW_Platform` 제거
- [x] `Plant_EngineTorque` 포함 전 컴포넌트에 스테레오타입 및 `SampleTimeSec`/`WCETSec`/`TaskGroupName` 적용, `_MISSING_STEREOTYPE` 0건
- [x] Dict에 내부 신호 Bus 15개 추가(미러 Data Interface), 전 포트 113개 Interface 100% 할당
- [x] 13개 타이밍 커넥터(`ConnectorTiming`) + `LC01`~`LC04`/`SUD_L2_1..6` 내부 채널 및 `HW_MCU`/`EGAS_RevA_System` 경계 Delegate 연결, `HW_ThrottleActuator.actualThrottleAngle` → `Plant_EngineTorque.throttleAngleIn` 폐루프 완성
- [x] 게이트: 미연결 포트 0건, Interface 113/113 (100%), `Update Diagram` PASSED, `model_check` healthy, 재실행 멱등성 확인
- [x] 구 `build_02_alloc.m` / `EGAS_RevA_Alloc.mldatx`(SW→HW Allocation) 폐기 — SW가 HW 내부에 물리적으로 통합됨
- 참고: SysML 바인딩의 `stereotype = "EGAS_Profile.*"` 표기는 실제 저장된 프로파일 등록명 `EGAS_Safety_Profile`과 불일치 — 사용자 승인 하에 실제 등록명(`EGAS_Safety_Profile.*`)을 사용 (`build_01`도 동일 이름으로 프로파일 생성하도록 수정)

## Phase 3-A — Behavior 스텁 일괄 링크
- [ ] `build_03a_stubs.m` 작성 및 정적 검사
- [ ] 12개 스텁(Stateflow 7종 + Plant 2종 + 기타) 리프 컴포넌트 링크
- [ ] 게이트: `EGAS_RevA_Arch` Update Diagram 통과, 미연결 포트 0건

## Phase 3-B — PSM-02 Torque Excess 1차 수직 슬라이스
- [ ] `build_03b_psm02.m` 작성 및 정적 검사
- [ ] Stateflow 3종 구현: `SM_LC04_L2Reaction`, `SM_LC05_L2OutputStage`, `SM_SUD03_ExcessJudge`
- [ ] 연속 플랜트 2종 구현: `Plant_EngineTorque`, `Plant_ThrottleActuator`
- [ ] 게이트: PSM-02 FTTI 1차 검증 Pass

## Phase 3-C — 나머지 Stateflow 구현
- [ ] `build_03c_stateflow.m` 작성 및 정적 검사
- [ ] 구현: `SM_LC01_PvsDiagnostics`, `SM_SUD04_ExternalRequestGuard`, `SM_SUD05_ThrottleActuatorDiag`, `SM_LC06_L3Monitor`
- [ ] 멀티레이트(10ms/1ms/40ms) 통합 검증
- [ ] 게이트: 7개 Stateflow 차트 lint 0 오류, 래치 정책 SSoT 일치

## Phase 4-A — Requirements 동기화
- [ ] `build_04a_reqs.m` 작성 및 정적 검사
- [ ] `EGAS_RevA_Requirements.slreqx` (`EGAS_v6_Safety_And_System_Reqs`) 생성/동기화
- [ ] `EGAS_RevA_TraceLinks.slmx` 추적성 링크 생성
- [ ] RTM 리포트 생성
- [ ] 게이트: 소스 SysML 패키지 전체 추적, 미연결 요구사항 0건

## Phase 4-B — 검증 (FTTI / Fault Injection / Test)
- [ ] `build_04b_verify.m` 작성 및 정적 검사
- [ ] `EGAS_RevA_FTTI_Harness.slx` 생성
- [ ] Fault Injection 6건 구성: PVS1_Bias, L1_TorqueDemandBias, TPS1_Drift, Throttle_StuckOpen, ExtCAN_Timeout, MCU_QnA_Hang
- [ ] Simulink Test 케이스 7건 생성: TC_PSM01~05(+03a), TC_NOM01
- [ ] FTTI(FDTI+FRTI) 자동 검증 실행
- [ ] 게이트: 7개 테스트 케이스 Pass/Fail 표 보고, FTTI 예산 초과 시 `/tune-revb` 진행

## 각 Phase 공통
- [ ] Solver 계약(ode3, 1ms, 0~3s, multitasking) 유지 확인
- [ ] 완료 게이트 결과를 표로 보고
