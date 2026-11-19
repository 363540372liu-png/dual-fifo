# Bound data transport latency using the named mapped endpoints.

proc fifo_cells {names} {
    set cells [get_cells $names]
    if {[llength $cells] != [llength $names]} {error "Missing mapped CDC cells: $names"}
    return $cells
}
set gray_tx(0,write) {mapped_111007 mapped_111008 mapped_111009 mapped_111010 mapped_111011 mapped_111012 mapped_111013 mapped_111014 mapped_111023}
set gray_rx(0,write) {mapped_110893 mapped_110894 mapped_110895 mapped_110896 mapped_110897 mapped_110898 mapped_110899 mapped_110900 mapped_110901}
set gray_second(0,write) {mapped_110884 mapped_110885 mapped_110886 mapped_110887 mapped_110888 mapped_110889 mapped_110890 mapped_110891 mapped_110892}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(0,write)] -to [fifo_cells $gray_rx(0,write)] 5.8
set gray_tx(0,read) {mapped_111194 mapped_111195 mapped_111196 mapped_111197 mapped_111198 mapped_111199 mapped_111200 mapped_111201 mapped_111202}
set gray_rx(0,read) {mapped_110843 mapped_110844 mapped_110845 mapped_110846 mapped_110847 mapped_110848 mapped_110849 mapped_110850 mapped_110851}
set gray_second(0,read) {mapped_110834 mapped_110835 mapped_110836 mapped_110837 mapped_110838 mapped_110839 mapped_110840 mapped_110841 mapped_110842}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(0,read)] -to [fifo_cells $gray_rx(0,read)] 5.8
puts "RESET_ENDPOINT clk=r0 source=1 pin=mapped_110903/D net=channel[0].fifo.r_reset.release_pipe next=mapped_110904/D"
puts "RESET_ENDPOINT clk=w0 source=1 pin=mapped_110906/D net=channel[0].fifo.w_reset.release_pipe next=mapped_110907/D"
set last_read(0) {mapped_110940 mapped_110941 mapped_110942 mapped_110943 mapped_110944 mapped_110945 mapped_110946 mapped_110947 mapped_110948 mapped_110949 mapped_110950 mapped_110951 mapped_110952 mapped_110953 mapped_110954 mapped_110955 mapped_110956 mapped_110957 mapped_110958 mapped_110959 mapped_110960 mapped_110961 mapped_110962 mapped_110963 mapped_110964 mapped_110965 mapped_110966 mapped_110967 mapped_110968 mapped_110969 mapped_110970 mapped_110971}
set read_address(0) {mapped_111015 mapped_111016 mapped_111017 mapped_111018 mapped_111019 mapped_111020 mapped_111021 mapped_111022 mapped_111023}
set_max_delay -ignore_clock_latency -from [get_clocks w0] -to [fifo_cells $last_read(0)] 11.6
set_max_delay -ignore_clock_latency -from [get_clocks w0] -to [fifo_ports r_data 0 31] 11.6
puts "CDC endpoints ch=0 Gray launch/capture=9x2 sync_stages=2 saved_read_bits=32"
set gray_tx(1,write) {mapped_109870 mapped_109871 mapped_109872 mapped_109873 mapped_109874 mapped_109875 mapped_109876 mapped_109877 mapped_109886}
set gray_rx(1,write) {mapped_109724 mapped_109725 mapped_109726 mapped_109727 mapped_109728 mapped_109729 mapped_109730 mapped_109731 mapped_109732}
set gray_second(1,write) {mapped_109715 mapped_109716 mapped_109717 mapped_109718 mapped_109719 mapped_109720 mapped_109721 mapped_109722 mapped_109723}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(1,write)] -to [fifo_cells $gray_rx(1,write)] 3.8
set gray_tx(1,read) {mapped_110057 mapped_110058 mapped_110059 mapped_110060 mapped_110061 mapped_110062 mapped_110063 mapped_110064 mapped_110065}
set gray_rx(1,read) {mapped_109706 mapped_109707 mapped_109708 mapped_109709 mapped_109710 mapped_109711 mapped_109712 mapped_109713 mapped_109714}
set gray_second(1,read) {mapped_109697 mapped_109698 mapped_109699 mapped_109700 mapped_109701 mapped_109702 mapped_109703 mapped_109704 mapped_109705}
set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx(1,read)] -to [fifo_cells $gray_rx(1,read)] 3.8
puts "RESET_ENDPOINT clk=r1 source=1 pin=mapped_109734/D net=channel[1].fifo.r_reset.release_pipe next=mapped_109735/D"
puts "RESET_ENDPOINT clk=w1 source=1 pin=mapped_109769/D net=channel[1].fifo.w_reset.release_pipe next=mapped_109770/D"
set last_read(1) {mapped_109803 mapped_109804 mapped_109805 mapped_109806 mapped_109807 mapped_109808 mapped_109809 mapped_109810 mapped_109811 mapped_109812 mapped_109813 mapped_109814 mapped_109815 mapped_109816 mapped_109817 mapped_109818 mapped_109819 mapped_109820 mapped_109821 mapped_109822 mapped_109823 mapped_109824 mapped_109825 mapped_109826 mapped_109827 mapped_109828 mapped_109829 mapped_109830 mapped_109831 mapped_109832 mapped_109833 mapped_109834}
set read_address(1) {mapped_109878 mapped_109879 mapped_109880 mapped_109881 mapped_109882 mapped_109883 mapped_109884 mapped_109885 mapped_109886}
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_cells $last_read(1)] 7.6
set_max_delay -ignore_clock_latency -from [get_clocks w1] -to [fifo_ports r_data 32 63] 7.6
puts "CDC endpoints ch=1 Gray launch/capture=9x2 sync_stages=2 saved_read_bits=32"
