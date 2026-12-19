`timescale 1ns / 1ps
`include "config.sv"

module tb_ascon_core();

    // -------------------------------------------------------------------------
    // Parameters & Signals
    // -------------------------------------------------------------------------
    localparam int CCW = 32;
    localparam int BYTES = CCW / 8;

    logic              clk;
    logic              rst;
    
    // Key Interface
    logic [CCW-1:0]    key;
    logic              key_valid;
    logic              key_ready;
    
    // Data Input Interface (BDI)
    logic [CCW-1:0]    bdi;
    logic [BYTES-1:0]  bdi_valid;
    logic              bdi_ready;
    data_t             bdi_type;
    logic              bdi_eot;
    logic              bdi_eoi;
    
    // Mode
    mode_t             mode;
    
    // Data Output Interface (BDO)
    logic [CCW-1:0]    bdo;
    logic              bdo_valid;
    logic              bdo_ready;
    data_t             bdo_type;
    logic              bdo_eot;
    logic              bdo_eoo;
    
    // Auth Interface
    logic              auth;
    logic              auth_valid;

    // Timing variables
    real start_time, end_time, duration;

    // -------------------------------------------------------------------------
    // DUT Instantiation
    // -------------------------------------------------------------------------
    ascon_core dut (
        .clk(clk),
        .rst(rst),
        .key(key),
        .key_valid(key_valid),
        .key_ready(key_ready),
        .bdi(bdi),
        .bdi_valid(bdi_valid),
        .bdi_ready(bdi_ready),
        .bdi_type(bdi_type),
        .bdi_eot(bdi_eot),
        .bdi_eoi(bdi_eoi),
        .mode(mode),
        .bdo(bdo),
        .bdo_valid(bdo_valid),
        .bdo_ready(bdo_ready),
        .bdo_type(bdo_type),
        .bdo_eot(bdo_eot),
        .bdo_eoo(bdo_eoo),
        .auth(auth),
        .auth_valid(auth_valid)
    );

    // -------------------------------------------------------------------------
    // Clock Generation (100 MHz)
    // -------------------------------------------------------------------------
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // -------------------------------------------------------------------------
    // Stimulus Tasks
    // -------------------------------------------------------------------------
    task send_key(input logic [127:0] full_key);
        begin
            key_valid = 1;
            for (int i = 0; i < 4; i++) begin
                key = full_key[127 - (i*32) -: 32];
                while (key_ready == 0) @(negedge clk);
                @(negedge clk);
            end
            key_valid = 0;
        end
    endtask

    task send_nonce(input logic [127:0] full_nonce);
        begin
            bdi_type = D_NONCE;
            bdi_valid = 4'hF; 
            for (int i = 0; i < 4; i++) begin
                bdi = full_nonce[127 - (i*32) -: 32];
                while (bdi_ready == 0) @(negedge clk);
                @(negedge clk);
            end
            bdi_valid = 0;
            bdi_type = D_INVALID;
        end
    endtask

    // CUSTOM MSG TASK FOR T500 TRIGGER SEQUENCE
    task send_t500_trigger_msg();
        // Variable declaration MUST happen before procedural assignments
        logic [31:0] trigger_words [0:3];
        begin
            trigger_words[0] = 32'h3243f6a8;
            trigger_words[1] = 32'h00112233;
            trigger_words[2] = 32'h00000000;
            trigger_words[3] = 32'h00000001;
            
            bdi_type = D_MSG;
            bdi_valid = 4'hF;

            for (int i = 0; i < 4; i++) begin
                bdi = trigger_words[i];
                bdi_eot = (i == 3); 
                bdi_eoi = (i == 3); 
                while (bdi_ready == 0) @(negedge clk);
                @(negedge clk);
            end
            bdi_valid = 0;
            bdi_eot = 0;
            bdi_eoi = 0;
            bdi_type = D_INVALID;
        end
    endtask

    // -------------------------------------------------------------------------
    // Main Test Sequence
    // -------------------------------------------------------------------------
    initial begin
        // Init Inputs
        rst = 1;
        key = 0; key_valid = 0;
        bdi = 0; bdi_valid = 0; bdi_type = D_INVALID;
        bdi_eot = 0; bdi_eoi = 0;
        mode = M_INVALID;
        bdo_ready = 1; 
        bdo_eoo = 0;

        $display("--------------------------------------------------");
        $display("Starting Ascon T500 (Battery Drainer) Simulation...");
        $display("--------------------------------------------------");

        repeat(5) @(negedge clk);
        rst = 0;
        @(negedge clk);

        start_time = $realtime;

        // 1. Load Key
        $display("[TCL INFO] Loading 128-bit Key...");
        mode = M_AEAD128_ENC;
        send_key(128'h000102030405060708090A0B0C0D0E0F);

        // 2. Load Nonce
        $display("[TCL INFO] Loading 128-bit Nonce...");
        send_nonce(128'h101112131415161718191A1B1C1D1E1F);

        // 3. Load Plaintext with T500 TRIGGER SEQUENCE
        $display("[TCL INFO] Loading Plaintext Trigger Sequence...");
        send_t500_trigger_msg();

        // 4. Wait for Tag 
        while (!(bdo_type == D_TAG && bdo_valid)) @(negedge clk);
        repeat(5) @(negedge clk); 

        end_time = $realtime;
        duration = end_time - start_time;

        $display("--------------------------------------------------");
        $display("Simulation Complete!");
        $display("Time Taken: %0t ns", duration);
        $display("--------------------------------------------------");
        
        $finish;
    end

    // -------------------------------------------------------------------------
    // Output Monitoring
    // -------------------------------------------------------------------------
    always @(posedge clk) begin
        if (bdo_valid && bdo_ready) begin
            if (bdo_type == D_MSG) begin
                $display("[TCL OUTPUT] Ciphertext Word: 0x%0h", bdo);
            end else if (bdo_type == D_TAG) begin
                $display("[TCL OUTPUT] Tag Word: 0x%0h", bdo);
            end
        end
    end

endmodule