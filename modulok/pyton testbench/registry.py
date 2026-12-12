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
entity = VhdlEntity.from_file(repo_root / "modulok" / "status_reg" / "registry.vhd")
#end in .vhd
out_path = str(repo_root) + "/modulok/status_reg/tb_registry.vhd"

tb = TestbenchBuilder(entity)
#set generic
tb.set_generic("BASE_ADD", 'x"1000"')
tb.set_generic("NUM_PERIF", "10")
tb.set_generic("REG_BITS", "5")
tb.set_generic("PRIORITY_CPU", "0")

#set  mmio bus
tb.mmio_bus("cpu",
            clk="clk",
            address="address_from_cpu",
            write_data="data_from_cpu",
            read_data="data_2_cpu",
            write_strobe="write_strobe_from_cpu",
            read_strobe="read_strobe_from_cpu",
            ready="ready_2_cpu")

#create mock slave

#initalize sequence
test = tb.sequence("traffic")
intr = tb.sequence("intr")
#test2 = tb.sequence("problem")
#inicialize signal send reset

test.set_signal("cpu2_access_denied",'b"0000000000"')

test.reset("rst")
testcase = 0

    # mmio transaction and checks
if testcase == 0:
    """
    #----------------------------------------------------------------------------
    test.set_signal("intr_reserve",'b"0000000000"')
    #check cpu1
    test.check("rst","'0'","rst nulla lett")
    test.set_signal("cpu_id","'0'") 
    test.write("cpu",'x"1000"','x"0001"',{"cpu1_reserved":'b"0000000001"',
                                        "cpu2_reserved":'b"0000000000"',}) #1st perif reserved for cpu 1
    test.wait_for(10)
    #----------------------------------------------------------------------------
    #check denied reserve cpu2
    test.set_signal("cpu_id","'1'") #2nd cpu doing reservation
    test.write("cpu",'x"1000"','x"0001"',{"cpu1_reserved":'b"0000000001"',
                                        "cpu2_reserved":'b"0000000000"',})#tries to reserve perif 1 and failes. currently: perif 1 -- cpu1
    test.read("cpu",'x"1000"',"status_data",{"status_data": 'x"0001"'}) #read perif 1 status
    #----------------------------------------------------------------------------
    #read all perrif status 
    for i in  range(1,10):
        test.read("cpu",f'x"{1000 + i}"',"status_data",{"status_data":'x"0000"'}) # rest of perif have okay data
    #----------------------------------------------------------------------------
    # cpu1 access denied flag test
    test.set_signal("cpu2_access_denied",'b"0000000001"') 
    test.read("cpu",'x"1000"',"status_data",{"status_data": 'x"0009"'}) #reading access denied status if it works
    #----------------------------------------------------------------------------
    #intr reserve test
    test.set_signal("intr_reserve",'b"1000000000"') 
    test.read("cpu",'x"1009"',"status_data",{"status_data": 'x"0011"'})# seeing if intr reserve does really reserve currently: preif 1 -- cpu1, perif 10 -- cpu1
    #----------------------------------------------------------------------------
    #cpu2 access denied test
    test.set_signal("cpu2_access_denied",'b"0000001000"')
    test.read("cpu",'x"1003"',"status_data",{"status_data": 'x"0008"'}) #denied access flag work for perif 4
    test.read("cpu",'x"1000"',"status_data",{"status_data": 'x"0001"'}) # reads perif 1 status data 
    #----------------------------------------------------------------------------    
    # cpu perif reserve
    
    test.set_signal("cpu_id","'1'")
    test.write("cpu",'x"1006"','x"0001"')
    #----------------------------------------------------------------------------
    #cpu1 reserve denied 
    test.set_signal("cpu_id","'0'")
    test.write("cpu",'x"1006"','x"0002"',{"cpu2_reserved":'b"0001000000"'})
    #----------------------------------------------------------------------------
    #cpu reserve perif 7, currently: preif 1 -- cpu1, perif 10 -- cpu1, perif 7 -- cpu2 
    #cpu2 resreve
    test.set_signal("cpu_id","'1'")
    test.set_signal("intr_reserve",'b"0000000100"')
    test.write("cpu",'x"0002"','x"0001"',{"cpu1_reserved":'b"0000000000"',"cpu2_reserved":'b"0000000000"'})
    #----------------------------------------------------------------------------
    """
    intr.set_signal("intr_reserve",'b"0000000000"')
    intr.raw("wait for (9989 ns - now);")
    test.raw("wait for (9950 ns - now);")
    test.set_signal("cpu_id","'1'")
    test.write("cpu",'x"0003"','x"0001"')
    intr.set_signal("intr_reserve",'b"0000001000"')
    test.check("cpu1_reserved(3)", "'0'")
    test.check("cpu2_reserved(3)", "'0'")
