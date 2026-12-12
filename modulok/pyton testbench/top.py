""" old idea tryout 
# 
# <clk_line>,<add_line>,<data_2_perif_line>,<write_strobe_line>,<ready_line>,<cpu_id>, <command name>
i = 0
bus = {"write" : ["clk",
                    "address_from_cpu",
                    "data_from_cpu",
                    "write_strobe_from_cpu",
                    "ready_2_cpu",
                    "cpu_id",
                    "mmio_master_write_bfm"
                    ],
       "read" : ["clk",
                 "address_from_cpu",
                 "data_2_cpu",
                 "read_strobe_from_cpu",
                 "ready_2_cpu",
                 "cpu_id",
                 "mmio_master_read_bfm"
                 ]
       }
#[<address>,<data>,<bus[action]>, {check}]
commands = [
    [ 'x"1000"','x"0001"', bus["write"],            #transaction
     {"cpu1_reserved" : 'b"0001"'                    #checklist
      }],

    [ 'x"1000"','bfm_data', bus["read"],
     {
        "bfm_data" : 'x"0001"'
     }],
]

for command in commands:
    print(command[2][6] + "(" + command[0]+ ", " + command[1] + ", " + command[2][0] + ", " + command[2][1] + ", " + command[2][2] + ", " + command[2][3] + ", " + command[2][4] + ");")
    if (command[3] != {}):
        for item in command[3]:
            if(command[3] != {}):
                print('if ( ' + item + ' = ' + str(command[3][item]) + ') then report "Check '+str(i) +' PASSED"; else report "Check #'+str(i) +' FAILED"; end if;')
                i = i + 1
"""
import tb_generator
from pathlib import Path
from tb_generator import VhdlEntity, TestbenchBuilder
import subprocess, sys
import random
"""
USAGE EXAMPLE

repo_root = Path(__file__).resolve().parents[2]
entity = VhdlEntity.from_file(repo_root / "modulok" / "status_reg" / "registry.vhd")

tb = TestbenchBuilder(entity)
tb.set_generic("BASE_ADD", 'x"1000"')
tb.set_generic("NUM_PERIF", "4")
tb.set_generic("REG_BITS", "5")
tb.set_generic("PRIORITY_CPU", "0")

tb.mmio_bus(
    "cpu",
    clk="clk",
    address="address_from_cpu",
    write_data="data_from_cpu",
    read_data="data_2_cpu",
    write_strobe="write_strobe_from_cpu",
    read_strobe="read_strobe_from_cpu",
    ready="ready_2_cpu",
)

tb.set_signal("cpu_id", "'0'")
tb.reset("rst")

tb.write("cpu", 'x"1000"', 'x"0001"', checks={"cpu1_reserved": 'b"0001"'})
tb.read("cpu", 'x"1000"', into="bfm_data", checks={"bfm_data": 'x"0001"'})
print(tb.generate())
"""

repo_root = Path(__file__).resolve().parents[2]
entity = VhdlEntity.from_file(repo_root / "modulok" / "mmio_sys_controller_top.vhd")
#end in .vhd
out_path = str(repo_root) + "/modulok/tb_mmio_sys_controller_top.vhd"

tb = TestbenchBuilder(entity)
#set generic
tb.set_generic("REG_BASE_ADD", 'x"0000"')
tb.set_generic("SLAVE_PERIF", "8")
tb.set_generic("SLAVE_PERIF_B1", "4")
tb.set_generic("SLAVE_PERIF_B2", "4")
tb.set_generic("ADDR_MAP_BUS_1", '(0 => (base_addr => x"000C", high_addr => x"0fff"), 1 => (base_addr => x"1000", high_addr => x"2fff"), 2 => (base_addr => x"3000", high_addr => x"5fff"), 3 => (base_addr => x"6000", high_addr => x"7fff"))')
tb.set_generic("ADDR_MAP_BUS_2", '(0 => (base_addr => x"8000", high_addr => x"9fff"), 1 => (base_addr => x"a000", high_addr => x"bfff"), 2 => (base_addr => x"c000", high_addr => x"dfff"), 3 => (base_addr => x"e000", high_addr => x"ffff"))')
tb.set_generic("ACM1_CPUID", "0")
tb.set_generic("ACM2_CPUID", "1")
tb.set_generic("REG_BITS", "5")
tb.set_generic("PRIORITY_CPU", "0")
tb.set_generic("ADDR_MASK_VECTOR1", "8")
tb.set_generic("ADDR_SOURCE_INDEX1", "9")
tb.set_generic("ADDR_PRIO_TYPE1", "10")
tb.set_generic("ADDR_SOURCE_ACK1", "11")
tb.set_generic("ADDR_MASK_VECTOR2", "8")
tb.set_generic("ADDR_SOURCE_INDEX2", "9")
tb.set_generic("ADDR_PRIO_TYPE2", "10")
tb.set_generic("ADDR_SOURCE_ACK2", "11")
tb.set_generic("NUM_INTR_PERIF","8")

