module pc_branch_adder(
    input logic [31:0] pc, immext,
    output logic pc_target
);

    assign pc_target = pc + immext;

endmodule