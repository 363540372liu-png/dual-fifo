if {[catch {
    read_liberty $::env(FIFO_LIB)
    read_verilog $::env(FIFO_NETLIST)
    link_design dual_async_fifo
    set port_load $::env(FIFO_PORT_LOAD)
    source constraints/nominal.sdc
    source $::env(FIFO_CDC)
    puts "=== CHECK SETUP (arst_n has a deliberate asynchronous exception) ==="
    check_setup -verbose
    foreach ch {0 1} {
        foreach clk [list w$ch r$ch] {
            puts "=== SAME CLOCK $clk (max and min) ==="
            report_checks -from [get_clocks $clk] -to [get_clocks $clk] -path_delay min_max -digits 4
        }
        set data_ports [fifo_ports r_data [expr {$ch*32}] [expr {$ch*32+31}]]
        puts "=== READ PORT $ch FROM READ DOMAIN ==="
        report_checks -from [get_clocks r$ch] -to $data_ports -path_delay min_max -digits 4
        puts "=== READ POINTER $ch TO READ PORT ==="
        report_checks -from [fifo_cells $read_address($ch)] -to $data_ports -path_delay max -digits 4
        puts "=== BUNDLED RAM $ch WRITE CLOCK TO READ PORT ==="
        report_checks -from [get_clocks w$ch] -to $data_ports -path_delay max -digits 4
        puts "=== BUNDLED RAM $ch WRITE CLOCK TO LAST-READ DFF ==="
        report_checks -from [get_clocks w$ch] -to [fifo_cells $last_read($ch)] -path_delay max -digits 4
        foreach side {write read} {
            puts "=== GRAY $ch INTO $side ==="
            report_checks -from [fifo_cells $gray_tx($ch,$side)] -to [fifo_cells $gray_rx($ch,$side)] \
                -path_delay max -group_count 9 -digits 4
            puts "=== SYNC RESOLUTION $ch INTO $side STAGE 0 TO 1 ==="
            report_checks -from [fifo_cells $gray_rx($ch,$side)] -to [fifo_cells $gray_second($ch,$side)] \
                -path_delay max -group_count 9 -digits 4
        }
    }
    if {[info exists diag]} {
        foreach ch {0 1} {
            foreach {src dst} {
                stall_len stall_len
                stall_len stall_max
                stall_len timeout_seen
                reads first_timeout_rd_count
                synced_wgray first_timeout_occupancy
                rbin first_timeout_occupancy
                stall_len first_timeout_rd_count
                stall_len first_timeout_occupancy
            } {
                puts "=== DIAG r$ch $src -> $dst ==="
                report_checks -from [fifo_cells $diag($ch,$src)] -to [fifo_cells $diag($ch,$dst)] -path_delay max -digits 4
            }
        }
    }
    puts "=== TOP SETUP ==="
    report_checks -path_delay max -group_count 3 -sort_by_slack -digits 4
    puts "=== TOP HOLD ==="
    report_checks -path_delay min -group_count 3 -sort_by_slack -digits 4
    puts "=== POWER MODEL input transition density 0.10 / duty 0.50 ==="
    set_power_activity -input -activity 0.10 -duty 0.50
    report_power -digits 6
    puts "=== POWER MODEL input transition density 0.30 / duty 0.50 ==="
    set_power_activity -input -activity 0.30 -duty 0.50
    report_power -digits 6
    puts "STA_DONE"
} failure]} {
    puts stderr $failure
    exit 1
}
exit
