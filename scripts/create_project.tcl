# Run from the repository root with Vivado in batch mode.
set root [file normalize [file join [file dirname [info script]] ..]]
create_project calculator [file join $root build vivado] -part xc7s50csga324-1
add_files -fileset sources_1 [glob [file join $root rtl *.sv]]
add_files -fileset constrs_1 [file join $root constraints calculator_board_top.xdc]
add_files -fileset sim_1 [glob [file join $root sim *.sv]]
set_property top calculator_board_top [get_filesets sources_1]
set_property top calculator_top_tb [get_filesets sim_1]
set_property xsim.simulate.runtime all [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
close_project
