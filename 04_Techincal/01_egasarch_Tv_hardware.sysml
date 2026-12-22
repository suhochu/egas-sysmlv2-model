package EgasArch_Tv_Hardware {
    doc
    /* SPES 2020 Technical Viewpoint — Physical Hardware Topology & Communication Resources (Sections 7.2.1, 7.2.3–7.2.5), defining strongly-typed power/clock domains, reusable physical ports and communication channels (`BUS-ADC`, `BUS-SO`, `BUS-DRV`), and the integrated `technicalEgasPlatform` (`TV-PLAT`) with 5 hardware nodes (`HW-PED`, `HW-MCU`, `HW-L3`, `HW-PWR`, `HW-THR`) and 10 typed physical connections. Realizes the hardware platform needed to prove physical independence (power/clock separation of L3 ASIC, MPU partitioning on MCU, hardwired shut-off paths to the actuator power stage) and quantify physical transport and switching delays. */
    private import ScalarValues::*;
    private import EgasArch_Common_Foundation::*;

    @AbstractionScope {
        fidelity = FidelityLevel::physicalHardware;
        excludedDomains = (
            ExclusionDomainKind::electricalCircuitLevel, ExclusionDomainKind::quantitativeFitPmhf,
        );
    }
    @ToolingBinding {
        targets = (
            ToolTargetKind::SysIDE, ToolTargetKind::SystemComposer, ToolTargetKind::FormalReasoner,
        );
        role = ToolArtifactRole::architectureStructure;
    }
    @ModelingAssumption {
        impact = AssumptionImpactKind::independenceFfi;
        requiresExternalValidation = true;
    }

    // =========================================================================
    // 1. Strongly-Typed Hardware Domain Enums & Reusable Base Resources
    // =========================================================================
    enum def PowerDomainKind {
        doc
        /* Enumeration of electrically isolated ECU power-supply domains (`vddMcu`, `vddL3Independent`, `vddPowerStage`). */
        enum vddMcu;
        enum vddL3Independent;
        enum vddPowerStage;
    }

    enum def ClockDomainKind {
        doc
        /* Enumeration of independent hardware clock domains (`clkMcu`, `clkL3Independent`). */
        enum clkMcu;
        enum clkL3Independent;
    }

    // Reused across `mcu`, `l3Asic`, and `Scheduler.hostNode` (in EgasArch_Tv_Tasks)
    part def EgasComputingResource :> ComputingResource {
        doc
        /* Physical computing node specializing SPES 2020 `ComputingResource` with typed `powerDomain`, `clockDomain`, and `asilCapability`. */
        attribute powerDomain : PowerDomainKind;
        attribute clockDomain : ClockDomainKind;
        attribute asilCapability : AsilLevel;
    }

    // Physical Hardware Interface Ports (Reused 4+ times across hardware nodes)
    port def PhysicalBusPort {
        doc
        /* Bidirectional serial bus port (`txFrame`, `rxFrame`) for CAN and SPI links. Contract: Reused across `vehicleCanIn`, `mcu.canInterface`, `mcu.spiQnaPort`, and `l3Asic.spiQnaPort`. */
        out item txFrame;
        in item rxFrame;
    }
    port def AnalogLinePort {
        doc
        /* Unidirectional analog voltage/signal port (`analogSignal : Real`). Contract: Connects pedal, throttle, and engine sensors to conjugated `~AnalogLinePort` ADC inputs. */
        out attribute analogSignal : Real;
    }
    port def PowerDrivePort {
        doc
        /* Unidirectional electrical power/PWM drive port (`driveSignal : Real`). Contract: Connects MCU control outputs and `powerStage` drivers to throttle motor and injectors. */
        out attribute driveSignal : Real;
    }
    port def DiscreteShutOffPort {
        doc
        /* Unidirectional discrete digital shut-off port (`shutOffActive : Boolean`). Contract: Drives hardwired L2 ICO (`mcu.l2IcoOut`) and L3 shut-off (`l3Asic.hardwiredShutOffOut`) into `powerStage` hardware AND-gate inputs. */
        out attribute shutOffActive : Boolean;
    }
    port def DiscreteSignalPort {
        doc
        /* Unidirectional discrete digital status/HMI port (`signalActive : Boolean`) for Terminal 15 ignition and optical dashboard warning. */
        out attribute signalActive : Boolean;
    }
    port def MechanicalLinkPort {
        doc
        /* Unidirectional physical/mechanical boundary port (`physicalValue : Real`) for driver pedal travel input and throttle intake air mass flow output. */
        out attribute physicalValue : Real;
    }

    // =========================================================================
    // 2. Reusable Physical Communication Channel Definitions (Reused 2+ times)
    // =========================================================================
    abstract connection def PhysicalCommunicationChannel {
        doc
        /* Abstract physical bus or hardwired channel carrying frames or analog/discrete signals with `transportDelay` and `hasEndToEndProtection`. */
        attribute transportDelay : DurationQuantity;
        attribute hasEndToEndProtection : Boolean;
    }

    connection def <'BUS-ADC'> AnalogSensorChannel :> PhysicalCommunicationChannel {
        doc
        /* Dual-channel analog wiring and ADC conversion channel (`transportDelay = 1 ms`, no E2E protection) for `PVS1`/`PVS2`, `TPS1`/`TPS2`, and engine sensors. */
        :>> hasEndToEndProtection = false;
        end sensorEnd;
        end mcuEnd : ~AnalogLinePort;
    }

    connection def <'BUS-SO'> HardwiredShutOffLine :> PhysicalCommunicationChannel {
        doc
        /* Dedicated discrete hardware shut-off line (`transportDelay = 1 ms`) routing L2 ICO or L3 independent shut-off directly to `powerStage`. */
        :>> hasEndToEndProtection = false;
        end sourceEnd : DiscreteShutOffPort;
        end targetEnd : ~DiscreteShutOffPort;
    }

    connection def <'BUS-DRV'> PowerDriveChannel :> PhysicalCommunicationChannel {
        doc
        /* Electrical power/PWM drive channel (`transportDelay = 1 ms`) linking `mcu`, `powerStage`, `throttleHw`, and external fuel injectors. */
        :>> hasEndToEndProtection = false;
        end driverEnd : PowerDrivePort;
        end loadEnd;
    }

    // =========================================================================
    // 3. Integrated Technical Hardware Platform Topology
    // Single-use hardware node `part def`s (5) and single-use bus `connection def`s (2)
    // are inlined directly as usages inside `technicalEgasPlatform`.
    // =========================================================================
    part <'TV-PLAT'> technicalEgasPlatform {
        doc
        /* Physical EGAS HW platform (5 nodes, 8 external physical boundary ports, 13 buses/lines). */
        port driverPedalIn : ~MechanicalLinkPort;
        port brakeIn : ~AnalogLinePort;
        port vehicleCanIn : PhysicalBusPort;
        port engineSensorIn : ~AnalogLinePort;
        port ignitionT15In : ~DiscreteSignalPort;
        port airIntakeOut : MechanicalLinkPort;
        port fuelInjectorOut : PowerDrivePort;
        port dashboardWarningOut : DiscreteSignalPort;

        part <'HW-PED'> pedalHw {
            doc
            /* Dual-channel PVS1/PVS2 pedal sensor HW (ASIL B). */
            attribute asilCapability : AsilLevel = AsilLevel::B;
            attribute channelCount : Integer = 2;

            port driverPedalIn : ~MechanicalLinkPort;
            port pvsAnalogOut : AnalogLinePort;
        }

        #egasFc part <'HW-MCU'> mcu : EgasComputingResource {
            doc
            /* Main MCU: L1/L2 tasks, MPU, dual ADC & L2 ICO. */
            :>> asil = AsilLevel::B;
            :>> isLockstepCore = false;
            :>> powerDomain = PowerDomainKind::vddMcu;
            :>> clockDomain = ClockDomainKind::clkMcu;
            :>> asilCapability = AsilLevel::B;
            attribute hasMpuProtection : Boolean;
            attribute hasDualAdcChannels : Boolean = true;

            port pvsAnalogIn : ~AnalogLinePort;
            port brakeAnalogIn : ~AnalogLinePort;
            port tpsAnalogIn : ~AnalogLinePort;
            port engineSensorIn : ~AnalogLinePort;
            port ignitionT15In : ~DiscreteSignalPort;
            port canInterface : PhysicalBusPort;
            port spiQnaPort : PhysicalBusPort;
            port powerStageCtrlOut : PowerDrivePort;
            port dashboardWarningOut : DiscreteSignalPort;
            port l2IcoOut : DiscreteShutOffPort {
                @SafetyMechanismElement {
                    smeId = "SME-PT-01";
                    elementKind = SmeElementKind::physicalPort;
                    role = SmScopeKind::reaction;
                    monitoringLevel = MonitoringLevel::L2;
                    asil = AsilLevel::B;
                    realizedPsmIds = "PSM-03";
                }
            }
        }

        #egasL3Mm part <'HW-L3'> l3Asic : EgasComputingResource {
            doc
            /* Independent L3 ASIC: Q&A & hardwired shut-off. */
            :>> asil = AsilLevel::B;
            :>> powerDomain = PowerDomainKind::vddL3Independent;
            :>> clockDomain = ClockDomainKind::clkL3Independent;
            :>> asilCapability = AsilLevel::B;
            attribute monitorsMcuPowerAndReset : Boolean = true;

            port ignitionT15In : ~DiscreteSignalPort;
            port spiQnaPort : ~PhysicalBusPort;
            port hardwiredShutOffOut : DiscreteShutOffPort {
                @SafetyMechanismElement {
                    smeId = "SME-PT-02";
                    elementKind = SmeElementKind::physicalPort;
                    role = SmScopeKind::reaction;
                    monitoringLevel = MonitoringLevel::L3;
                    asil = AsilLevel::B;
                    realizedPsmIds = "PSM-05";
                }
            }

            @SafetyMechanismElement {
                smeId = "SME-HW-01";
                elementKind = SmeElementKind::hwElement;
                role = SmScopeKind::endToEnd;
                monitoringLevel = MonitoringLevel::L3;
                asil = AsilLevel::B;
                realizedPsmIds = "PSM-05";
            }
        }

        #egasOutputStage part <'HW-PWR'> powerStage {
            doc
            /* Power stage: throttle/fuel drive & HW AND-gate. */
            :>> asil = AsilLevel::B;
            attribute powerDomain : PowerDomainKind = PowerDomainKind::vddPowerStage;
            attribute asilCapability : AsilLevel = AsilLevel::B;
            attribute hasIndependentHardwareShutOff : Boolean = true;
            attribute shutOffSwitchingTime : DurationQuantity;

            port mcuCtrlIn : ~PowerDrivePort;
            port ignitionT15In : ~DiscreteSignalPort;
            port l2IcoIn : ~DiscreteShutOffPort;
            port l3ShutOffIn : ~DiscreteShutOffPort;
            port throttleDriveOut : PowerDrivePort;
            port fuelInjectorOut : PowerDrivePort;

            @SafetyMechanismElement {
                smeId = "SME-HW-02";
                elementKind = SmeElementKind::hwElement;
                role = SmScopeKind::reaction;
                monitoringLevel = MonitoringLevel::L2;
                asil = AsilLevel::B;
                realizedPsmIds = ("PSM-02", "PSM-03", "PSM-04", "PSM-05",);
            }
        }

        part <'HW-THR'> throttleHw {
            doc
            /* Throttle body HW: DC motor, spring & TPS1/TPS2. */
            attribute asilCapability : AsilLevel = AsilLevel::B;
            attribute channelCount : Integer = 2;
            attribute defaultMechanicalSpringReturn : Boolean = true;

            port throttleDriveIn : ~PowerDrivePort;
            port tpsAnalogOut : AnalogLinePort;
            port airIntakeOut : MechanicalLinkPort;
        }

        // Typed Physical Communication Connections (referenced by 03_EgasArch_Tv_Deployment)
        connection pvsAnalogBus : AnalogSensorChannel
            connect pedalHw.pvsAnalogOut to mcu.pvsAnalogIn {
            @SafetyMechanismElement {
                smeId = "SME-CH-03";
                elementKind = SmeElementKind::physicalChannel;
                role = SmScopeKind::detection;
                monitoringLevel = MonitoringLevel::L1;
                asil = AsilLevel::B;
                realizedPsmIds = ("PSM-01", "PSM-02",);
            }
        }
        connection tpsAnalogBus : AnalogSensorChannel
            connect throttleHw.tpsAnalogOut to mcu.tpsAnalogIn {
            @SafetyMechanismElement {
                smeId = "SME-CH-04";
                elementKind = SmeElementKind::physicalChannel;
                role = SmScopeKind::detection;
                monitoringLevel = MonitoringLevel::L2;
                asil = AsilLevel::B;
                realizedPsmIds = "PSM-03";
            }
        }
        connection engineSensorBus : AnalogSensorChannel
            connect engineSensorIn to mcu.engineSensorIn {
            @SafetyMechanismElement {
                smeId = "SME-CH-05";
                elementKind = SmeElementKind::physicalChannel;
                role = SmScopeKind::detection;
                monitoringLevel = MonitoringLevel::L2;
                asil = AsilLevel::B;
                realizedPsmIds = "PSM-02";
            }
        }

        connection <'BUS-CAN'> vehicleCanBus : PhysicalCommunicationChannel
            connect vehicleCanIn to mcu.canInterface {
            doc
            /* E2E-protected CAN bus for external torque requests. */
            :>> hasEndToEndProtection = true;
            attribute frameCycleTime : DurationQuantity;

            @SafetyMechanismElement {
                smeId = "SME-CH-01";
                elementKind = SmeElementKind::physicalChannel;
                role = SmScopeKind::detection;
                monitoringLevel = MonitoringLevel::L2;
                asil = AsilLevel::B;
                realizedPsmIds = "PSM-04";
            }
        }

        connection <'BUS-SPI'> spiQnaBus : PhysicalCommunicationChannel
            connect mcu.spiQnaPort to l3Asic.spiQnaPort {
            doc
            /* Dedicated SPI link for L3 cyclic Q&A monitoring. */
            :>> hasEndToEndProtection = false;

            @SafetyMechanismElement {
                smeId = "SME-CH-02";
                elementKind = SmeElementKind::physicalChannel;
                role = SmScopeKind::detection;
                monitoringLevel = MonitoringLevel::L3;
                asil = AsilLevel::B;
                realizedPsmIds = "PSM-05";
            }
        }

        connection mcuToPowerStageCtrl : PowerDriveChannel
            connect mcu.powerStageCtrlOut to powerStage.mcuCtrlIn {
            @SafetyMechanismElement {
                smeId = "SME-CH-06";
                elementKind = SmeElementKind::physicalChannel;
                role = SmScopeKind::reaction;
                monitoringLevel = MonitoringLevel::L2;
                asil = AsilLevel::B;
                realizedPsmIds = "PSM-02";
            }
        }
        #egasShutoffPath connection l2IcoLine : HardwiredShutOffLine
            connect mcu.l2IcoOut to powerStage.l2IcoIn {
            :>> asil = AsilLevel::B;
            :>> sourceLevel = MonitoringLevel::L2;
            @SafetyMechanismElement {
                smeId = "SME-CH-07";
                elementKind = SmeElementKind::physicalChannel;
                role = SmScopeKind::reaction;
                monitoringLevel = MonitoringLevel::L2;
                asil = AsilLevel::B;
                realizedPsmIds = "PSM-03";
            }
        }
        #egasShutoffPath connection l3ShutOffLine : HardwiredShutOffLine
            connect l3Asic.hardwiredShutOffOut to powerStage.l3ShutOffIn {
            :>> asil = AsilLevel::B;
            :>> sourceLevel = MonitoringLevel::L3;
            @SafetyMechanismElement {
                smeId = "SME-CH-08";
                elementKind = SmeElementKind::physicalChannel;
                role = SmScopeKind::reaction;
                monitoringLevel = MonitoringLevel::L3;
                asil = AsilLevel::B;
                realizedPsmIds = "PSM-05";
            }
        }
        connection brakeSensorBus : AnalogSensorChannel connect brakeIn to mcu.brakeAnalogIn;
        connection ignitionT15McuLine : PhysicalCommunicationChannel
            connect ignitionT15In to mcu.ignitionT15In {
            :>> hasEndToEndProtection = false;
        }
        connection ignitionT15L3Line : PhysicalCommunicationChannel
            connect ignitionT15In to l3Asic.ignitionT15In {
            :>> hasEndToEndProtection = false;
        }
        connection ignitionT15PwrLine : PhysicalCommunicationChannel
            connect ignitionT15In to powerStage.ignitionT15In {
            :>> hasEndToEndProtection = false;
        }
        connection dashboardWarningLine : PhysicalCommunicationChannel
            connect mcu.dashboardWarningOut to dashboardWarningOut {
            :>> hasEndToEndProtection = false;
        }
        connection powerStageToThrottle : PowerDriveChannel
            connect powerStage.throttleDriveOut to throttleHw.throttleDriveIn;
        connection fuelInjectorDrive : PowerDriveChannel
            connect powerStage.fuelInjectorOut to fuelInjectorOut;

        // Mechanical boundary delegations
        bind driverPedalIn = pedalHw.driverPedalIn;
        bind airIntakeOut = throttleHw.airIntakeOut;
    }
} // package EgasArch_Tv_Hardware
