
module alu(
  input logic [15:0] a,
  input  logic [15:0] b,
  input logic [3:0] sel,
  output logic[15:0] out,
    output logic carryout
);

  logic [16:0] temp;

always @(*) begin
    carryout = 1'b0;
    out = 16'd0;
    temp = 17'd0;

    case(sel)

        4'b0000: begin
            temp = {1'b0,a}+{1'b0,b};
          out = temp[15:0];
          carryout = temp[16];
        end
        4'b0001: begin
            temp = {1'b0,a}-{1'b0,b};
          out = temp[15:0];
          carryout = temp[16];
        end
        4'b0010: out = a*b;
        4'b0011: out = a/b;
        4'b0100: out = a&b;
        4'b0101: out = a|b;
        4'b0110: out = a^b;
        4'b0111: out = ~(a^b);
        4'b1000: out = (a>b)?8'd1:8'd0;
        4'b1001: out = a>>1;
        4'b1010: out = a<<1;
        4'b1011: out = a>>>1;
        4'b1100: out = a+16'd1;
        4'b1101: out = a-16'd1;
        4'b1110: out = {a[14:0],a[15]};
        4'b1111: out = {a[0],a[14:0]};
        default: out = 16'd0;
    endcase
end

endmodule