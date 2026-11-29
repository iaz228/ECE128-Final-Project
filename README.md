This repository contain Verilog code for the design of an acculumator for 2x2 matrix multiplication. The inputs are read from a text file and outputed to simulated ram and the LCD dsiplay.

Instructions:

1.Create project in Vivaldo using correct FPGA selected
2.Move display driver code into source file
3.Assign inputs to switches and segments on FPGA usings provided file
4.Add constraint to add test bench 
5.Run Simulation to check wave form (Test bench should show corresponding value for each of the dot products)
6.Run synthesis and check resulting gate level results
7.Create bit stream
8.Program FPGA
9.Test FPGA by cycling through ram adresses. Should return 19, 22, 43, 50.
