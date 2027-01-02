# Current write capability policy

Qualified revisions 2b67f58 and 37a3385 remove the artificial write-disable generic and obsolete FPGA workflow variables. Both IWM and ISM support normal writes without manual arm, software override, jumper or read-only population option. Populate both write paths in the intended adapter. All earlier manual-arm and read-only proposals are historical, not production requirements.

Retain native media write-protect behavior, reset, startup qualification, controller fault handling and electrical isolation. Candidate active-low request equation: WRREQ_N = NOT (RUN_OK AND CORE_WRREQ). WRDATA follows the core during qualified operation and assumes verified inactive behavior otherwise. Physical polarity, loading, driver and power-off behavior remain unverified. Connectivity and schematic migration remain pending; this policy is not circuit qualification.
