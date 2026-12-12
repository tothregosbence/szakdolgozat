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
import subprocess, sys
import tb_generator
from pathlib import Path
from tb_generator import VhdlEntity, TestbenchBuilder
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
entity = VhdlEntity.from_file(repo_root / "modulok" / "acm" / "modul" / "acm.vhd")
#end in .vhd
out_path = str(repo_root) + "/modulok/acm/modul/tb_acm.vhd"
random.seed(123123)
tb = TestbenchBuilder(entity)
#set generic
tb.set_generic("NUM_of_perif_b1", "1")
tb.set_generic("NUM_of_perif_b2", "1")
tb.set_generic("NUM_of_perif", "2")
tb.set_generic("CPU_ID", "0")
tb.set_generic("ADDR_MAP_BUS_1",'(0 => (base_addr => x"0000", high_addr => x"7fff"))')
tb.set_generic("ADDR_MAP_BUS_2",'(0 => (base_addr => x"8000", high_addr => x"ffff"))')

#set  mmio bus
tb.mmio_bus("cpu",
            "clk",
            "address_from_cpu",
            "data_from_cpu",
            "data_2_cpu",
            "write_strobe",
            "read_strobe",
            "ready_2_cpu"
            )

tb.mmio_bus("slave_bus1",
            "clk",
            "bus_1_address",
            "bus_1_data_from_cpu",
            "bus_1_data_2_cpu",
            "bus_1_write_strobe",
            "bus_1_read_strobe",
            "bus_1_cpu_ready"
            )
tb.mmio_bus("slave_bus2",
            "clk",
            "bus_2_address",
            "bus_2_data_from_cpu",
            "bus_2_data_2_cpu",
            "bus_2_write_strobe",
            "bus_2_read_strobe",
            "bus_2_cpu_ready"
            )

#create mock slave
mock_data_s1 = 'x"fa30"'
mock_data_s2 = 'x"fa31"'
tb.mock_slave("slave_bus1",mock_data_s1)
tb.mock_slave("slave_bus2",mock_data_s2)

#initalize sequence
test = tb.sequence("traffic")
#inicialize signal send reset

test.set_signal("registry_cpu_reserved", '"00"') #todo set registry data
test.reset("rst")

access_denied = [0,0]
prev_addr = {0: "0000", 1 : "0000"}
prev_data = {0: "0000", 1 : "0000"}
perif = 0
# mmio transaction and checks
for i in range(0,100):
    addr = random.randint(65535,131071)
    if(addr < (65535 + 32768)):
        perif = 0
    else:
        perif = 1
    data = random.randint(65535,131071)
    haddr = hex(addr)[3:7]
    hdata = hex(data)[3:7] 
    testeset = random.randint(0,1)
    test.set_signal("registry_cpu_reserved", 
                    f'"{testeset}{testeset}"')
    test.wait_for(20)
    if( testeset == 0): #denied eset
        test.write("cpu",
                   f'x"{haddr}"',
                   f'x"{hdata}"',
                   )
        access_denied[perif] = 1
        test.check("registry_cpu_access_denied",
                   f'b"{str(access_denied[1]) + str(access_denied[0])}"')
        test.check("bus_1_data_from_cpu",f'x"{prev_data.get(0)}"')
        test.check("bus_2_data_from_cpu",f'x"{prev_data.get(1)}"')
        test.check("bus_1_address",f'x"{prev_addr.get(0)}"')
        test.check("bus_2_address",f'x"{prev_addr.get(1)}"')
        test.check("data_2_cpu",'x"0000"')
        
    if( testeset == 1): #helyes eset
        test.write("cpu",
                    f'x"{haddr}"',
                    f'x"{hdata}"',
                    )
        access_denied[perif] = 0
        if(perif == 0): 
            test.check("bus_1_address", f'x"{haddr}"' ) #addr
            test.check("slave_bus1_last_write_addr", f'x"{haddr}"')#last addr
            test.check("bus_1_data_from_cpu", f'x"{hdata}"')#data
            test.check("slave_bus1_last_write_data", f'x"{hdata}"')# last data
            test.check("registry_cpu_access_denied",
                       f'b"{str(access_denied[1]) + str(access_denied[0])}"')# access denied
        else:
            test.check("bus_2_address", f'x"{haddr}"' ) #addr
            test.check("slave_bus2_last_write_addr", f'x"{haddr}"')#last addr
            test.check("bus_2_data_from_cpu", f'x"{hdata}"')#data
            test.check("slave_bus2_last_write_data", f'x"{hdata}"')# last data
            test.check("registry_cpu_access_denied",
                       f'b"{str(access_denied[1]) + str(access_denied[0])}"')# access denied
        prev_data[perif] = hdata
        prev_addr[perif] = haddr 
        



"""
test.write("cpu",'x"1000"','x"ffff"',checks= {"registry_cpu_access_denied" : 'b"01"'}) # test write that fails 
test.set_signal("registry_cpu_reserved", '"01"') # set reserved vector 
test.read("cpu",'x"1000"',"data_from_b1",{"data_from_b1":'x"fa30"'}) # read from address space 1 
test.read("cpu",'x"9000"',"data_from_b2",{"registry_cpu_access_denied":'b"10"',
                                          "bus_2_data_from_cpu":'x"0000"'}) # read from address space 2 that fails 
test.write("cpu",'x"1001"','x"6010"',{"slave_bus1_last_write_addr" : 'x"1001"', # write to address space 1 
                                      "slave_bus1_last_write_data": 'x"6010"', # access denied bit check
                                      "registry_cpu_access_denied": 'b"10"'}) 
test.set_signal("registry_cpu_reserved", '"11"') # registry bit changes 
test.read("cpu",'x"9000"',"data_from_b2",{"registry_cpu_access_denied":'b"00"',
                                          "bus_2_data_from_cpu":'x"6010"'}) #since acm connects the whole bus and in testbench the cpu data output did not change the prev data from cpu shows up on bus 2 but write never happes since write strobe not active
test.write("cpu",'x"6767"','x"7777"',checks={"slave_bus1_last_write_data":'x"7777"',
                                             "slave_bus1_last_write_addr":'x"6767"',
                                             "bus_2_data_from_cpu":'x"6010"'},
                                             comment="write test")
test.set_signal("registry_cpu_reserved",'b"00"')
test.write("cpu",'x"6767"','x"7777"',checks={"registry_cpu_access_denied": 'b"01"'},
                                            comment="write test")
test.write("cpu",'x"9898"','x"7777"',checks={"registry_cpu_access_denied": 'b"11"',
                                             "slave_bus2_last_write_data":'x"0000"',
                                             "bus_2_data_from_cpu": 'x"6010"'},
                                             comment="write test") #nothing written before so mock slave return undefined but access was denied
"""
#write output
 
Path(out_path).write_text(tb.generate(), encoding="utf-8") 
print(f"wrote {out_path}")
#p = subprocess.Popen(["powershell.exe", 
#               'vsim -c -do "C:\\run_sim.do"' ], 
#              stdout=sys.stdout)
#p.communicate()
#vsim -c -do "C:\\run_sim.do" -l outptfile.log
#for this you need to set the tb in the do file