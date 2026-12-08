"""HTIF behavioral testbench: tohost exit codes, console TX/RX, and RX IRQ."""
import pathlib
import sys

out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".")
out.mkdir(parents=True, exist_ok=True)

(out / "HtifTb.bsv").write_text('''package HtifTb;

import RegIf::*;
import Htif::*;

(* synthesize *)
module mkHtifTb(Empty);
  HtifIfc#(8, 32, 8) dut <- mkHtif(HtifCfg { reserved: 0 });
  Reg#(Bit#(8)) cyc <- mkReg(0);
  Reg#(Bool) bad <- mkReg(False);

  rule tick;
    cyc <= cyc + 1;
  endrule

  rule run (cyc >= 2 && cyc[0] == 0);
    case (cyc >> 1)
      1: begin
        let rsp <- dut.regs.access(RegReq { addr: 8'hF4, write: False, wdata: 0, wstrb: 4'hF });
        if (rsp.rdata != 32'h0600_0042) begin $display("FAIL arch_id=%08h", rsp.rdata); bad <= True; end
        let _ <- dut.regs.access(RegReq { addr: 8'h18, write: True, wdata: 32'h0001_0000, wstrb: 4'hF });
      end
      2: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h14, write: True, wdata: 32'h0000_0141, wstrb: 4'hF });
      end
      3: begin
        if (!dut.irq) begin $display("FAIL expected RX irq"); bad <= True; end
        let _ <- dut.regs.access(RegReq { addr: 8'h00, write: True, wdata: 32'h0000_0000, wstrb: 4'hF });
      end
      4: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h04, write: True, wdata: 32'h0100_0000, wstrb: 4'hF });
      end
      5: begin
        let rsp <- dut.regs.access(RegReq { addr: 8'h08, write: False, wdata: 0, wstrb: 4'hF });
        if (dut.irq || rsp.rdata[7:0] != 8'h41) begin $display("FAIL rx readback=%08h irq=%b", rsp.rdata, dut.irq); bad <= True; end
        let _ <- dut.regs.access(RegReq { addr: 8'h00, write: True, wdata: 32'h0000_0058, wstrb: 4'hF });
      end
      6: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h04, write: True, wdata: 32'h0101_0000, wstrb: 4'hF });
      end
      7: begin
        let rsp <- dut.regs.access(RegReq { addr: 8'h10, write: False, wdata: 0, wstrb: 4'hF });
        if (rsp.rdata[15:0] != 16'h0158) begin $display("FAIL tx=%08h", rsp.rdata); bad <= True; end
        let _ <- dut.regs.access(RegReq { addr: 8'h00, write: True, wdata: 32'h0000_0005, wstrb: 4'hF });
      end
      8: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h04, write: True, wdata: 32'h0000_0000, wstrb: 4'hF });
      end
      9: begin
        if (!dut.halted || dut.exitCode != 15'd2) begin
          $display("FAIL halt=%b code=%0d", dut.halted, dut.exitCode);
          bad <= True;
        end
      end
      default: if ((cyc >> 1) >= 10) begin
        if (bad) $finish(1);
        else begin $display("PASS HtifTb"); $finish(0); end
      end
    endcase
  endrule
endmodule

endpackage
''', encoding="utf-8")
