---
description: "MATLAB/Simulink/System Composer 빌드 스크립트 작성 시 적용되는 EGAS SampleRev.A 코딩 및 모델링 규약"
applyTo: "08_Outputs/egas_reva_mw/scripts/**/*.m"
---

# MATLAB / System Composer 빌드 스크립트 규약

- 모든 빌드 스크립트는 **멱등성(idempotent)**을 갖도록 작성하라: 기존 모델이나 Data Dictionary가 열려 있으면 안전하게 닫거나 갱신(`bdIsLoaded`, `Simulink.data.dictionary.closeAll`)한 뒤 재생성하라.
- **Solver 고정 계약**: 최상위 아키텍처 및 서브모델의 솔버는 Fixed-step `ode3`, `fundamentalSampleTimeSec = 0.001` (1 ms), `startTimeSec = 0.0`, `stopTimeSec = 3.0`, `enableMultiTasking = true`를 기준으로 일관되게 설정하라.
- **Data Dictionary 바인딩**: 모든 파라미터(`K_*`, `P_*`, `sg01Ftti`, `p1Fdti`, `p1Frti`, `l3Fdti`, `l3Frti`)와 `Simulink.Bus`는 Base Workspace가 아닌 `08_Outputs/egas_reva_mw/data/EGAS_RevA_Dict.sldd`에 저장하고 모델에 링크하라.
- **Stateflow 규약**: 모든 Stateflow 차트는 `ActionLanguage = 'MATLAB'`을 사용하고, 샘플 타임(10 ms / 1 ms / 40 ms)과 래치 정책(`selfHealingAfterDebounce` vs `powerCycleOnly`)을 SysML v2 바인딩 계약과 정확히 일치시켜라.
- **검증 코드 포함**: 스크립트 마지막에 반드시 `save_system` 및 게이트 검증(컴포넌트/포트 수 출력, `set_param(..., 'SimulationCommand', 'update')` 등)을 포함하라.
- **정적 분석 필수**: 스크립트 저장 후 실행 전에 반드시 MCP `check_matlab_code`로 경고/오류를 확인하라.
