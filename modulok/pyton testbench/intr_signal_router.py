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
entity = VhdlEntity.from_file(repo_root / "modulok" / "intr_router"  / "intr_signal_router.vhd")
#end in .vhd
out_path = str(repo_root) + "/modulok/intr_router/tb_intr_signal_router.vhd"

tb = TestbenchBuilder(entity)
#set generic
perif = 2
tb.set_generic("NUM_PERIF", f"{perif}")


#set  mmio bus
#create mock slave

#initalize sequence
testsqs = []
test = tb.sequence("test")


testsqs.append(test)
#inicialize signal send reset
test.reset("rst")
for i in range(1,perif):
    testsq = tb.sequence(f"testsqs{i}")
    testsqs.append(testsq)
    testsqs[i].wait_for("400")

#  transaction and checks
for i in range(0,perif):
    testsqs[i].set_signal(f"cpu1_intr_ack({i})","'1'")
    testsqs[i].set_signal(f"cpu2_intr_ack({i})","'1'")
    for j in range(0,20):
        testsqs[i].wait_for(random.randint(30,200))
        testeset = random.randint(0,2)
        if( testeset == 0):
            testsqs[i].set_signal(f"cpu1_reserve_state({i})","'1'")
            testsqs[i].wait_for(30)
            testsqs[i].set_signal(f"intr_signals({i})","'1'")
            testsqs[i].wait_for(50)
            testsqs[i].check(f"cpu1_intr_signal({i})","'1'",f"testeset{testeset}")
            testsqs[i].check(f"cpu2_intr_signal({i})","'0'",f"testeset{testeset}")
            testsqs[i].set_signal(f"cpu1_intr_ack({i})","'0'")
            testsqs[i].wait_for(50)
            testsqs[i].check(f"intr_ack({i})","'0'",f"testeset{testeset}")
            testsqs[i].wait_for(50)
            testsqs[i].set_signal(f"cpu1_intr_ack({i})","'1'")
            testsqs[i].wait_for(50)
            testsqs[i].set_signal(f"intr_signals({i})","'0'")
            testsqs[i].wait_for(50)
            testsqs[i].check(f"cpu1_intr_signal({i})","'0'",f"testeset{testeset}")
            testsqs[i].check(f"intr_ack({i})","'1'",f"testeset{testeset}")
            testsqs[i].set_signal(f"cpu1_reserve_state({i})","'0'")
        if( testeset == 1):
            testsqs[i].set_signal(f"cpu2_reserve_state({i})","'1'")
            testsqs[i].wait_for(30)
            testsqs[i].set_signal(f"intr_signals({i})","'1'")
            testsqs[i].wait_for(50)
            testsqs[i].check(f"cpu2_intr_signal({i})","'1'",f"testeset{testeset}")
            testsqs[i].check(f"cpu1_intr_signal({i})","'0'",f"testeset{testeset}")
            testsqs[i].set_signal(f"cpu2_intr_ack({i})","'0'")
            testsqs[i].wait_for(50)
            testsqs[i].check(f"intr_ack({i})","'0'",f"testeset{testeset}")
            testsqs[i].wait_for(50)
            testsqs[i].set_signal(f"cpu2_intr_ack({i})","'1'")
            testsqs[i].wait_for(50)
            testsqs[i].set_signal(f"intr_signals({i})","'0'")
            testsqs[i].wait_for(50)
            testsqs[i].check(f"cpu2_intr_signal({i})","'0'",f"testeset{testeset}")
            testsqs[i].check(f"intr_ack({i})","'1'",f"testeset{testeset}")
            testsqs[i].set_signal(f"cpu2_reserve_state({i})","'0'")
        if(testeset == 2):
            testsqs[i].set_signal(f"cpu1_reserve_state({i})","'0'")
            testsqs[i].set_signal(f"cpu2_reserve_state({i})","'0'")
            testsqs[i].wait_for(30)
            testsqs[i].set_signal(f"intr_signals({i})","'1'")
            testsqs[i].wait_for(30)
            testsqs[i].check(f"intr_reserve({i})","'1'",f"testeset{testeset}")
            testsqs[i].wait_for(30)
            testsqs[i].set_signal(f"cpu1_reserve_state({i})","'1'")
            testsqs[i].wait_for(50)
            testsqs[i].check(f"cpu1_intr_signal({i})","'1'",f"testeset{testeset}")
            testsqs[i].check(f"cpu2_intr_signal({i})","'0'",f"testeset{testeset}")
            testsqs[i].wait_for(50)
            testsqs[i].set_signal(f"cpu1_intr_ack({i})","'0'")
            testsqs[i].wait_for(50)
            testsqs[i].check(f"intr_ack({i})","'0'",f"testeset{testeset}")
            testsqs[i].wait_for(30)
            testsqs[i].set_signal(f"cpu1_intr_ack({i})","'1'")
            testsqs[i].wait_for(50)
            testsqs[i].check(f"cpu1_intr_signal({i})","'0'",f"testeset{testeset}")
            testsqs[i].wait_for(50)
            testsqs[i].set_signal(f"intr_signals({i})","'0'")
            testsqs[i].wait_for(100)
            testsqs[i].check(f"intr_ack({i})","'1'",f"testeset{testeset}")
            testsqs[i].set_signal(f"cpu1_reserve_state({i})","'0'")
            
#write output
 
Path(out_path).write_text(tb.generate(), encoding="utf-8")
print(f"wrote {out_path}")

#p = subprocess.Popen(["powershell.exe", 
#               'vsim -c -do "C:\\run_sim.do"' ], 
#              stdout=sys.stdout)
#p.communicate()
#vsim -c -do "C:\\run_sim.do" -l outptfile.log
#for this you need to set the tb in the do file