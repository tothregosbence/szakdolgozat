import acu_utility
import acu_assembler
files = ["test_cpu1",
         "test_cpu2",
         "parhuzamos_es_utkozes_cpu1",
         "parhuzamos_es_utkozes_cpu2",]
for filename in files: 
    print(filename)
    acu_file = f'G:\\My Drive\\egyetem jegyzetek\\6felev\\onlab\\dokumentumok\\asm\\{filename}.acu'
    out_file = f'G:\\My Drive\\egyetem jegyzetek\\6felev\\onlab\\dokumentumok\\asm\\kimenet\\{filename}.abc'
    imem = acu_utility.acu_imem()
    ass = acu_assembler.acu_assembler(acu_file,imem)
    ass.make_imem(pseudo_instructions_on= True)
    ass.generate_bytecode(out_file,4096)
    for warning in ass.warnings:
        print(warning)