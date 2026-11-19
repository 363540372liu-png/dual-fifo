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
puts "RESET_ENDPOINT clk=r0 source=1 pin=mapped_113612/D net=channel[0].fifo.r_reset.release_pipe next=mapped_113613/D"
puts "RESET_ENDPOINT clk=w0 source=1 pin=mapped_113647/D net=channel[0].fifo.w_reset.release_pipe next=mapped_113648/D"
set diag(0,stall_len) {mapped_112517 mapped_112518 mapped_112519 mapped_112520 mapped_112521 mapped_112522 mapped_112523 mapped_112524 mapped_112525 mapped_112526 mapped_112527 mapped_112528 mapped_112529 mapped_112530 mapped_112531 mapped_112532}
set diag(0,stall_max) {mapped_112501 mapped_112502 mapped_112503 mapped_112504 mapped_112505 mapped_112506 mapped_112507 mapped_112508 mapped_112509 mapped_112510 mapped_112511 mapped_112512 mapped_112513 mapped_112514 mapped_112515 mapped_112516}
set diag(0,timeout_seen) {mapped_112500}
set diag(0,first_timeout_rd_count) {mapped_112468 mapped_112469 mapped_112470 mapped_112471 mapped_112472 mapped_112473 mapped_112474 mapped_112475 mapped_112476 mapped_112477 mapped_112478 mapped_112479 mapped_112480 mapped_112481 mapped_112482 mapped_112483 mapped_112484 mapped_112485 mapped_112486 mapped_112487 mapped_112488 mapped_112489 mapped_112490 mapped_112491 mapped_112492 mapped_112493 mapped_112494 mapped_112495 mapped_112496 mapped_112497 mapped_112498 mapped_112499}
set diag(0,first_timeout_occupancy) {mapped_113861 mapped_113862 mapped_113863 mapped_113864 mapped_113865 mapped_113866 mapped_113867 mapped_113868 mapped_113869}
set diag(0,reads) {mapped_113829 mapped_113830 mapped_113831 mapped_113832 mapped_113833 mapped_113834 mapped_113835 mapped_113836 mapped_113837 mapped_113838 mapped_113839 mapped_113840 mapped_113841 mapped_113842 mapped_113843 mapped_113844 mapped_113845 mapped_113846 mapped_113847 mapped_113848 mapped_113849 mapped_113850 mapped_113851 mapped_113852 mapped_113853 mapped_113854 mapped_113855 mapped_113856 mapped_113857 mapped_113858 mapped_113859 mapped_113860}
set diag(0,synced_wgray) {mapped_113525 mapped_113526 mapped_113527 mapped_113528 mapped_113529 mapped_113530 mapped_113531 mapped_113532 mapped_113533}
set diag(0,rbin) {mapped_113756 mapped_113757 mapped_113758 mapped_113759 mapped_113760 mapped_113761 mapped_113762 mapped_113763 mapped_113764}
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
puts "RESET_ENDPOINT clk=r1 source=1 pin=mapped_112095/D net=channel[1].fifo.r_reset.release_pipe next=mapped_112096/D"
puts "RESET_ENDPOINT clk=w1 source=1 pin=mapped_112098/D net=channel[1].fifo.w_reset.release_pipe next=mapped_112099/D"
set diag(1,stall_len) {mapped_110552 mapped_110553 mapped_110554 mapped_110555 mapped_110556 mapped_110557 mapped_110558 mapped_110559 mapped_110560 mapped_110561 mapped_110562 mapped_110563 mapped_110564 mapped_110565 mapped_110566 mapped_110567}
set diag(1,stall_max) {mapped_110504 mapped_110505 mapped_110506 mapped_110507 mapped_110508 mapped_110509 mapped_110510 mapped_110511 mapped_110512 mapped_110513 mapped_110514 mapped_110515 mapped_110516 mapped_110517 mapped_110518 mapped_110519}
set diag(1,timeout_seen) {mapped_110503}
set diag(1,first_timeout_rd_count) {mapped_110471 mapped_110472 mapped_110473 mapped_110474 mapped_110475 mapped_110476 mapped_110477 mapped_110478 mapped_110479 mapped_110480 mapped_110481 mapped_110482 mapped_110483 mapped_110484 mapped_110485 mapped_110486 mapped_110487 mapped_110488 mapped_110489 mapped_110490 mapped_110491 mapped_110492 mapped_110493 mapped_110494 mapped_110495 mapped_110496 mapped_110497 mapped_110498 mapped_110499 mapped_110500 mapped_110501 mapped_110502}
set diag(1,first_timeout_occupancy) {mapped_112312 mapped_112313 mapped_112314 mapped_112315 mapped_112316 mapped_112317 mapped_112318 mapped_112319 mapped_112320}
set diag(1,reads) {mapped_112280 mapped_112281 mapped_112282 mapped_112283 mapped_112284 mapped_112285 mapped_112286 mapped_112287 mapped_112288 mapped_112289 mapped_112290 mapped_112291 mapped_112292 mapped_112293 mapped_112294 mapped_112295 mapped_112296 mapped_112297 mapped_112298 mapped_112299 mapped_112300 mapped_112301 mapped_112302 mapped_112303 mapped_112304 mapped_112305 mapped_112306 mapped_112307 mapped_112308 mapped_112309 mapped_112310 mapped_112311}
set diag(1,synced_wgray) {mapped_112008 mapped_112009 mapped_112010 mapped_112011 mapped_112012 mapped_112013 mapped_112014 mapped_112015 mapped_112016}
set diag(1,rbin) {mapped_112207 mapped_112208 mapped_112209 mapped_112210 mapped_112211 mapped_112212 mapped_112213 mapped_112214 mapped_112215}
set last_read(1) {mapped_112132 mapped_112133 mapped_112134 mapped_112135 mapped_112136 mapped_112137 mapped_112138 mapped_112139 mapped_112140 mapped_112141 mapped_112142 mapped_112143 mapped_112144 mapped_112145 mapped_112146 mapped_112147 mapped_112148 mapped_112149 mapped_112150 mapped_112151 mapped_112152 mapped_112153 mapped_112154 mapped_112155 mapped_112156 mapped_112157 mapped_112158 mapped_112159 mapped_112160 mapped_112161 mapped_112162 mapped_112163}
set read_address(1) {mapped_112207 mapped_112208 mapped_112209 mapped_112210 mapped_112211 mapped_112212 mapped_112213 mapped_112214 mapped_112215}
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_cells $last_read(1)] 7.6
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_ports r_data 32 63] 7.6
puts "CDC endpoints ch=1 Gray launch/capture=9x2 sync_stages=3 saved_read_bits=32"
