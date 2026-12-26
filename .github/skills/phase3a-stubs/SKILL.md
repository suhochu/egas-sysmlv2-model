---
name: phase3a-stubs
description: "Phase 3-A: 12개 Simulink/Stateflow Behavior 스텁 일괄 링크 및 EGAS_RevA_Arch Update Diagram 통과."
---

# Phase 3-A: Behavior 스텁 링크 및 Update Diagram 통과

`08_Outputs/egas_reva_mw/arch/EGAS_RevA_Arch.slx`의 모든 리프 컴포넌트에 아래 지정 파일명으로 Simulink Behavior 스텁(`08_Outputs/egas_reva_mw/models/*.slx`)을 생성·링크하는 `08_Outputs/egas_reva_mw/scripts/build_03a_stubs.m`을 제안(Propose)하고 실행해 줘:
- `SW_LC01_PvsDiag.slx` (`LC01_L1InputDiagnostics`, 10 ms)
- `SW_LC02_L1Control.slx` (`LC02_L1Control`, 10 ms)
- `SW_SUD_L2_1_PermTorque.slx` (`SUD_L2_1_PermissibleTorque`, 10 ms)
- `SW_SUD_L2_2_ActTorque.slx` (`SUD_L2_2_ActualTorque`, 10 ms)
- `SW_SUD_L2_3_ExcessJudge.slx` (`SUD_L2_3_ExcessJudge`, 10 ms)
- `SW_SUD_L2_4_ExtGuard.slx` (`SUD_L2_4_ExternalRequestGuard`, 10 ms)
- `SW_SUD_L2_5_ThrottleDiag.slx` (`SUD_L2_5_ThrottleActuatorDiag`, 10 ms)
- `SW_SUD_L2_6_Coordinator.slx` (`SUD_L2_6_SafeStateCoordinator`, 10 ms)
- `SW_LC04_L2Reaction.slx` (`LC04_L2Reaction`, 10 ms)
- `HW_LC05_OutputStage.slx` (`LC05_L2OutputStage`, 1 ms discrete)
- `HW_LC06_L3Monitor.slx` (`LC06_L3Monitor`, 40 ms discrete)
- `EGAS_Plant_Throttle.slx` (`HW_ThrottleActuator`), `EGAS_Plant_Engine.slx` (`Plant_EngineTorque`)

모든 스텁은 `EGAS_RevA_Dict.sldd`를 참조하고 출력 포트에 안전한 초기값(`NormalOperation`, 0 등)을 연결해, `set_param('EGAS_RevA_Arch', 'SimulationCommand', 'update')`가 에러 0건으로 통과하는지 검증해 줘.
