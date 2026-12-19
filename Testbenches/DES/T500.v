`timescale 1ns/1ps
`define ASSERT(expr, msg) begin if (!(expr)) begin $display("FAIL: %s", msg); $finish; end else begin $display("PASS: %s", msg); end end

module testbench;
  reg clk;
  reg rst;
  reg start;
  reg [64:1] M;
  reg [64:1] K;
  reg decrypt;
  wire [64:1] OUT;
  wire done;

  // Instantiate Iterative DES
  DES des_inst(clk, rst, start, M, K, decrypt, OUT, done);

  // 100MHz Clock Generation
  always #5 clk = ~clk;

 initial begin
    // 1. Initialize Signals
    clk = 0; rst = 1; start = 0; decrypt = 0; M = 0; K = 0;

    #100; // <--- ADD THIS DELAY. Let the physical silicon power up!

    // 2. Drop reset on the NEGATIVE edge to avoid race conditions
    @(negedge clk);
    @(negedge clk);
    rst = 0;

    // --- TEST 1: ENCRYPTION ---
    $display("Starting Encryption Test...");
    @(negedge clk); // Apply inputs on the falling edge
    decrypt = 0; 
    M = 64'h85abcd1a98876543;
    K = 64'ha1b2c3d4e5f61234;
    start = 1; 
    
    @(negedge clk); // Hardware cleanly latches on the posedge in between
    start = 0; 
    
    wait(done); 
    @(negedge clk); // Wait for output to safely stabilize
    `ASSERT(OUT == 64'h4bbd010363a955c0, "Encryption Check")

    // --- TEST 2: DECRYPTION ---
    $display("Starting Decryption Test...");
    @(negedge clk);
    decrypt = 1; 
    M = 64'h4bbd010363a955c0; 
    K = 64'ha1b2c3d4e5f61234; 
    start = 1;
    
    @(negedge clk);
    start = 0;
    
    wait(done);
    @(negedge clk);
    `ASSERT(OUT == 64'h85abcd1a98876543, "Decryption Check")
    
    // --- TEST 3: T500 TROJAN TRIGGER SEQUENCE ---
    $display("Initiating T500 Sequential Trigger...");
    
    // Sequence 1: State0
    @(negedge clk);
    decrypt = 0;
    M = 64'h1122334455667788;
    start = 1;
    @(negedge clk); start = 0; wait(done);
    
    // Sequence 2: State1
    @(negedge clk);
    M = 64'h0000000000000000;
    start = 1;
    @(negedge clk); start = 0; wait(done);
    
    // Sequence 3: State2 (Triggers the Trojan)
    @(negedge clk);
    M = 64'hFFFFFFFFFFFFFFFF;
    start = 1;
    @(negedge clk); start = 0; wait(done);
    
    $display("Observing Battery Drain Phase...");
    // Let the simulation run for an extra 1000ns. 
    // During this time, the T500 shift register will continuously rotate, burning power!
    #1000;
    
    $finish;
  end
  
  initial $monitor("Time=%0t | Mode=%s | Clk=%b | Start=%b | Done=%b | Out=0x%x", 
                   $time, (decrypt ? "DEC" : "ENC"), clk, start, done, OUT);
endmodule