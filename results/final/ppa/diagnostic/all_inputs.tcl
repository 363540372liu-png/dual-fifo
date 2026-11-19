if {[catch {
    read_liberty $::env(FIFO_LIB)
    read_verilog $::env(FIFO_NETLIST)
    link_design dual_async_fifo
    set port_load 5.0
    source constraints/nominal.sdc
    source $::env(FIFO_CDC)
    foreach ch {0 1} {
        set pins {}
        foreach field {stall_len stall_max timeout_seen first_timeout_rd_count first_timeout_occupancy} {
            foreach cell $diag($ch,$field) {lappend pins $cell/D}
        }
        if {[llength $pins]!=74} {error "Unexpected diagnostic width"}
        puts "=== ALL DATA TO DIAG r$ch ==="
        report_checks -to [get_pins $pins] -path_delay max -digits 4
    }
} message]} {puts stderr $message; exit 1}
exit
