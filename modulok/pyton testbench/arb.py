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
entity = VhdlEntity.from_file(repo_root / "modulok" / "mmio_arbiter"/ "01_rtl" / "hdl"  / "mmio_arbiter.vhd")
#end in .vhd
out_path = repo_root / "modulok" / "tb_mmio_arbiter.vhd"

tb = TestbenchBuilder(entity)
#set generic


tb.mmio_bus("cpu1","clk","address_from_master_0",
            "data_from_master_0","data_2_master_0",
            "write_strobe_from_master_0",
            "read_strobe_from_master_0",
            "ready_2_master_0")
tb.mmio_bus("cpu2","clk","address_from_master_1",
            "data_from_master_1","data_2_master_1",
            "write_strobe_from_master_1",
            "read_strobe_from_master_1",
            "ready_2_master_1")

tb.mmio_bus("slave","clk","address_2_slave",
            "data_2_slave","data_from_slave",
            "write_strobe_2_slave",
            "read_strobe_2_slave",
            "ready_from_slave")
tb.mock_slave("slave",'x"fa30"')



#set  mmio bus
#create mock slave
testcase = 2
#initalize sequence

cpu1 = tb.sequence("cpu1")
cpu2 = tb.sequence("cpu2")
#inicialize signal send reset
cpu1.reset("rst")
cpu2.wait_for(200) 
#  transaction and checks
# cpu1
if(testcase == 0):
    cpu1t = 1000
    cpu2t = 1000
    for i in range(0,10):
        cpu1.raw(f"wait for ({cpu1t} ns - now);")
        cpu1a = hex(random.randint(65535,131071))[3:7]
        cpu1d = hex(random.randint(65535,131071))[3:7]   
        cpu1.write("cpu1",f'x"{cpu1a}"',f'x"{cpu1d}"',
                checks={"slave_last_write_addr":f'x"{cpu1a}"',
                            "slave_last_write_data":f'x"{cpu1d}"',
                            "cpu_id":"'0'"})
        
        cpu1t = cpu1t + 1000

    #cpu2
    for i in range(0,10):
        cpu2.raw(f"wait for ({cpu2t} ns - now);")
        cpu2a = hex(random.randint(65535,131071))[3:7]
        cpu2d = hex(random.randint(65535,131071))[3:7]
        cpu2.write("cpu2",f'x"{cpu2a}"',f'x"{cpu2d}"',
                checks={"slave_last_write_addr":f'x"{cpu2a}"',
                            "slave_last_write_data":f'x"{cpu2d}"',
                            "cpu_id":"'1'"})
        
        cpu2t = cpu2t + 1000
        
    cpu2.read("cpu2",'x"1001"','perif_data',
            checks={"perif_data":'x"fa30"'})
if(testcase == 1):
    for i in range(0,10):
        cpu1a = hex(random.randint(65535,131071))[3:7]
        cpu1d = hex(random.randint(65535,131071))[3:7]   
        cpu1.write("cpu1",f'x"{cpu1a}"',f'x"{cpu1d}"',
                checks={"slave_last_write_addr":f'x"{cpu1a}"',
                            "slave_last_write_data":f'x"{cpu1d}"',
                            "cpu_id":"'0'"})
        cpu1.wait_for(random.randint(20,200))

    #cpu2
    for i in range(0,10):
        cpu2a = hex(random.randint(65535,131071))[3:7]
        cpu2d = hex(random.randint(65535,131071))[3:7]
        cpu2.write("cpu2",f'x"{cpu2a}"',f'x"{cpu2d}"',
                checks={"slave_last_write_addr":f'x"{cpu2a}"',
                            "slave_last_write_data":f'x"{cpu2d}"',
                            "cpu_id":"'1'"})
        
        cpu2.wait_for(random.randint(20,200))
    cpu2.read("cpu2",'x"1001"','perif_data',
            checks={"perif_data":'x"fa30"'})
if testcase == 2:
    mon = tb.sequence("mon")
    # 1) cpu1 egyedul ir -> utoljara kiszolgalt: master 0
    cpu1.raw("wait for (300 ns - now);")
    cpu1.write("cpu1", 'x"a000"', 'x"0000"', checks={"cpu_id": "'0'"})
    # 2) utana minden korben egyszerre kernek
    for i in range(1, 11):
        t = i * 1000
        cpu1.raw(f"wait for ({t} ns - now);")
        cpu1.write("cpu1", f'x"a{i:03x}"', f'x"{i:04x}"')
        cpu2.raw(f"wait for ({t} ns - now);")
        cpu2.write("cpu2", f'x"b{i:03x}"', f'x"{i:04x}"')
        # RR: master 0 volt az utolso -> most master 1-nek kell nyernie
        mon.raw(f"wait for ({t + 100} ns - now);")
        mon.check("cpu_id", "'1'", note=f"kor {i}: verseny, RR szerint M1 nyer")
#write output
 
Path(out_path).write_text(tb.generate(), encoding="utf-8")
print(f"wrote {out_path}")

#p = subprocess.Popen(["powershell.exe", 
#               'vsim -c -do "C:\\run_sim.do"' ], 
#              stdout=sys.stdout)
#p.communicate()
#vsim -c -do "C:\\run_sim.do" -l outptfile.log
#for this you need to set the tb in the do file