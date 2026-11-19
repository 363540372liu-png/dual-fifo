# Bound data transport latency using the named mapped endpoints.

proc fifo_cells {names} {
    set cells [get_cells $names]
    if {[llength $cells] != [llength $names]} {error "Missing mapped CDC cells: $names"}
    return $cells
}
set gray_tx(0,write) {mapped_113748 mapped_113749 mapped_113750 mapped_113751 mapped_113752 mapped_113753 mapped_113754 mapped_113755 mapped_113764}
set gray_rx(0,write) {mapped_113602 mapped_113603 mapped_113604 mapped_113605 mapped_113606 mapped_113607 mapped_113608 mapped_113609 mapped_113610}
set gray_second(0,write) {mapped_113593 mapped_113594 mapped_113595 mapped_113596 mapped_113597 mapped_113598 mapped_113599 mapped_113600 mapped_113601}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(0,write)] -to [fifo_cells $gray_rx(0,write)] 5.8
set gray_tx(0,read) {mapped_113944 mapped_113945 mapped_113946 mapped_113947 mapped_113948 mapped_113949 mapped_113950 mapped_113951 mapped_113952}
set gray_rx(0,read) {mapped_113543 mapped_113544 mapped_113545 mapped_113546 mapped_113547 mapped_113548 mapped_113549 mapped_113550 mapped_113551}
set gray_second(0,read) {mapped_113534 mapped_113535 mapped_113536 mapped_113537 mapped_113538 mapped_113539 mapped_113540 mapped_113541 mapped_113542}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(0,read)] -to [fifo_cells $gray_rx(0,read)] 5.8
set last_read(0) {mapped_113681 mapped_113682 mapped_113683 mapped_113684 mapped_113685 mapped_113686 mapped_113687 mapped_113688 mapped_113689 mapped_113690 mapped_113691 mapped_113692 mapped_113693 mapped_113694 mapped_113695 mapped_113696 mapped_113697 mapped_113698 mapped_113699 mapped_113700 mapped_113701 mapped_113702 mapped_113703 mapped_113704 mapped_113705 mapped_113706 mapped_113707 mapped_113708 mapped_113709 mapped_113710 mapped_113711 mapped_113712}
set read_address(0) {mapped_113756 mapped_113757 mapped_113758 mapped_113759 mapped_113760 mapped_113761 mapped_113762 mapped_113763 mapped_113764}
set_max_delay -ignore_clock_latency -from [get_clocks w0] -to [fifo_cells $last_read(0)] 11.6
set_max_delay -ignore_clock_latency -from [get_clocks w0] -to [fifo_ports r_data 0 31] 11.6
puts "CDC endpoints ch=0 Gray launch/capture=9x2 sync_stages=3 saved_read_bits=32"
set gray_tx(1,write) {mapped_112199 mapped_112200 mapped_112201 mapped_112202 mapped_112203 mapped_112204 mapped_112205 mapped_112206 mapped_112215}
set gray_rx(1,write) {mapped_112053 mapped_112054 mapped_112055 mapped_112056 mapped_112057 mapped_112058 mapped_112059 mapped_112060 mapped_112061}
set gray_second(1,write) {mapped_112044 mapped_112045 mapped_112046 mapped_112047 mapped_112048 mapped_112049 mapped_112050 mapped_112051 mapped_112052}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(1,write)] -to [fifo_cells $gray_rx(1,write)] 3.8
set gray_tx(1,read) {mapped_112363 mapped_112364 mapped_112365 mapped_112366 mapped_112367 mapped_112368 mapped_112369 mapped_112370 mapped_112371}
set gray_rx(1,read) {mapped_112026 mapped_112027 mapped_112028 mapped_112029 mapped_112030 mapped_112031 mapped_112032 mapped_112033 mapped_112034}
set gray_second(1,read) {mapped_112017 mapped_112018 mapped_112019 mapped_112020 mapped_112021 mapped_112022 mapped_112023 mapped_112024 mapped_112025}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(1,read)] -to [fifo_cells $gray_rx(1,read)] 3.8
set last_read(1) {mapped_112132 mapped_112133 mapped_112134 mapped_112135 mapped_112136 mapped_112137 mapped_112138 mapped_112139 mapped_112140 mapped_112141 mapped_112142 mapped_112143 mapped_112144 mapped_112145 mapped_112146 mapped_112147 mapped_112148 mapped_112149 mapped_112150 mapped_112151 mapped_112152 mapped_112153 mapped_112154 mapped_112155 mapped_112156 mapped_112157 mapped_112158 mapped_112159 mapped_112160 mapped_112161 mapped_112162 mapped_112163}
set read_address(1) {mapped_112207 mapped_112208 mapped_112209 mapped_112210 mapped_112211 mapped_112212 mapped_112213 mapped_112214 mapped_112215}
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_cells $last_read(1)] 7.6
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_ports r_data 32 63] 7.6
puts "CDC endpoints ch=1 Gray launch/capture=9x2 sync_stages=3 saved_read_bits=32"
