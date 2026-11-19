# Bound data transport latency using the named mapped endpoints.

proc fifo_cells {names} {
    set cells [get_cells $names]
    if {[llength $cells] != [llength $names]} {error "Missing mapped CDC cells: $names"}
    return $cells
}
set gray_tx(0,write) {mapped_113269 mapped_113270 mapped_113271 mapped_113272 mapped_113273 mapped_113274 mapped_113275 mapped_113276 mapped_113285}
set gray_rx(0,write) {mapped_113123 mapped_113124 mapped_113125 mapped_113126 mapped_113127 mapped_113128 mapped_113129 mapped_113130 mapped_113131}
set gray_second(0,write) {mapped_113114 mapped_113115 mapped_113116 mapped_113117 mapped_113118 mapped_113119 mapped_113120 mapped_113121 mapped_113122}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(0,write)] -to [fifo_cells $gray_rx(0,write)] 5.8
set gray_tx(0,read) {mapped_113465 mapped_113466 mapped_113467 mapped_113468 mapped_113469 mapped_113470 mapped_113471 mapped_113472 mapped_113473}
set gray_rx(0,read) {mapped_113105 mapped_113106 mapped_113107 mapped_113108 mapped_113109 mapped_113110 mapped_113111 mapped_113112 mapped_113113}
set gray_second(0,read) {mapped_113096 mapped_113097 mapped_113098 mapped_113099 mapped_113100 mapped_113101 mapped_113102 mapped_113103 mapped_113104}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(0,read)] -to [fifo_cells $gray_rx(0,read)] 5.8
set last_read(0) {mapped_113202 mapped_113203 mapped_113204 mapped_113205 mapped_113206 mapped_113207 mapped_113208 mapped_113209 mapped_113210 mapped_113211 mapped_113212 mapped_113213 mapped_113214 mapped_113215 mapped_113216 mapped_113217 mapped_113218 mapped_113219 mapped_113220 mapped_113221 mapped_113222 mapped_113223 mapped_113224 mapped_113225 mapped_113226 mapped_113227 mapped_113228 mapped_113229 mapped_113230 mapped_113231 mapped_113232 mapped_113233}
set read_address(0) {mapped_113277 mapped_113278 mapped_113279 mapped_113280 mapped_113281 mapped_113282 mapped_113283 mapped_113284 mapped_113285}
set_max_delay -ignore_clock_latency -from [get_clocks w0] -to [fifo_cells $last_read(0)] 11.6
set_max_delay -ignore_clock_latency -from [get_clocks w0] -to [fifo_ports r_data 0 31] 11.6
puts "CDC endpoints ch=0 Gray launch/capture=9x2 sync_stages=2 saved_read_bits=32"
set gray_tx(1,write) {mapped_111834 mapped_111835 mapped_111836 mapped_111837 mapped_111838 mapped_111839 mapped_111840 mapped_111841 mapped_111850}
set gray_rx(1,write) {mapped_111688 mapped_111689 mapped_111690 mapped_111691 mapped_111692 mapped_111693 mapped_111694 mapped_111695 mapped_111696}
set gray_second(1,write) {mapped_111679 mapped_111680 mapped_111681 mapped_111682 mapped_111683 mapped_111684 mapped_111685 mapped_111686 mapped_111687}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(1,write)] -to [fifo_cells $gray_rx(1,write)] 3.8
set gray_tx(1,read) {mapped_111998 mapped_111999 mapped_112000 mapped_112001 mapped_112002 mapped_112003 mapped_112004 mapped_112005 mapped_112006}
set gray_rx(1,read) {mapped_111670 mapped_111671 mapped_111672 mapped_111673 mapped_111674 mapped_111675 mapped_111676 mapped_111677 mapped_111678}
set gray_second(1,read) {mapped_111661 mapped_111662 mapped_111663 mapped_111664 mapped_111665 mapped_111666 mapped_111667 mapped_111668 mapped_111669}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(1,read)] -to [fifo_cells $gray_rx(1,read)] 3.8
set last_read(1) {mapped_111767 mapped_111768 mapped_111769 mapped_111770 mapped_111771 mapped_111772 mapped_111773 mapped_111774 mapped_111775 mapped_111776 mapped_111777 mapped_111778 mapped_111779 mapped_111780 mapped_111781 mapped_111782 mapped_111783 mapped_111784 mapped_111785 mapped_111786 mapped_111787 mapped_111788 mapped_111789 mapped_111790 mapped_111791 mapped_111792 mapped_111793 mapped_111794 mapped_111795 mapped_111796 mapped_111797 mapped_111798}
set read_address(1) {mapped_111842 mapped_111843 mapped_111844 mapped_111845 mapped_111846 mapped_111847 mapped_111848 mapped_111849 mapped_111850}
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_cells $last_read(1)] 7.6
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_ports r_data 32 63] 7.6
puts "CDC endpoints ch=1 Gray launch/capture=9x2 sync_stages=2 saved_read_bits=32"
