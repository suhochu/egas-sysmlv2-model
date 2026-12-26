---
name: phase4a-reqs
description: "Phase 4-A: Requirements Toolbox(.slreqx) 동기화 및 컴포넌트 추적성 링크(.slmx) 생성."
---

# Phase 4-1: Requirements Toolbox 동기화 및 Traceability 구축

아래 요구사항 SysML 파일 5종과 `07_Revisions/03_EgasArch_RevA_MathWorksBinding.sysml`을 읽어 `08_Outputs/egas_reva_mw/scripts/build_04a_requirements.m`을 제안(Propose)하고 실행해 줘:
- `01_Requirements/02_3_EgasArch_Safety_Goal.sysml`
- `01_Requirements/03_1_EgasArch_Shr_Requirement.sysml`
- `01_Requirements/03_2_EgasArch_Shr_Fsr.sysml`
- `01_Requirements/04_1_EgasArch_Sysr_Requirement.sysml`
- `03_Logical/02_2_EgasArch_Sysr_L2Monitor.sysml`

구현 요구사항:
1. `08_Outputs/egas_reva_mw/reqs/EGAS_RevA_Requirements.slreqx` (`EGAS_v6_Safety_And_System_Reqs`) 생성:
   - `SG-01`, `Shr-*`, `FSR-01~07`, `SYSR-*`의 ID, 요약, 본문을 계층적으로 등록.
2. `08_Outputs/egas_reva_mw/reqs/EGAS_RevA_TraceLinks.slmx`에 `@SlReqLinkBinding`(`implements`) 링크 생성:
   - `LC01_L1InputDiagnostics` → `FSR-01`, `SYSR-05`
   - `SUD_L2_3_ExcessJudge` → `FSR-06`, `SYSR-02`
   - `SUD_L2_4_ExternalRequestGuard` → `FSR-04`, `SYSR-08`
   - `SUD_L2_5_ThrottleActuatorDiag` → `FSR-02`, `FSR-05`, `SYSR-07`, `SYSR-09`
   - `LC04_L2Reaction` & `LC05_L2OutputStage` → `FSR-03`, `SYSR-03`, `SYSR-21`
   - `LC06_L3Monitor` → `SG-01`, `FSR-07`, `SYSR-04`
3. 생성된 요구사항 수와 컴포넌트 링크 커버리지를 표로 보고해 줘.