#set  mmio bus
tb.mmio_bus("cpu1","clk",
            "address_from_cpu_cpu1",
            "data_from_cpu_cpu1",
            "data_2_cpu_cpu1",
            "write_strobe_cpu1",
            "read_strobe_cpu1",
            "ready_2_cpu_cpu1")
tb.mmio_bus("cpu2","clk",
            "address_from_cpu_cpu2",
            "data_from_cpu_cpu2",
            "data_2_cpu_cpu2",
            "write_strobe_cpu2",
            "read_strobe_cpu2",
            "ready_2_cpu_cpu2")
tb.mmio_bus("slave1","clk",
            "address_bus1",
            "data_from_cpu_bus1",
            "data_2_cpu_bus1",            
            "write_strobe_bus1",
            "read_strobe_bus1",
            "ready_2_cpu_bus1"
            )
tb.mmio_bus("slave2","clk",
            "address_bus2",
            "data_from_cpu_bus2",
            "data_2_cpu_bus2",            
            "write_strobe_bus2",
            "read_strobe_bus2",
            "ready_2_cpu_bus2"
            )

cpu1 = tb.sequence("cpu1")
cpu2 = tb.sequence("cpu2")

#create mock slave
tb.mock_slave("slave1",'x"fa30"')
tb.mock_slave("slave2",'x"fa10"')
#initalize sequence
cpu1.reset("rst")
testeset = 0
#set up py state 
if(testeset == 0):
    cpu1.set_signal("intr_ack_cpu1","'1'") #init intr ack
    cpu1.wait_for(1000)
    cpu1.write("cpu1",'x"0008"','x"ffff"') #cpu1 sets intr cntrl1
    cpu1.write("cpu1",'x"0000"','x"0001"') #reserve 1st perif
    cpu1.read("cpu1",'x"0000"',"read_cpu1",{"read_cpu1":'x"0001"'}) #check reserve state
    cpu1.read("cpu1",'x"0aff"',"read_cpu1",{"read_cpu1":'x"fa30"'})
    cpu1.write("cpu1",'x"00ff"','x"1234"',{"slave1_last_write_addr":'x"00ff"',
                                        "slave1_last_write_data":'x"1234"' }) #write to perif1
    cpu1.wait_for(1000)
    cpu1.write("cpu1",'x"0000"','x"0002"')#free perif 1 
    cpu1.read("cpu1",'x"0000"',"read_cpu1",{"read_cpu1":'x"0008"'}) #read perif1 and cpu2 tried to acces perif while reserved for cpu1
    cpu1.write("cpu1",'x"7111"','x"0001"')# 
    cpu1.read("cpu1",'x"0003"',"read_cpu1",{"read_cpu1":'x"0006"'})
    cpu1.write("cpu1",'x"0001"','x"0001"')
    cpu1.read("cpu1",'x"0001"',"read_cpu1",{'read_cpu1':'x"0001"'})
    cpu1.write("cpu1",'x"0003"','x"0002"')
    cpu1.read("cpu1",'x"0000"',"read_cpu1",{"read_cpu1":'x"0008"'})
    cpu1.write("cpu1",'x"0003"','x"0001"')
    for i in range(1,1):
        cpu1.write("cpu1",'x"1001"','x"1234"',{"slave1_last_write_data":'x"1234"'})
        cpu1.wait_for(random.randint(20,21))
    cpu1.write("cpu1",'x"0002"','x"0001"')
    cpu1.write("cpu1",'x"1111"','x"0001"')
    cpu1.write("cpu1",'x"0001"','x"0001"')
    cpu1.write("cpu1",'x"0030"','x"0001"')
    cpu1.write("cpu1",'x"7fff"','x"0001"')
    cpu1.write("cpu1",'x"0002"','x"0002"')
    cpu1.write("cpu1",'x"0001"','x"0002"')


    cpu1.raw("wait for (20000 ns - now);")


    cpu1.set_signal("intr_signals(0)","'1'")
    cpu1.wait_for(500)
    cpu1.check("intr_acks(0)","'0'")
    cpu1.set_signal("intr_ack_cpu1","'0'")
    cpu1.set_signal("intr_signals(0)","'0'")
    cpu1.wait_for(300)
    cpu1.set_signal("intr_ack_cpu1","'1'")
    cpu1.read("cpu1",address='x"0000"',into="read_cpu1",checks={"read_cpu1" : 'x"001D"'})
    cpu1.read("cpu1",'x"0009"','read_cpu1',{"read_cpu1":'x"0000"'})
    cpu1.write("cpu1",'x"000B"','x"0000"')
    





    cpu2.wait_for(1000)
    cpu2.write("cpu2",'x"0008"','x"ffff"')
    cpu2.wait_for(300)
    cpu2.write("cpu2",'x"0007"','x"0001"')
    cpu2.read("cpu2",'x"0007"',"read_cpu2",{"read_cpu2":'x"0002"'})
    cpu2.write("cpu2",'x"0000"','x"0001"')
    cpu2.read("cpu2",'x"0000"',"read_cpu2",{"read_cpu2":'x"0001"'})
    cpu2.write("cpu2",'x"00ff"','x"0010"')
    cpu2.wait_for(100)
    cpu2.read("cpu2",'x"0000"',"read_cpu2",{"read_cpu2": 'x"0009"'},)
    cpu2.write("cpu2",'x"0003"','x"0001"')
    cpu2.read("cpu2",'x"0003"',"read_cpu2",{"read_cpu2":'x"0002"'})
    cpu2.write("cpu2",'x"7111"','x"7111"',{"slave1_last_write_data":'x"7111"'})
    cpu2.wait_for(1000)
    cpu2.write("cpu2",'x"0001"','x"0001"')
    cpu2.write("cpu2",'x"0001"','x"0002"')
    cpu2.write("cpu2",'x"0005"','x"0001"')
    cpu2.write("cpu2",'x"b000"','x"ff34"',{'slave2_last_write_data':'x"ff34"'})
    cpu2.read("cpu2",'x"b000"','read_cpu2',{'read_cpu2':'x"fa10"'})
    for i in range(1,1):
        cpu2.write("cpu2",'x"6001"','x"4321"',{"slave1_last_write_data":'x"4321"'})
        cpu2.wait_for(random.randint(20,750))

    cpu2.raw("wait for (19990 ns - now);")
    cpu2.write("cpu2",'x"0000"','x"0001"')
    cpu2.read("cpu2",'x"0000"',"read_cpu2",{"read_cpu2":'x"001D"' })
