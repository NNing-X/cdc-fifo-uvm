# CDC FIFO UVM test plan

The regression elaborates a 16-entry, 4-bit FIFO with a 20 ns write clock and a 10 ns read clock. Independent UVM agents generate and monitor traffic. A queue scoreboard compares accepted read data against accepted writes in order. Directed checks verify flag state, accepted counts, and residual queue size.

| Scenario | Test and expected outcome | Coverage evidence |
|---|---|---|
| Reset | `reset_test` checks full low and empty high during and after reset. | Directed flag checks and reset code coverage |
| Ordered transfer and empty recovery | `multiple_write_read_test` writes and reads eight entries and checks an empty queue and asserted empty flag. | Accepted read/write crosses and empty transitions |
| FIFO full | `fifo_full_test` accepts 16 writes, asserts full, and leaves the queue populated. The remaining-entries warning is expected. | Full assertion and full/idle bin |
| Rejected accesses and recovery | `fifo_boundary_test` attempts a read while empty and a write while full, then drains the FIFO and checks data integrity, flags, and counts. | Empty/active read, full/active write, flag transitions, and accepted address wrap |
| Concurrent random traffic | `concurrent_random_test` runs ten iterations per seed with randomized bursts and idle delay. Check counts, ordering, and final drain for each seed. | Accepted data values, request/flag crosses, and address wrap |
| Other parameters and clocks | Depth 1, write-clock-faster and additional phase relationships remain future configurations. | Separate elaborations and test runs needed |

Report merged functional coverage from the covergroups and RTL code coverage by available metric. Review zero-hit bins in the detailed export. Address wrap is inferred from accepted operations modulo FIFO depth. The default regression uses one clock configuration and does not characterize physical CDC behavior or metastability.
