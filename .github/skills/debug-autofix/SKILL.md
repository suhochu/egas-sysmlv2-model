---
name: debug-autofix
description: "Simulink 컴파일·포트 불일치·Stateflow 에러 발생 시 빌드 스크립트 자가 수정 루프 실행."
---

# Simulink 컴파일 / 포트 불일치 에러 자가 수정

방금 실행에서 발생한 MATLAB/Simulink 에러 로그를 분석해 줘.
1. 에러가 난 블록 경로, 포트 데이터 타입·차원·샘플 타임 불일치 원인을 3줄 이내로 특정해.
2. GUI를 임의로 고치지 말고 해당 단계의 `08_Outputs/egas_reva_mw/scripts/build_XX_*.m` 스크립트만 수정해.
3. `check_matlab_code` → `run_matlab_file` → `set_param('EGAS_RevA_Arch', 'SimulationCommand', 'update')` 순서로 재검증해 에러가 0건이 될 때까지 반복해 줘.