if(testeset == 1):
    cpu1.write("cpu1",'x"0000"','x"0000"')

#cpu1.write("cpu2",'x"0007"','x"0001"')
#cpu1.write("cpu2",'x"1111"','x"0001"')
#cpu1.write("cpu2",'x"0003"','x"0001"')
#cpu1.write("cpu2",'x"0030"','x"0001"')
#cpu1.write("cpu2",'x"7fff"','x"0001"')
#cpu1.write("cpu2",'x"0007"','x"0002"')
#cpu1.write("cpu2",'x"0003"','x"0002"')


#
#for i in range(0,1000): 
#    test_case = random.randint(0,3) #read write reg, read write bus
#    match test_case:"
#        case 0:
#            rand_int_r1 = random.randint(65535,65542)
#            read_reg_add1 = hex(rand_int_r1)[3:7]
#            cpu1.read("cpu1",f'x"{read_reg_add1}"',"reg_read",{"reg_read(0)",f"'{reg[rand_int_r1-65535][0]}'"})
#        case 1:
#            rand_int_w1 = random.randint(65535,65542)
#            write_reg_add1 = hex(rand_int_w1)[3:7]
#            cpu1.write("cpu1",f'x"{write_reg_add1}"','x"0001"')
#            if(reg[rand_int_w1-65535][0] == 0 and reg[rand_int_w1-65535][1] == 0):
#                reg[rand_int_w1-65535][0] = 1
#            cpu1.read("cpu1",f'x"{write_reg_add1}"',"reg_read",{"reg_read(0)",f"'{reg[rand_int_w1-65535][0]}'"})
#        case 2: 
#            continue
#        case 3:
#            continue

    


# mmio transaction and checks
 #cpu reserve perif 7, currently: preif 1 -- cpu1, perif 10 -- cpu1, perif 7 -- cpu2 





#test2.wait_for(2330)
#test2.write("cpu",'x"1007"','x"0002"')
#write output
 
Path(out_path).write_text(tb.generate(), encoding="utf-8")
print(f"wrote {out_path}")



#p = subprocess.Popen(["powershell.exe", 
#               'vsim -c -do "C:\\run_sim.do"' ], 
#              stdout=sys.stdout)
#p.communicate()

#vsim -c -do "C:\\run_sim.do" -l outptfile.log
#for this you need to set the tb in the do file