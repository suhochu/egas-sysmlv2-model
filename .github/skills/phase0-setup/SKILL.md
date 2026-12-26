---
name: phase0-setup
description: "Phase 0: MATLAB 툴박스 6종 점검, 08_Outputs/egas_reva_mw 프로젝트 폴더 초기화 및 PLAN.md/TASKS.md 수립."
---

# Phase 0: 환경 점검, 프로젝트 초기화 및 마스터 계획 수립

1. `detect_matlab_toolboxes`를 호출해 아래 6개 툴박스 설치 및 라이선스 가능 여부를 확인해 줘:
   - Simulink
   - System Composer
   - Stateflow
   - Requirements Toolbox
   - Simulink Test
   - Simulink Fault Analyzer
   (만약 `Simulink Fault Analyzer`가 없다면 Phase 4에서 Simulink Switch/Variant 기반 Fault Injection으로 대체할 계획을 명시해 줘.)

2. `08_Outputs/egas_reva_mw/` 아래에 다음 폴더 구조를 생성하고 MATLAB Path에 추가해 줘:
   - `data/` (`EGAS_RevA_Dict.sldd`, `EGAS_Safety_Profile.xml`)
   - `arch/` (`EGAS_RevA_Arch.slx`, `EGAS_RevA_Alloc.mldatx`)
   - `models/` (`SW_*.slx`, `HW_*.slx`, `EGAS_Plant_*.slx`)
   - `reqs/` (`EGAS_RevA_Requirements.slreqx`, `EGAS_RevA_TraceLinks.slmx`)
   - `tests/` (`EGAS_RevA_FTTI_Harness.slx`, `EGAS_RevA_FTTI_Tests.mldatx`)
   - `scripts/` (`build_01_*.m` ~ `build_04_*.m`)

3. Phase 1~4 전체 구축 일정을 담은 `08_Outputs/egas_reva_mw/PLAN.md`와 체크리스트 형태의 `TASKS.md`를 작성해 검토를 요청해 줘. 아직 MATLAB 모델은 생성하지 말고, MATLAB 버전·툴박스 확인 결과·생성된 경로를 표로 보고해 줘.
