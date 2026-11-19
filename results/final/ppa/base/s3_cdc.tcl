# Bound data transport latency using the named mapped endpoints.

proc fifo_cells {names} {
    set cells [get_cells $names]
    if {[llength $cells] != [llength $names]} {error "Missing mapped CDC cells: $names"}
    return $cells
}
set gray_tx(0,write) {mapped_111518 mapped_111519 mapped_111520 mapped_111521 mapped_111522 mapped_111523 mapped_111524 mapped_111525 mapped_111534}
set gray_rx(0,write) {mapped_111404 mapped_111405 mapped_111406 mapped_111407 mapped_111408 mapped_111409 mapped_111410 mapped_111411 mapped_111412}
set gray_second(0,write) {mapped_111395 mapped_111396 mapped_111397 mapped_111398 mapped_111399 mapped_111400 mapped_111401 mapped_111402 mapped_111403}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(0,write)] -to [fifo_cells $gray_rx(0,write)] 5.8
set gray_tx(0,read) {mapped_111705 mapped_111706 mapped_111707 mapped_111708 mapped_111709 mapped_111710 mapped_111711 mapped_111712 mapped_111713}
set gray_rx(0,read) {mapped_111345 mapped_111346 mapped_111347 mapped_111348 mapped_111349 mapped_111350 mapped_111351 mapped_111352 mapped_111353}
set gray_second(0,read) {mapped_111336 mapped_111337 mapped_111338 mapped_111339 mapped_111340 mapped_111341 mapped_111342 mapped_111343 mapped_111344}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(0,read)] -to [fifo_cells $gray_rx(0,read)] 5.8
puts "RESET_ENDPOINT clk=r0 source=1 pin=mapped_111414/D net=channel[0].fifo.r_reset.release_pipe next=mapped_111415/D"
puts "RESET_ENDPOINT clk=w0 source=1 pin=mapped_111417/D net=channel[0].fifo.w_reset.release_pipe next=mapped_111418/D"
set last_read(0) {mapped_111451 mapped_111452 mapped_111453 mapped_111454 mapped_111455 mapped_111456 mapped_111457 mapped_111458 mapped_111459 mapped_111460 mapped_111461 mapped_111462 mapped_111463 mapped_111464 mapped_111465 mapped_111466 mapped_111467 mapped_111468 mapped_111469 mapped_111470 mapped_111471 mapped_111472 mapped_111473 mapped_111474 mapped_111475 mapped_111476 mapped_111477 mapped_111478 mapped_111479 mapped_111480 mapped_111481 mapped_111482}
set read_address(0) {mapped_111526 mapped_111527 mapped_111528 mapped_111529 mapped_111530 mapped_111531 mapped_111532 mapped_111533 mapped_111534}
set_max_delay -ignore_clock_latency -from [get_clocks w0] -to [fifo_cells $last_read(0)] 11.6
set_max_delay -ignore_clock_latency -from [get_clocks w0] -to [fifo_ports r_data 0 31] 11.6
puts "CDC endpoints ch=0 Gray launch/capture=9x2 sync_stages=3 saved_read_bits=32"
set gray_tx(1,write) {mapped_110267 mapped_110268 mapped_110269 mapped_110270 mapped_110271 mapped_110272 mapped_110273 mapped_110274 mapped_110283}
set gray_rx(1,write) {mapped_110121 mapped_110122 mapped_110123 mapped_110124 mapped_110125 mapped_110126 mapped_110127 mapped_110128 mapped_110129}
set gray_second(1,write) {mapped_110112 mapped_110113 mapped_110114 mapped_110115 mapped_110116 mapped_110117 mapped_110118 mapped_110119 mapped_110120}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(1,write)] -to [fifo_cells $gray_rx(1,write)] 3.8
set gray_tx(1,read) {mapped_110454 mapped_110455 mapped_110456 mapped_110457 mapped_110458 mapped_110459 mapped_110460 mapped_110461 mapped_110462}
set gray_rx(1,read) {mapped_110094 mapped_110095 mapped_110096 mapped_110097 mapped_110098 mapped_110099 mapped_110100 mapped_110101 mapped_110102}
set gray_second(1,read) {mapped_110085 mapped_110086 mapped_110087 mapped_110088 mapped_110089 mapped_110090 mapped_110091 mapped_110092 mapped_110093}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(1,read)] -to [fifo_cells $gray_rx(1,read)] 3.8
puts "RESET_ENDPOINT clk=r1 source=1 pin=mapped_110163/D net=channel[1].fifo.r_reset.release_pipe next=mapped_110164/D"
puts "RESET_ENDPOINT clk=w1 source=1 pin=mapped_110166/D net=channel[1].fifo.w_reset.release_pipe next=mapped_110167/D"
set last_read(1) {mapped_110200 mapped_110201 mapped_110202 mapped_110203 mapped_110204 mapped_110205 mapped_110206 mapped_110207 mapped_110208 mapped_110209 mapped_110210 mapped_110211 mapped_110212 mapped_110213 mapped_110214 mapped_110215 mapped_110216 mapped_110217 mapped_110218 mapped_110219 mapped_110220 mapped_110221 mapped_110222 mapped_110223 mapped_110224 mapped_110225 mapped_110226 mapped_110227 mapped_110228 mapped_110229 mapped_110230 mapped_110231}
set read_address(1) {mapped_110275 mapped_110276 mapped_110277 mapped_110278 mapped_110279 mapped_110280 mapped_110281 mapped_110282 mapped_110283}
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_cells $last_read(1)] 7.6
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_ports r_data 32 63] 7.6
puts "CDC endpoints ch=1 Gray launch/capture=9x2 sync_stages=3 saved_read_bits=32"
