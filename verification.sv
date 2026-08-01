//interface
interface alu_if(input logic clk);
    
  logic [15:0] a;
  logic [15:0] b;
  logic [3:0] sel;
  logic [15:0] out;
    logic carryout;
endinterface
//transaction
class alu_tx;
  
  rand bit [15:0] a;
  rand bit [15:0] b;
  rand bit [3:0] sel;

  bit [15:0] out;
    bit carryout;

    function void display(string msg="");
        $display("%s a=%0d b=%0d sel=%0d out=%0d carry=%0b",
                 msg,a,b,sel,out,carryout);
    endfunction
endclass
//generator
class alu_gen;
  mailbox #(alu_tx) gen2driv;

  function new(mailbox #(alu_tx) mbox);
        this.gen2driv = mbox;
    endfunction

    task run();
      repeat (500) begin
            alu_tx tx = new();
            assert(tx.randomize());
            gen2driv.put(tx);
        end
    endtask
endclass
//driver
class alu_driver;
    virtual alu_if vif;
  mailbox #(alu_tx) gen2driv;

  function new(mailbox #(alu_tx) mbox, virtual alu_if vif);
        this.gen2driv = mbox;
        this.vif = vif;
    endfunction
task run();
    alu_tx tx;
    forever begin
        gen2driv.get(tx);

        @(posedge vif.clk);
        vif.a   <= tx.a;
        vif.b   <= tx.b;
        vif.sel <= tx.sel;
    end

endtask
endclass
//monitor
class alu_monitor;
    virtual alu_if vif;
  mailbox #(alu_tx) mon2scb;

  function new(mailbox #(alu_tx) mbox, virtual alu_if vif);
        this.mon2scb = mbox;
        this.vif = vif;
    endfunction

   task run();
    alu_tx tx;
    forever begin
        @(posedge vif.clk);
        #1;          // wait one delta cycle
        tx = new();
        tx.a = vif.a;
        tx.b = vif.b;
        tx.sel = vif.sel;
        tx.out = vif.out;
        tx.carryout = vif.carryout;
        mon2scb.put(tx);
    end

endtask
endclass
//scoreboard
class alu_scoreboard;
  mailbox #(alu_tx) mon2scb;
  bit [15:0] exp_out;
   bit exp_carry;
  bit [16:0] temp;

  function new(mailbox #(alu_tx) mbox);
        this.mon2scb = mbox;
    endfunction

    task run();
        forever begin
            alu_tx tx;
            mon2scb.get(tx);
            case(tx.sel)

    // Addition
    4'b0000: begin
        temp = {1'b0, tx.a} + {1'b0, tx.b};
      exp_out   = temp[16:0];
      exp_carry = temp[16];
    end

    // Subtraction
    4'b0001: begin
        temp = {1'b0, tx.a} - {1'b0, tx.b};
      exp_out   = temp[16:0];
      exp_carry = temp[16];
    end

    // Multiplication
    4'b0010: begin
        exp_out   = tx.a * tx.b;
        exp_carry = 0;
    end
     4'b0011: begin
        exp_out   = tx.a / tx.b;
        exp_carry = 0;
    end         

    // AND
    4'b0100: begin
        exp_out   = tx.a & tx.b;
        exp_carry = 0;
    end

    // OR
    4'b0101: begin
        exp_out   = tx.a | tx.b;
        exp_carry = 0;
    end

    // XOR
    4'b0110: begin
        exp_out   = tx.a ^ tx.b;
        exp_carry = 0;
    end

    // XNOR
    4'b0111: begin
        exp_out   = ~(tx.a ^ tx.b);
        exp_carry = 0;
    end

    // Greater than
    4'b1000: begin
        exp_out   = (tx.a > tx.b) ? 8'd1 : 8'd0;
        exp_carry = 0;
    end
     
    // Right shift          
    4'b1001: begin
        exp_out   = tx.a>>1;
        exp_carry = 0;
    end
              
    // left shift          
    4'b1010: begin
        exp_out   = tx.a<<1;
        exp_carry = 0;
    end
              
    // arithmatic right shift          
    4'b1011: begin
        exp_out   = tx.a>>>1;
        exp_carry = 0;
    end
              
    // increament by 1          
    4'b1100: begin
        exp_out   = tx.a +16'd1;
        exp_carry = 0;
    end
     
     // decreament by 1         
     4'b1101: begin
        exp_out   = tx.a - 16'd1;
        exp_carry = 0;
    end
              
     //right rotation         
     4'b1110: begin
       exp_out   ={tx.a[14:0],tx.a[15]};
        exp_carry = 0;
    end
          
    // left rotation          
    4'b1111: begin
      exp_out   = {tx.a[0],tx.a[14:0]};
        exp_carry = 0;
    end
         
endcase
          if(tx.out !== exp_out || tx.carryout !== exp_carry) begin
                tx.display("FAIL:");
               $error("Mismatch: a=%0d b=%0d sel=%0d Got out=%0d carry=%0b Expected out=%0d carry=%0b",
       tx.a, tx.b, tx.sel,
       tx.out, tx.carryout,
       exp_out, exp_carry);
            end
          else begin
                tx.display("PASS:");
            end
        end
    endtask
endclass
//coverage
class alu_coverage;
    virtual alu_if vif;

    // Covergroup
   covergroup cg @(posedge vif.clk);

    cp_sel    : coverpoint vif.sel;
    cp_a      : coverpoint vif.a;
    cp_b      : coverpoint vif.b;
    cp_out    : coverpoint vif.out;
    cp_carry  : coverpoint vif.carryout;

    cross_sel : cross cp_sel, cp_carry;

endgroup

  function new(virtual alu_if vif);
        this.vif = vif;
        cg = new();
    endfunction
task run();
    forever begin
        @(posedge vif.clk);
    end
endtask
endclass

//top
module tb;
    logic clk;
    alu_if vif(clk);
alu dut(
.a(vif.a),
.b(vif.b),
.sel(vif.sel),
.out(vif.out),
.carryout(vif.carryout)

);

    // Mailboxes
  mailbox #(alu_tx) gen2driv = new();
  mailbox #(alu_tx) mon2scb = new();

    // Components
    alu_gen       gen;
    alu_driver    drv;
    alu_monitor   mon;
    alu_scoreboard scb;
    alu_coverage   cov; 

    initial clk = 0;
    always #5 clk = ~clk;
  
    initial
      begin
        $dumpfile("alu_tb.vcd");
        $dumpvars(0, tb);
      end

    initial begin
      // Dumpfile for waveform
      $dumpfile("alu_tb.vcd");   

        gen = new(gen2driv);
        drv = new(gen2driv, vif);
        mon = new(mon2scb, vif);
        scb = new(mon2scb);
        cov = new(vif);  

        fork
            gen.run();
            drv.run();
            mon.run();
            scb.run();
          	cov.run();
        join_any

        #2000;
        $display("Functional Coverage = %0.2f%%", cov.cg.get_coverage());
        $finish;
    end
endmodule


