# Apple SWIM timing requirements

Primary reference: Apple drawing 343S0061-A, https://mirrors.apple2.org.za/www.bitsavers.org/pdf/apple/disk/sony/SWIM_343S0061-A_1988.pdf . Applicability to exact host and production variant remains to be confirmed.

| ID | Requirement | Limit | Source |
|---|---|---|---|
| T01 | FCLK high and low | >=30 ns each | Table 4 |
| T02 | FCLK period | >=60 ns | Table 4 |
| T03 | Address setup / hold | >=15 / 0 ns | Tables 5,6 |
| T04 | Write data setup / hold | >=35 / 10 ns | Table 5 |
| T05 | Read access | <=95 ns | Table 6 |
| T06 | D6:0 before rising D7 during selected read | >=50 ns | Table 6 |
| T07 | Select recovery | >=4 or 8 FCLK periods, setup bit 3 selects | Table 7 |
| T08 | Reset recovery | >=2 or 4 FCLK periods | Table 7 |
| T09 | Q3 rising to either DEV edge in synchronous mode | 1–200 ns | Table 8 |
| T10 | Q3 high / low | 260–300 / >=190 ns | Table 8 |
| T11 | Clocked output delay | <=55 ns | Table 9 |
| T12 | DEV rising to control output valid | <=55 ns | Table 11 |

Table 5 note: setup bit 0 high selects DEV rising capture; low selects Q3 capture if Q3 occurs during select, otherwise DEV rising. Current RTL lacks Q3 capture. Table 6 D7 sequencing applies to changes to a byte with D7 high during selection. Minimum DEV low width and maximum bus disable delay remain unresolved.

Electrical baseline (Tables 2,3): supply 4.75–5.25 V; ambient 0–70 C; general VIH >=2.0 V, FCLK/Q3 >=2.2 V, reset >=2.7 V; general VIL <=0.8 V, FCLK/Q3 <=0.6 V. These are original device requirements, not FPGA pin ratings.

All timing IDs remain open for physical qualification. Existing phase sweep is exploratory, not evidence of Apple compliance. Next tests: compliant address/data windows, Q3 capture, D7 sequencing and control-output latency. Include translator and board delays in external timing budget. Default commanded writes remain enabled.
