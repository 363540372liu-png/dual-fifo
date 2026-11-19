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
puts "RESET_ENDPOINT clk=r0 source=1 pin=mapped_113133/D net=channel[0].fifo.r_reset.release_pipe next=mapped_113134/D"
puts "RESET_ENDPOINT clk=w0 source=1 pin=mapped_113168/D net=channel[0].fifo.w_reset.release_pipe next=mapped_113169/D"
set diag(0,stall_len) {mapped_112152 mapped_112153 mapped_112154 mapped_112155 mapped_112156 mapped_112157 mapped_112158 mapped_112159 mapped_112160 mapped_112161 mapped_112162 mapped_112163 mapped_112164 mapped_112165 mapped_112166 mapped_112167}
set diag(0,stall_max) {mapped_112136 mapped_112137 mapped_112138 mapped_112139 mapped_112140 mapped_112141 mapped_112142 mapped_112143 mapped_112144 mapped_112145 mapped_112146 mapped_112147 mapped_112148 mapped_112149 mapped_112150 mapped_112151}
set diag(0,timeout_seen) {mapped_112135}
set diag(0,first_timeout_rd_count) {mapped_112103 mapped_112104 mapped_112105 mapped_112106 mapped_112107 mapped_112108 mapped_112109 mapped_112110 mapped_112111 mapped_112112 mapped_112113 mapped_112114 mapped_112115 mapped_112116 mapped_112117 mapped_112118 mapped_112119 mapped_112120 mapped_112121 mapped_112122 mapped_112123 mapped_112124 mapped_112125 mapped_112126 mapped_112127 mapped_112128 mapped_112129 mapped_112130 mapped_112131 mapped_112132 mapped_112133 mapped_112134}
set diag(0,first_timeout_occupancy) {mapped_113382 mapped_113383 mapped_113384 mapped_113385 mapped_113386 mapped_113387 mapped_113388 mapped_113389 mapped_113390}
set diag(0,reads) {mapped_113350 mapped_113351 mapped_113352 mapped_113353 mapped_113354 mapped_113355 mapped_113356 mapped_113357 mapped_113358 mapped_113359 mapped_113360 mapped_113361 mapped_113362 mapped_113363 mapped_113364 mapped_113365 mapped_113366 mapped_113367 mapped_113368 mapped_113369 mapped_113370 mapped_113371 mapped_113372 mapped_113373 mapped_113374 mapped_113375 mapped_113376 mapped_113377 mapped_113378 mapped_113379 mapped_113380 mapped_113381}
set diag(0,synced_wgray) {mapped_113096 mapped_113097 mapped_113098 mapped_113099 mapped_113100 mapped_113101 mapped_113102 mapped_113103 mapped_113104}
set diag(0,rbin) {mapped_113277 mapped_113278 mapped_113279 mapped_113280 mapped_113281 mapped_113282 mapped_113283 mapped_113284 mapped_113285}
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
puts "RESET_ENDPOINT clk=r1 source=1 pin=mapped_111698/D net=channel[1].fifo.r_reset.release_pipe next=mapped_111699/D"
puts "RESET_ENDPOINT clk=w1 source=1 pin=mapped_111733/D net=channel[1].fifo.w_reset.release_pipe next=mapped_111734/D"
set diag(1,stall_len) {mapped_110269 mapped_110270 mapped_110271 mapped_110272 mapped_110273 mapped_110274 mapped_110275 mapped_110276 mapped_110277 mapped_110278 mapped_110279 mapped_110280 mapped_110281 mapped_110282 mapped_110283 mapped_110284}
set diag(1,stall_max) {mapped_110221 mapped_110222 mapped_110223 mapped_110224 mapped_110225 mapped_110226 mapped_110227 mapped_110228 mapped_110229 mapped_110230 mapped_110231 mapped_110232 mapped_110233 mapped_110234 mapped_110235 mapped_110236}
set diag(1,timeout_seen) {mapped_110220}
set diag(1,first_timeout_rd_count) {mapped_110188 mapped_110189 mapped_110190 mapped_110191 mapped_110192 mapped_110193 mapped_110194 mapped_110195 mapped_110196 mapped_110197 mapped_110198 mapped_110199 mapped_110200 mapped_110201 mapped_110202 mapped_110203 mapped_110204 mapped_110205 mapped_110206 mapped_110207 mapped_110208 mapped_110209 mapped_110210 mapped_110211 mapped_110212 mapped_110213 mapped_110214 mapped_110215 mapped_110216 mapped_110217 mapped_110218 mapped_110219}
set diag(1,first_timeout_occupancy) {mapped_111947 mapped_111948 mapped_111949 mapped_111950 mapped_111951 mapped_111952 mapped_111953 mapped_111954 mapped_111955}
set diag(1,reads) {mapped_111915 mapped_111916 mapped_111917 mapped_111918 mapped_111919 mapped_111920 mapped_111921 mapped_111922 mapped_111923 mapped_111924 mapped_111925 mapped_111926 mapped_111927 mapped_111928 mapped_111929 mapped_111930 mapped_111931 mapped_111932 mapped_111933 mapped_111934 mapped_111935 mapped_111936 mapped_111937 mapped_111938 mapped_111939 mapped_111940 mapped_111941 mapped_111942 mapped_111943 mapped_111944 mapped_111945 mapped_111946}
set diag(1,synced_wgray) {mapped_111661 mapped_111662 mapped_111663 mapped_111664 mapped_111665 mapped_111666 mapped_111667 mapped_111668 mapped_111669}
set diag(1,rbin) {mapped_111842 mapped_111843 mapped_111844 mapped_111845 mapped_111846 mapped_111847 mapped_111848 mapped_111849 mapped_111850}
set last_read(1) {mapped_111767 mapped_111768 mapped_111769 mapped_111770 mapped_111771 mapped_111772 mapped_111773 mapped_111774 mapped_111775 mapped_111776 mapped_111777 mapped_111778 mapped_111779 mapped_111780 mapped_111781 mapped_111782 mapped_111783 mapped_111784 mapped_111785 mapped_111786 mapped_111787 mapped_111788 mapped_111789 mapped_111790 mapped_111791 mapped_111792 mapped_111793 mapped_111794 mapped_111795 mapped_111796 mapped_111797 mapped_111798}
set read_address(1) {mapped_111842 mapped_111843 mapped_111844 mapped_111845 mapped_111846 mapped_111847 mapped_111848 mapped_111849 mapped_111850}
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_cells $last_read(1)] 7.6
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_ports r_data 32 63] 7.6
puts "CDC endpoints ch=1 Gray launch/capture=9x2 sync_stages=2 saved_read_bits=32"
