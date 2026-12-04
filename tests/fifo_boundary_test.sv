class fifo_boundary_test extends base_test;

    `uvm_component_utils(fifo_boundary_test)

    function new(string name = "fifo_boundary_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);

        write_sequence wseq;
        read_sequence rseq;

        phase.raise_objection(this);
        reset_dut();

        wseq = write_sequence::type_id::create("wseq");
        rseq = read_sequence::type_id::create("rseq");
        wseq.num_writes = FIFO_DEPTH;
        rseq.num_reads = FIFO_DEPTH;

        // Drive rejected requests between active clock edges while the agents are idle.
        @(negedge vif.rclk);
        if (vif.rempty !== 1'b1)
            `uvm_error("FIFO_BOUNDARY", "Expected empty before blocked read")
        vif.rinc = 1'b1;
        @(negedge vif.rclk);
        vif.rinc = 1'b0;
        if (vif.rempty !== 1'b1 || env.scoreboard.read_count != 0)
            `uvm_error("FIFO_BOUNDARY", "Read while empty changed FIFO state")

        wseq.start(env.w_agent.sequencer);

        @(negedge vif.wclk);
        if (vif.wfull !== 1'b1)
            `uvm_error("FIFO_BOUNDARY", "Expected full before blocked write")
        vif.wdata = ~env.scoreboard.expected_queue[0];
        vif.winc = 1'b1;
        @(negedge vif.wclk);
        vif.winc = 1'b0;
        if (vif.wfull !== 1'b1 || env.scoreboard.write_count != FIFO_DEPTH)
            `uvm_error("FIFO_BOUNDARY", "Write while full changed FIFO state")

        repeat (4) @(negedge vif.rclk);
        rseq.start(env.r_agent.sequencer);
        repeat (4) @(negedge vif.wclk);

        if (env.scoreboard.write_count != FIFO_DEPTH ||
            env.scoreboard.read_count != FIFO_DEPTH ||
            env.scoreboard.expected_queue.size() != 0 ||
            vif.rempty !== 1'b1 || vif.wfull !== 1'b0)
            `uvm_error("FIFO_BOUNDARY", "FIFO did not recover after drain")

        phase.drop_objection(this);

    endtask

endclass
