set TB_NAME tb_fft512_2ch_2par_contig_dif

set rtl_files [glob ./rtl/*.sv]

puts "Compiling RTL files..."
puts [exec xvlog -sv {*}$rtl_files]

puts "Compiling testbench..."
puts [exec xvlog -sv ./tb/${TB_NAME}.sv]

puts "Elaborating..."
puts [exec xelab ${TB_NAME} -s ${TB_NAME}_sim]

puts "Running simulation..."
puts [exec xsim ${TB_NAME}_sim -runall]
