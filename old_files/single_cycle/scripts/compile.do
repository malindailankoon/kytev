set ROOT [pwd]
if {![file isdirectory $ROOT/src]} {
    if {[file isdirectory $ROOT/single_cycle]} {
        set ROOT $ROOT/single_cycle
    } else {
        error "compile.do error: no /src folder detected. change the running folder"
    }
}

set SRC $ROOT/rtl
set SIM $ROOT/sim
set TB $ROOT/tb

file mkdir $SIM
cd $SIM
transcript file transcript.log

if {[file isdirectory work]} { vdel -all -lib work}
vlib work
vmap work work

set ok [expr {![catch {vlog -sv -work work +libext+.sv -y $SRC $SRC/rv32i_top.sv} msg]}]

catch {file delete -force $ROOT/transcript}

if {$ok} {
    puts "##################### COMPILE OK! ##################"
    quit -code 0
} else {
    puts "##################### COMPILE FAILED! ################"
    puts $msg
    quit -code 1
}