EESchema Schematic File Version 4
EELAYER 29 0
EELAYER END
$Descr A4 11693 8268
encoding utf-8
Sheet 1 1
Title "OpenSWIM candidate JTAG and configuration control"
Rev "0.172"
Comment1 "Logical connector order only; unverified; not for fabrication"
$EndDescr
$Comp
L Connector_Generic:Conn_01x06 J1
U 1 1 66030000
P 4000 3000
F 0 "J1" H 4000 2600 50 0000 C CNN
F 1 "JTAG_CANDIDATE" H 4000 2700 50 0000 C CNN
 1 4000 3000
 1 0 0 -1
$EndComp
Wire Wire Line
	3800 2800 2600 2800
Text Label 2600 2800 0 50 ~ 0
JTAG_VREF_SENSE
Wire Wire Line
	3800 2900 2600 2900
Text Label 2600 2900 0 50 ~ 0
JTAG_TCK
Wire Wire Line
	3800 3000 2600 3000
Text Label 2600 3000 0 50 ~ 0
JTAG_TMS
Wire Wire Line
	3800 3100 2600 3100
Text Label 2600 3100 0 50 ~ 0
JTAG_TDI
Wire Wire Line
	3800 3200 2600 3200
Text Label 2600 3200 0 50 ~ 0
JTAG_TDO
Wire Wire Line
	3800 3300 2600 3300
Text Label 2600 3300 0 50 ~ 0
GND
Text Notes 1800 1800 0 60 ~ 0
J1 order is project-local candidate; verify cable and target voltage before use.
Text Notes 1800 1950 0 60 ~ 0
VREF sense only: target 3V3 connection and protection pending.
Text Notes 1800 4200 0 60 ~ 0
PROGRAMN: open-drain request; driver and pull-up pending.
Text Notes 1800 4350 0 60 ~ 0
INITN and DONE: monitor and bias pending exact electrical specification.
Text Notes 1800 4500 0 60 ~ 0
CFG0/1/2: do not populate straps until authoritative boot-mode table verified.
$EndSCHEMATC
