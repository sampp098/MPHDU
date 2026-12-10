################################################################
# This is a generated script based on design: SDR
#
# Though there are limitations about the generated script,
# the main purpose of this utility is to make learning
# IP Integrator Tcl commands easier.
################################################################

namespace eval _tcl {
proc get_script_folder {} {
   set script_path [file normalize [info script]]
   set script_folder [file dirname $script_path]
   return $script_folder
}
}
variable script_folder
set script_folder [_tcl::get_script_folder]



################################################################
# START
################################################################

set list_projs [get_projects -quiet]
if { $list_projs eq "" } {
   create_project Example_MHDU ./myMHDU_EBAZ4205 -part xc7z010clg400-1
   set_property BOARD_PART miner.ebang.com.cn:ebaz4205:part0:1.0 [current_project]
   set_property target_language VHDL [current_project]
}

##################################################################
# Imports
##################################################################

#Add Core files for GPHDC
add_files -norecurse {./MPHDU/HDL/ADD_1bit.vhd ./MPHDU/HDL/MCache_BRAM.vhd ./MPHDU/HDL/findMin.vhd ./MPHDU/HDL/update.vhd ./MPHDU/HDL/shift.vhd ./MPHDU/HDL/UHDC_Reg.vhd ./MPHDU/HDL/bcache_In_MUX.vhd ./MPHDU/HDL/HmmD.vhd ./MPHDU/HDL/ROT_PE.vhd ./MPHDU/HDL/HD_Package.vhd ./MPHDU/HDL/LFSR.vhd ./MPHDU/HDL/XOR_PE.vhd ./MPHDU/HDL/MCache.vhd ./MPHDU/HDL/PSUM_PE.vhd ./MPHDU/HDL/ACC.vhd ./MPHDU/HDL/MAJ_PE.vhd ./MPHDU/HDL/binary_cache.vhd ./MPHDU/HDL/control.vhd ./MPHDU/HDL/MAJ_1bit.vhd ./MPHDU/HDL/RAM.vhd ./MPHDU/HDL/HD_PE.vhd ./MPHDU/HDL/XOR_slice.vhd ./MPHDU/HDL/int_ram.vhd ./MPHDU/HDL/PSUM.vhd ./MPHDU/HDL/HDC_Interconnect.vhd ./MPHDU/HDL/inst_cache.vhd}

source ./MPHDU/GPHDC_Core.tcl
current_bd_design [get_bd_designs GPHDC_Core]
assign_bd_address
validate_bd_design -force
save_bd_design
close_bd_design [get_bd_designs GPHDC_Core]

make_wrapper -files [get_files ./myMHDU_EBAZ4205/Example_MHDU.srcs/sources_1/bd/GPHDC_Core/GPHDC_Core.bd] -top
add_files -norecurse ./myMHDU_EBAZ4205/Example_MHDU.gen/sources_1/bd/GPHDC_Core/hdl/GPHDC_Core_wrapper.vhd

source ./MPHDU/MHDU_EBAZ4205.tcl
make_wrapper -files [get_files ./myMHDU_EBAZ4205/Example_MHDU.srcs/sources_1/bd/MHDU_SOC/MHDU_SOC.bd] -top
add_files -norecurse ./myMHDU_EBAZ4205/Example_MHDU.gen/sources_1/bd/MHDU_SOC/hdl/MHDU_SOC_wrapper.vhd
set_property top MHDU_SOC_wrapper [current_fileset]
