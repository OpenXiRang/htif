package Htif;

import RegIf::*;
import HtifRegs::*;

typedef struct {
  Bit#(1) reserved;
} HtifCfg;

interface HtifIfc#(numeric type aw, numeric type dw, numeric type fifoDepth);
  interface RegIf#(aw, dw) regs;
  (* always_ready *) method Bool halted;
  (* always_ready *) method Bit#(15) exitCode;
  (* always_ready *) method Bool irq;
endinterface

module mkHtif#(HtifCfg cfg)(HtifIfc#(aw, dw, fifoDepth))
    provisos (Mul#(TDiv#(dw, 8), 8, dw), Add#(_a, 8, aw), Add#(_w0, 1, dw), Add#(_w1, 15, dw), Add#(_w2, 32, dw), Add#(_w3, 8, dw));

  HtifRegsIfc#(aw, dw) r <- mkHtifRegs;

  Reg#(Bool)      haltedR  <- mkReg(False);
  Reg#(Bit#(15))  codeR    <- mkReg(0);
  Reg#(Bit#(32))  loHoldR  <- mkReg(0);
  Reg#(Bit#(8))   txByteR  <- mkReg(0);
  Reg#(Bit#(8))   txCntR   <- mkReg(0);
  Reg#(Bit#(32))  fhLoR    <- mkReg(0);
  Reg#(Bit#(32))  fhHiR    <- mkReg(0);
  Reg#(Bool)      rxClrR   <- mkReg(False);

  rule drive_id;
    r.arch_id_in(32'h0600_0042);
    r.cap_in(fromInteger(valueOf(fifoDepth)));
    r.version_in(32'h0001_0000);
    r.con_tx_data_in(txByteR);
    r.con_tx_count_in(txCntR);
    r.status_halted_in(pack(haltedR));
    r.status_exit_code_in(codeR);
    r.fromhost_lo_in(fhLoR);
    r.fromhost_hi_in(fhHiR);
    if (rxClrR) begin
      r.con_rx_valid_in(0);
      rxClrR <= False;
    end
  endrule

  interface RegIf regs;
    method ActionValue#(RegRsp#(dw)) access(RegReq#(aw, dw) req);
      if (req.write) begin
        Bit#(8) a = truncate(req.addr);
        Bit#(32) v = truncate(req.wdata);
        if (a == 8'h00) loHoldR <= v;
        if (a == 8'h04) begin
          Bit#(8) dev = v[31:24];
          Bit#(8) cmd = v[23:16];
          if (dev == 8'h00 && cmd == 8'h00 && loHoldR[0] == 1'b1) begin
            haltedR <= True;
            codeR   <= loHoldR[15:1];
            fhLoR   <= 32'h1;
            fhHiR   <= 32'h0;
          end else if (dev == 8'h01 && cmd == 8'h01) begin
            txByteR <= loHoldR[7:0];
            txCntR  <= txCntR + 1;
            fhLoR   <= 32'h100 | zeroExtend(loHoldR[7:0]);
            fhHiR   <= { 8'h01, 8'h01, 16'h0 };
          end else if (dev == 8'h01 && cmd == 8'h00) begin
            fhLoR   <= { 23'h0, r.con_rx_valid, r.con_rx_data };
            fhHiR   <= { 8'h01, 8'h00, 16'h0 };
            rxClrR  <= True;
          end
        end
      end
      let rsp <- r.regs.access(req);
      return rsp;
    endmethod
  endinterface

  method Bool halted = haltedR;
  method Bit#(15) exitCode = codeR;
  method Bool irq = (r.status_irq_en == 1'b1) && (r.con_rx_valid == 1'b1);
endmodule

endpackage
