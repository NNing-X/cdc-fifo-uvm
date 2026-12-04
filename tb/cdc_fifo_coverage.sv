
class cdc_fifo_coverage extends uvm_component;

    `uvm_component_utils(cdc_fifo_coverage)

    virtual cdc_fifo_if vif;

    int unsigned write_samples = 0;
    int unsigned read_samples = 0;

    covergroup write_cg with function sample(
        bit write_en,
        bit full_flag,
        logic [DATA_WIDTH-1:0] data,
        bit address_wrap
    );

        option.per_instance = 1;

        write_cp: coverpoint write_en {
            bins idle = {0};
            bins active = {1};
        }

        full_cp: coverpoint full_flag {
            bins not_full = {0};
            bins full = {1};
        }

        data_cp: coverpoint data iff (write_en && !full_flag) {
            bins values[] = {[0:(1 << DATA_WIDTH)-1]};
        }

        full_transition_cp: coverpoint full_flag {
            bins asserted = (0 => 1);
            bins released = (1 => 0);
        }

        write_wrap_cp: coverpoint address_wrap {
            bins wrapped = {1};
        }

        write_full_cross: cross write_cp, full_cp;

    endgroup

    covergroup read_cg with function sample(
        bit read_en,
        bit empty_flag,
        bit address_wrap
    );

        option.per_instance = 1;

        read_cp: coverpoint read_en {
            bins idle = {0};
            bins active = {1};
        }

        empty_cp: coverpoint empty_flag {
            bins not_empty = {0};
            bins empty = {1};
        }

        empty_transition_cp: coverpoint empty_flag {
            bins asserted = (0 => 1);
            bins released = (1 => 0);
        }

        read_wrap_cp: coverpoint address_wrap {
            bins wrapped = {1};
        }

        read_empty_cross: cross read_cp, empty_cp;

    endgroup

    function new(string name = "cdc_fifo_coverage",
                 uvm_component parent = null);
        super.new(name, parent);

        write_cg = new();
        read_cg = new();
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual cdc_fifo_if)::get(
            this, "", "vif", vif
        )) begin
            `uvm_fatal("NO_VIF", "Coverage could not get virtual interface")
        end
    endfunction

    task run_phase(uvm_phase phase);

        int unsigned write_address = 0;
        int unsigned read_address = 0;

        fork

            forever begin
                @(vif.write_mon_cb);

                if (!vif.wnrst) begin
                    write_address = 0;
                end
                else if (!$isunknown({vif.write_mon_cb.winc, vif.write_mon_cb.wfull})) begin
                    bit accepted;
                    accepted = vif.write_mon_cb.winc && !vif.write_mon_cb.wfull;

                    write_cg.sample(
                        vif.write_mon_cb.winc,
                        vif.write_mon_cb.wfull,
                        vif.write_mon_cb.wdata,
                        accepted && write_address == FIFO_DEPTH - 1
                    );

                    if (accepted) begin
                        write_samples++;
                        write_address = (write_address + 1) % FIFO_DEPTH;
                    end
                end
            end

            forever begin
                @(vif.read_mon_cb);

                if (!vif.rnrst) begin
                    read_address = 0;
                end
                else if (!$isunknown({vif.read_mon_cb.rinc, vif.read_mon_cb.rempty})) begin
                    bit accepted;
                    accepted = vif.read_mon_cb.rinc && !vif.read_mon_cb.rempty;

                    read_cg.sample(
                        vif.read_mon_cb.rinc,
                        vif.read_mon_cb.rempty,
                        accepted && read_address == FIFO_DEPTH - 1
                    );

                    if (accepted) begin
                        read_samples++;
                        read_address = (read_address + 1) % FIFO_DEPTH;
                    end
                end
            end

        join

    endtask

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);

        `uvm_info(
            "COVERAGE",
            $sformatf(
                "Write coverage=%0.2f%% Read coverage=%0.2f%% Accepted writes=%0d reads=%0d",
                write_cg.get_inst_coverage(),
                read_cg.get_inst_coverage(),
                write_samples,
                read_samples
            ),
            UVM_LOW
        )
    endfunction

endclass