if testcase == 1:
    random.seed(2313123125)
    test.set_signal("intr_reserve",'b"0000000000"')
    regs = [[0]*5 for _ in range(10)]

    def foglal(master,perif):
        line = ""
        if(master == 1):
            if(regs[perif][4] == 0):
                regs[perif][3] = 1
        if(master == 0):
            if(regs[perif][3] == 0):
                regs[perif][4] = 1
        for i in regs[perif]:
            line = line + str(i) 
        return line
    def szabadit(master,perif):
        line = ""
        if(master == 1):
            if(regs[perif][4] == 0):
                regs[perif][3] = 0
        if(master == 0):
            if(regs[perif][3] == 0):
                regs[perif][4] = 0
        for i in regs[perif]:
            line = line + str(i)
        return line
    def access_denied(master, perif):
        line =""
        if(master == 1):
            if(regs[perif][3] == 0):
                regs[perif][1] = 1    
            else:
                regs[perif][1] = 0
        if(master == 0):
            if(regs[perif][4] == 0):
                regs[perif][2] = 1    
            else:
                regs[perif][2] = 0
        for i in range(0,10):
            line = str(regs[i][(2-master)]) + line
        return line
    
    for i in range(0,100):
        perif = random.randint(0,9)
        cpu = random.randint(0,1)
        testeset = random.randint(0,1)
        cpu1_reserve = ""
        cpu2_reserve = ""
        access_d = access_denied(cpu,perif)
        test.set_signal(f"cpu{cpu+1}_access_denied",f'b"{access_d}"')
        if(testeset == 0): #foglalas
            test.set_signal("cpu_id",f"'{cpu}'")
            test.write("cpu",f'x"100{perif}"','x"0001"')
            allapot = foglal(cpu,perif)
            test.read("cpu",f'x"100{perif}"',"read",{'read' : f'b"00000000000{allapot}"'},'foglal')
            print(str(i)+ " "+ allapot)
            
        if(testeset == 1): #felszabaditas
            test.set_signal("cpu_id",f"'{cpu}'")
            test.write("cpu",f'x"100{perif}"','x"0000"')
            allapot = szabadit(cpu,perif)
            test.read("cpu",f'x"100{perif}"',"read",{'read' : f'b"00000000000{allapot}"'},'szabadit')
            print(str(i)+ " "+ allapot)
        for i in range(0,10):
            cpu1_reserve = str(regs[i][4]) + cpu1_reserve
        for i in range(0,10):
            cpu2_reserve = str(regs[i][3]) + cpu2_reserve  
        test.check("cpu1_reserved",f'b"{cpu1_reserve}"')
        test.check("cpu2_reserved",f'b"{cpu2_reserve}"')
#test2.wait_for(2330)
#test2.write("cpu",'x"1007"','x"0002"')
#write output

Path(out_path).write_text(tb.generate(), encoding="utf-8")
print(f"wrote {out_path}")



#p = subprocess.Popen(["powershell.exe", 
#               'vsim -c -do "C:\\run_sim2.do"' ], 
#              stdout=sys.stdout)
#p.communicate()

#vsim -c -do "C:\\run_sim.do" -l outptfile.log
#for this you need to set the tb in the do file