# Release 0.34 — IWM receive acknowledgment regression

No functional RTL changes. Existing serial receiver gives byte completion priority over same-clock read acknowledgment. Expanded tb_iwm_serial to test that collision, unread-byte replacement and sticky overrun. These are current implementation policies, not verified original silicon behavior.

Remaining issue: a host read spans multiple clocks; its delayed acknowledgment may clear a byte completed after the host sampled the data. A transaction-associated receive generation or equivalent handshake needs design and original timing reconciliation. D7-only capture does not guarantee whole-byte coherency. No new primary-source evidence.

GHDL unavailable; tests not compiled or simulated. Physical write and experimental options unchanged.
