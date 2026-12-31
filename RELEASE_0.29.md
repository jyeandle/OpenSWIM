# Release 0.29 — documentary reconciliation
Baseline 0.27; 0.28 was an audit without archive.
Apple SWIM User's Reference rev 1.5, pp.20,23:
https://mirrors.apple2.org.za/www.bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf
Apple SWIM specification September 29 1987:
https://lisalist2.com/lisalist1/att-0818/APPLE_2_SWIM_SPEC_19870929.pdf
Register 2 is a CRC command during ACTION, IWM configuration otherwise. Added ACTION qualification to existing write-direction CRC request. Read-direction command behavior remains unresolved. IWM configuration bits 7:5 remain unimplemented; inactive writes are ignored rather than misrouted. FIFO clear initializes direction-dependent CRC; exact seeds remain to be reconciled. Preserve phase direction across modes; audit pending. ACTION write-error clearing already present. No new testbench; compilation and simulation blocked by absent GHDL. Physical writes remain disabled by default. No claim of silicon compatibility.
