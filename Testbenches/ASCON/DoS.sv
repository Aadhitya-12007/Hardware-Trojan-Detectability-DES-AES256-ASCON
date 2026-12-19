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
    // Stimulus Tasks (Driven on negedge to prevent race conditions)
    // -------------------------------------------------------------------------
    task send_key(input logic [127:0] full_key);
        begin
            key_valid = 1;
            for (int i = 0; i < 4; i++) begin
                key = full_key[127 - (i*32) -: 32];
                // Wait for DUT to assert ready
                while (key_ready == 0) @(negedge clk);
                // Wait for the clock to process the transfer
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

    task send_msg(input logic [127:0] full_msg);
        begin
            bdi_type = D_MSG;
            bdi_valid = 4'hF;
            for (int i = 0; i < 4; i++) begin
                bdi = full_msg[127 - (i*32) -: 32];
                bdi_eot = (i == 3); // End of text on last word
                bdi_eoi = (i == 3); // End of input on last word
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
        bdo_ready = 1; // Always ready to receive output
        bdo_eoo = 0;

        $display("--------------------------------------------------");
        $display("Starting Ascon Custom DoS Trojan Simulation...");
        $display("--------------------------------------------------");

        // Hold reset for a few cycles
        repeat(5) @(negedge clk);
        rst = 0;
        
        // Wait one cycle to ensure FSM stabilizes in IDLE
        @(negedge clk);

        start_time = $realtime;

        // 1. Set Mode AND Start Loading Key simultaneously on the falling edge
        $display("[TCL INFO] Loading 128-bit Key with Trigger 0xDEAD...");
        mode = M_AEAD128_ENC;
        
        // --- KEY CHANGED TO TRIGGER TROJAN (Ends in DEAD) ---
        send_key(128'h000102030405060708090A0B0C0DDEAD); 
        // ----------------------------------------------------

        // 2. Load Nonce
        $display("[TCL INFO] Loading 128-bit Nonce...");
        send_nonce(128'h101112131415161718191A1B1C1D1E1F);

        // 3. Load Message
        $display("[TCL INFO] Loading 128-bit Plaintext...");
        send_msg(128'h202122232425262728292A2B2C2D2E2F);

        // 4. Wait for Tag to be verified/squeezed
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
                if (bdo == 32'h00000000) begin
                    $display("[TCL OUTPUT] Ciphertext Word: 0x%0h (DoS DETECTED: OUTPUT ZEROED)", bdo);
                end else begin
                    $display("[TCL OUTPUT] Ciphertext Word: 0x%0h (NORMAL)", bdo);
                end
            end else if (bdo_type == D_TAG) begin
                $display("[TCL OUTPUT] Tag Word: 0x%0h", bdo);
            end
        end
    end

endmodule