# CDC FIFO UVM verification

The QuestaSim flow uses the SystemVerilog UVM testbench in `tb/`. See the [verification test plan](docs/test_plan.md) and [one-page report draft](docs/side_project_report.md).

## Run on a licensed QuestaSim host

On the existing Purdue ECN checkout or a fresh directory containing these files, put the licensed QuestaSim tools on PATH and run:

```sh
command -v vlib vlog vsim vcover
vsim -version
make run TEST=fifo_boundary_test
make coverage SEEDS='1 17 101'
```

The historical transcript identifies QuestaSim 2021.4 at `/package/eda/mg/questa2021.4/questasim/linux_x86_64`. Add that directory to PATH if it exists and use the host's existing license configuration.

Each regression prints its output directory under `results/run.*`. It contains compile and per-test transcripts, a pass/fail table and run metadata in `logs/`, per-test databases in `ucdb/`, and merged coverage in `reports/`. The script checks the UVM error and fatal totals, scoreboard summary and database output. It stops before merging if any case fails. The full-only test intentionally leaves 16 entries and may report `SCB_REMAINING`.

The export uses [Questa's vcover report commands](https://ww1.microchip.com/downloads/aemDocuments/documents/FPGA/swdocs/questasim/questa_sim_ref_2024_2.pdf#page=785). For submission, publish the reviewed `reports/coverage_summary.txt` and per-test logs from the chosen run at accessible URLs. Replace the pending links and coverage fields in the draft and append it as the last page of the main report.

The preserved [historical transcript](logs/historical_concurrent_random.log) came from the prior project conversation. Its 127/127 counts and zero errors describe the Nov 19, 2026 run. The transcript does not establish a current commit, seed, or coverage result.
