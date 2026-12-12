onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -expand -group MASTER_0 /tb_mmio_arbiter_01/L_M0/generate_read_cycle
add wave -noupdate -expand -group MASTER_0 /tb_mmio_arbiter_01/L_M0/generate_write_cycle
add wave -noupdate -expand -group MASTER_0 -radix unsigned /tb_mmio_arbiter_01/L_M0/address
add wave -noupdate -expand -group MASTER_0 -radix hexadecimal /tb_mmio_arbiter_01/L_M0/data_2_write
add wave -noupdate -expand -group MASTER_0 -radix hexadecimal /tb_mmio_arbiter_01/L_M0/data_read
add wave -noupdate -expand -group MASTER_0 /tb_mmio_arbiter_01/L_M0/busy
add wave -noupdate -expand -group MASTER_0 /tb_mmio_arbiter_01/L_M0/clk
add wave -noupdate -expand -group MASTER_0 -color {Blue Violet} /tb_mmio_arbiter_01/L_M0/write_strobe
add wave -noupdate -expand -group MASTER_0 -color {Blue Violet} /tb_mmio_arbiter_01/L_M0/read_strobe
add wave -noupdate -expand -group MASTER_0 -color {Blue Violet} /tb_mmio_arbiter_01/L_M0/dmem_ready
add wave -noupdate -expand -group MASTER_0 -color {Blue Violet} -radix unsigned /tb_mmio_arbiter_01/L_M0/address_2_dmem
add wave -noupdate -expand -group MASTER_0 -color {Blue Violet} -radix hexadecimal /tb_mmio_arbiter_01/L_M0/data_from_dmem
add wave -noupdate -expand -group MASTER_0 -color {Blue Violet} -radix hexadecimal /tb_mmio_arbiter_01/L_M0/data_2_dmem
add wave -noupdate -expand -group MASTER_1 /tb_mmio_arbiter_01/L_M1/generate_read_cycle
add wave -noupdate -expand -group MASTER_1 /tb_mmio_arbiter_01/L_M1/generate_write_cycle
add wave -noupdate -expand -group MASTER_1 -radix unsigned /tb_mmio_arbiter_01/L_M1/address
add wave -noupdate -expand -group MASTER_1 -radix hexadecimal /tb_mmio_arbiter_01/L_M1/data_2_write
add wave -noupdate -expand -group MASTER_1 -radix hexadecimal /tb_mmio_arbiter_01/L_M1/data_read
add wave -noupdate -expand -group MASTER_1 /tb_mmio_arbiter_01/L_M1/busy
add wave -noupdate -expand -group MASTER_1 /tb_mmio_arbiter_01/L_M1/clk
add wave -noupdate -expand -group MASTER_1 -color {Blue Violet} /tb_mmio_arbiter_01/L_M1/write_strobe
add wave -noupdate -expand -group MASTER_1 -color {Blue Violet} /tb_mmio_arbiter_01/L_M1/read_strobe
add wave -noupdate -expand -group MASTER_1 -color {Blue Violet} /tb_mmio_arbiter_01/L_M1/dmem_ready
add wave -noupdate -expand -group MASTER_1 -color {Blue Violet} -radix unsigned /tb_mmio_arbiter_01/L_M1/address_2_dmem
add wave -noupdate -expand -group MASTER_1 -color {Blue Violet} -radix hexadecimal /tb_mmio_arbiter_01/L_M1/data_from_dmem
add wave -noupdate -expand -group MASTER_1 -color {Blue Violet} -radix hexadecimal /tb_mmio_arbiter_01/L_M1/data_2_dmem
add wave -noupdate -expand -group MASTER_2 /tb_mmio_arbiter_01/L_M2/generate_read_cycle
add wave -noupdate -expand -group MASTER_2 /tb_mmio_arbiter_01/L_M2/generate_write_cycle
add wave -noupdate -expand -group MASTER_2 -radix unsigned /tb_mmio_arbiter_01/L_M2/address
add wave -noupdate -expand -group MASTER_2 -radix hexadecimal /tb_mmio_arbiter_01/L_M2/data_2_write
add wave -noupdate -expand -group MASTER_2 -radix hexadecimal /tb_mmio_arbiter_01/L_M2/data_read
add wave -noupdate -expand -group MASTER_2 /tb_mmio_arbiter_01/L_M2/busy
add wave -noupdate -expand -group MASTER_2 /tb_mmio_arbiter_01/L_M2/clk
add wave -noupdate -expand -group MASTER_2 -color {Blue Violet} /tb_mmio_arbiter_01/L_M2/write_strobe
add wave -noupdate -expand -group MASTER_2 -color {Blue Violet} /tb_mmio_arbiter_01/L_M2/read_strobe
add wave -noupdate -expand -group MASTER_2 -color {Blue Violet} /tb_mmio_arbiter_01/L_M2/dmem_ready
add wave -noupdate -expand -group MASTER_2 -color {Blue Violet} -radix unsigned /tb_mmio_arbiter_01/L_M2/address_2_dmem
add wave -noupdate -expand -group MASTER_2 -color {Blue Violet} -radix hexadecimal /tb_mmio_arbiter_01/L_M2/data_from_dmem
add wave -noupdate -expand -group MASTER_2 -color {Blue Violet} -radix hexadecimal /tb_mmio_arbiter_01/L_M2/data_2_dmem
add wave -noupdate -expand -group MASTER_3 /tb_mmio_arbiter_01/L_M3/generate_read_cycle
add wave -noupdate -expand -group MASTER_3 /tb_mmio_arbiter_01/L_M3/generate_write_cycle
add wave -noupdate -expand -group MASTER_3 -radix unsigned /tb_mmio_arbiter_01/L_M3/address
add wave -noupdate -expand -group MASTER_3 -radix hexadecimal /tb_mmio_arbiter_01/L_M3/data_2_write
add wave -noupdate -expand -group MASTER_3 -radix hexadecimal /tb_mmio_arbiter_01/L_M3/data_read
add wave -noupdate -expand -group MASTER_3 /tb_mmio_arbiter_01/L_M3/busy
add wave -noupdate -expand -group MASTER_3 /tb_mmio_arbiter_01/L_M3/clk
add wave -noupdate -expand -group MASTER_3 -color {Blue Violet} /tb_mmio_arbiter_01/L_M3/write_strobe
add wave -noupdate -expand -group MASTER_3 -color {Blue Violet} /tb_mmio_arbiter_01/L_M3/read_strobe
add wave -noupdate -expand -group MASTER_3 -color {Blue Violet} /tb_mmio_arbiter_01/L_M3/dmem_ready
add wave -noupdate -expand -group MASTER_3 -color {Blue Violet} -radix unsigned /tb_mmio_arbiter_01/L_M3/address_2_dmem
add wave -noupdate -expand -group MASTER_3 -color {Blue Violet} -radix hexadecimal /tb_mmio_arbiter_01/L_M3/data_from_dmem
add wave -noupdate -expand -group MASTER_3 -color {Blue Violet} -radix hexadecimal /tb_mmio_arbiter_01/L_M3/data_2_dmem
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/clk
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/as_reset_n
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/master_enables
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/priority_type
add wave -noupdate -expand -group ARBITER -color Yellow /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_0
add wave -noupdate -expand -group ARBITER -color Yellow /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_0
add wave -noupdate -expand -group ARBITER -color Yellow /tb_mmio_arbiter_01/L_ARBITER/ready_2_master_0
add wave -noupdate -expand -group ARBITER -color Yellow -radix unsigned /tb_mmio_arbiter_01/L_ARBITER/address_from_master_0
add wave -noupdate -expand -group ARBITER -color Yellow -radix hexadecimal /tb_mmio_arbiter_01/L_ARBITER/data_from_master_0
add wave -noupdate -expand -group ARBITER -color Yellow -radix hexadecimal /tb_mmio_arbiter_01/L_ARBITER/data_2_master_0
add wave -noupdate -expand -group ARBITER -color {Light Blue} /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_1
add wave -noupdate -expand -group ARBITER -color {Light Blue} /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_1
add wave -noupdate -expand -group ARBITER -color {Light Blue} /tb_mmio_arbiter_01/L_ARBITER/ready_2_master_1
add wave -noupdate -expand -group ARBITER -color {Light Blue} -radix unsigned /tb_mmio_arbiter_01/L_ARBITER/address_from_master_1
add wave -noupdate -expand -group ARBITER -color {Light Blue} -radix hexadecimal /tb_mmio_arbiter_01/L_ARBITER/data_from_master_1
add wave -noupdate -expand -group ARBITER -color {Light Blue} -radix hexadecimal /tb_mmio_arbiter_01/L_ARBITER/data_2_master_1
add wave -noupdate -expand -group ARBITER -color {Lime Green} /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_2
add wave -noupdate -expand -group ARBITER -color {Lime Green} /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_2
add wave -noupdate -expand -group ARBITER -color {Lime Green} /tb_mmio_arbiter_01/L_ARBITER/ready_2_master_2
add wave -noupdate -expand -group ARBITER -color {Lime Green} -radix unsigned /tb_mmio_arbiter_01/L_ARBITER/address_from_master_2
add wave -noupdate -expand -group ARBITER -color {Lime Green} -radix hexadecimal /tb_mmio_arbiter_01/L_ARBITER/data_from_master_2
add wave -noupdate -expand -group ARBITER -color {Lime Green} -radix hexadecimal /tb_mmio_arbiter_01/L_ARBITER/data_2_master_2
add wave -noupdate -expand -group ARBITER -color {Cornflower Blue} /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_3
add wave -noupdate -expand -group ARBITER -color {Cornflower Blue} /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_3
add wave -noupdate -expand -group ARBITER -color {Cornflower Blue} /tb_mmio_arbiter_01/L_ARBITER/ready_2_master_3
add wave -noupdate -expand -group ARBITER -color {Cornflower Blue} -radix unsigned /tb_mmio_arbiter_01/L_ARBITER/address_from_master_3
add wave -noupdate -expand -group ARBITER -color {Cornflower Blue} -radix hexadecimal /tb_mmio_arbiter_01/L_ARBITER/data_from_master_3
add wave -noupdate -expand -group ARBITER -color {Cornflower Blue} -radix hexadecimal /tb_mmio_arbiter_01/L_ARBITER/data_2_master_3
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_0_df0
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_1_df0
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_2_df0
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_3_df0
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_0_df0
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_1_df0
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_2_df0
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_3_df0
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_0_df1
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_1_df1
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_2_df1
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/read_strobe_from_master_3_df1
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_0_df1
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_1_df1
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_2_df1
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/write_strobe_from_master_3_df1
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/ready_from_slave_df0
add wave -noupdate -expand -group ARBITER -group {META FILTERS} /tb_mmio_arbiter_01/L_ARBITER/ready_from_slave_df1
add wave -noupdate -expand -group ARBITER -expand /tb_mmio_arbiter_01/L_ARBITER/pac_client_rqsts
add wave -noupdate -expand -group ARBITER -expand /tb_mmio_arbiter_01/L_ARBITER/pac_client_rdys
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/clk
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/as_reset_n
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/priority_type
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/client_enables
add wave -noupdate -expand -group ARBITER -expand -group PAC -expand /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/client_rqsts
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/client_rdys
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/server_rqst
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/index_2_serve
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/server_rdy
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/client_rqst_df0s
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/client_rqst_flags
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/client_rqst_risings
add wave -noupdate -expand -group ARBITER -expand -group PAC -color Yellow /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/cnt
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/ordered_requests
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/server_rqst_flag
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/server_rqst_flag_df0
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/server_rdy_df0
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/server_rdy_rising_df0
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/server_rdy_rising
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/server_rqst_flag_rising
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/mux_chain_out
add wave -noupdate -expand -group ARBITER -expand -group PAC /tb_mmio_arbiter_01/L_ARBITER/L_PRIOR_CTRL/mux_chain
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/rnw_from_master_0
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/rnw_from_master_1
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/rnw_from_master_2
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/rnw_from_master_3
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/pac_server_rqst
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/pac_index_2_serve
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/rqst_2_arbfsm
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/server_rdy_2_pac
add wave -noupdate -expand -group ARBITER -color Cyan /tb_mmio_arbiter_01/L_ARBITER/state
add wave -noupdate -expand -group ARBITER /tb_mmio_arbiter_01/L_ARBITER/arbfsm_rdy_pulse
add wave -noupdate -expand -group ARBITER -color Pink /tb_mmio_arbiter_01/L_ARBITER/read_strobe_2_slave
add wave -noupdate -expand -group ARBITER -color Pink /tb_mmio_arbiter_01/L_ARBITER/write_strobe_2_slave
add wave -noupdate -expand -group ARBITER -color Pink /tb_mmio_arbiter_01/L_ARBITER/ready_from_slave
add wave -noupdate -expand -group ARBITER -color Pink -radix unsigned /tb_mmio_arbiter_01/L_ARBITER/address_2_slave
add wave -noupdate -expand -group ARBITER -color Pink -radix hexadecimal /tb_mmio_arbiter_01/L_ARBITER/data_2_slave
add wave -noupdate -expand -group ARBITER -color Pink -radix hexadecimal /tb_mmio_arbiter_01/L_ARBITER/data_from_slave
add wave -noupdate -expand -group SLAVE /tb_mmio_arbiter_01/L_SLAVE/clk
add wave -noupdate -expand -group SLAVE /tb_mmio_arbiter_01/L_SLAVE/as_reset_n
add wave -noupdate -expand -group SLAVE /tb_mmio_arbiter_01/L_SLAVE/read_strobe_master
add wave -noupdate -expand -group SLAVE /tb_mmio_arbiter_01/L_SLAVE/write_strobe_master
add wave -noupdate -expand -group SLAVE /tb_mmio_arbiter_01/L_SLAVE/ready_2_master
add wave -noupdate -expand -group SLAVE -radix unsigned /tb_mmio_arbiter_01/L_SLAVE/address_from_master
add wave -noupdate -expand -group SLAVE -radix hexadecimal /tb_mmio_arbiter_01/L_SLAVE/data_from_master
add wave -noupdate -expand -group SLAVE -radix hexadecimal /tb_mmio_arbiter_01/L_SLAVE/data_2_master
add wave -noupdate -expand -group SLAVE -color Cyan -radix hexadecimal -childformat {{/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(0) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(1) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(2) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(3) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(4) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(5) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(6) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(7) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(8) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(9) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(10) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(11) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(12) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(13) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(14) -radix hexadecimal} {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(15) -radix hexadecimal}} -expand -subitemconfig {/tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(0) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(1) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(2) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(3) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(4) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(5) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(6) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(7) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(8) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(9) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(10) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(11) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(12) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(13) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(14) {-color Cyan -height 15 -radix hexadecimal} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content(15) {-color Cyan -height 15 -radix hexadecimal}} /tb_mmio_arbiter_01/L_SLAVE/L_MEM_UNPROTECTED_REG/L_EDACRAM/memory_content
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 2} {6039000 ps} 0} {{Cursor 3} {17660328 ps} 0}
quietly wave cursor active 2
configure wave -namecolwidth 254
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits us
update
WaveRestoreZoom {0 ps} {21 us}
