# Nominal 5:3 and 7:2, time ns. The wrapper sets port_load in Liberty units.
proc fifo_ports {bus low high} {
    set names {}
    for {set i $low} {$i <= $high} {incr i} {
        lappend names [format {%s[%d]} $bus $i]
    }
    set ports [get_ports $names]
    if {[llength $ports] != $high - $low + 1} {error "Missing ports: $names"}
    return $ports
}
foreach ch {0 1} wp {10 14} rp {6 4} {
    create_clock -name w$ch -period $wp [fifo_ports wclk $ch $ch]
    create_clock -name r$ch -period $rp [fifo_ports rclk $ch $ch]
    set w_inputs [concat [fifo_ports w_req $ch $ch] [fifo_ports w_data [expr {$ch*32}] [expr {$ch*32+31}]]]
    set r_inputs [concat [fifo_ports r_req $ch $ch] [fifo_ports r_ready $ch $ch]]
    set w_outputs [fifo_ports write_status [expr {$ch*75}] [expr {$ch*75+74}]]
    set r_outputs [concat [fifo_ports read_status [expr {$ch*140}] [expr {$ch*140+139}]] \
                           [fifo_ports r_data [expr {$ch*32}] [expr {$ch*32+31}]]]
    # Default diagnostic configuration exports 74 bits per read domain.
    if {[llength [get_ports -quiet {diag_status[0]}]]} {
        set r_outputs [concat $r_outputs [fifo_ports diag_status [expr {$ch*74}] [expr {$ch*74+73}]]]
    }
    foreach signal {w_full w_almost_full w_active} {
        set w_outputs [concat $w_outputs [fifo_ports $signal $ch $ch]]
    }
    foreach signal {r_empty r_almost_empty r_valid r_backpressure r_active} {
        set r_outputs [concat $r_outputs [fifo_ports $signal $ch $ch]]
    }

    foreach clock [list w$ch r$ch] inputs [list $w_inputs $r_inputs] outputs [list $w_outputs $r_outputs] {
        set_input_delay -clock $clock -max 0.40 $inputs
        set_input_delay -clock $clock -min 0.05 $inputs
        set_input_transition 0.05 $inputs
        set_output_delay -clock $clock -max 0.40 $outputs
        set_output_delay -clock $clock -min 0.00 $outputs
        set_load $port_load $outputs
        set_clock_uncertainty -setup 0.10 [get_clocks $clock]
        set_clock_uncertainty -hold 0.02 [get_clocks $clock]
    }
    # Asynchronous phase offers no meaningful source/destination hold relation.
    # Setup is bounded for the actual crossings in generated_cdc.tcl.
    set_false_path -hold -from [get_clocks w$ch] -to [get_clocks r$ch]
    set_false_path -hold -from [get_clocks r$ch] -to [get_clocks w$ch]
}
# External assertion is asynchronous. Local release paths remain timed.
set_false_path -from [get_ports arst_n]
