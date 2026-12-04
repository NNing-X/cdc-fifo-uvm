# CDC FIFO Verification

**Module overview.** The CDC FIFO transfers 4-bit data in order between separate write and read clock domains. The verified configuration holds 16 entries and uses synchronized Gray-coded pointers for full and empty detection. Each port has a clock, active-low reset, data bus, request signal, and status flag.

**Verification strategy.** Separate SystemVerilog UVM agents drive and monitor the two ports. A queue scoreboard checks each accepted read against accepted writes in FIFO order. Directed tests check reset and boundary behavior. A constrained-random virtual sequence varies burst lengths and idle delays while the two agents run concurrently.

| Scenario | Result |
|---|---|
| Reset | Historical pass, full low and empty high |
| Ordered write and read | Historical pass, 8 writes and 8 reads |
| Fill to capacity | Historical pass, 16 writes and 0 reads, expected queue warning |
| Concurrent random | Historical pass, 127 writes and 127 reads, zero errors |
| Blocked accesses and drain | Pending current regression |

The first four outcomes are from prior project records. The archived QuestaSim transcript supports the concurrent random result.

**Coverage summary.** RTL code coverage **[pending measured percentages]**. Functional coverage **[pending merged percentage]**. The covergroups track requests crossed with full or empty, flag transitions, accepted write values, and address wrap. The single-entry configuration and other clock ratios are outside this regression. **[Add major zero-hit bins or documented exclusions after reviewing the merged report.]**

**Submission links.** [GitHub repository](https://github.com/NNing-X/cdc-fifo-uvm) · [Test plan after publishing](https://github.com/NNing-X/cdc-fifo-uvm/blob/main/docs/test_plan.md) · **[Insert accessible coverage report URL]** · **[Insert accessible simulation log URL]**
