import time
import serial
import logic_vector_utility as lvutil
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
class acu_firmware_loader(object):
    
    def __init__(self):
        self.instructions = []
        
        
        
    def read_bytecode(self, bytecode_path):
        
        try:
            bytecode = open(bytecode_path, 'rU')
        except Exception as e:
            print('ACU bytecode file opening error')
            raise Exception('ACU bytecode file opening error')
            
        line_buffer = bytecode.readlines()
        bytecode.close()
        
        for line in line_buffer:
            self.instructions.append(str(line.rstrip('\n')))
            
            
            
    def load_firmware(self, port, imem_physical_size):
        
        self.acu_uart_link = serial.Serial(
            port = port,
            baudrate = 115200,
            parity = serial.PARITY_ODD,
            stopbits = serial.STOPBITS_ONE,
            bytesize = serial.EIGHTBITS,
            timeout = 0.1,
            rtscts = False
        )
        
        self.acu_uart_link.flushInput()
        self.acu_uart_link.flushOutput()        
        
        cs = 0
        # send header      
        self.acu_uart_link.write(bytes.fromhex("7E"))
        print("Firmware bytestream header sent.")
        
        # send firmware
        for i in range(imem_physical_size):
            
            if ( self.instructions[i][2:] == '7e' ):
                self.acu_uart_link.write(bytes.fromhex('7d'))
                self.acu_uart_link.write(bytes.fromhex('5e'))
            elif ( self.instructions[i][2:] == '7d' ):
                self.acu_uart_link.write(bytes.fromhex('7d'))
                self.acu_uart_link.write(bytes.fromhex('5d'))                
            else:                    
                self.acu_uart_link.write(bytes.fromhex(self.instructions[i][2:]))
                
            if ( self.instructions[i][0:2] == '7e' ):
                self.acu_uart_link.write(bytes.fromhex('7d'))
                self.acu_uart_link.write(bytes.fromhex('5e'))
            elif ( self.instructions[i][0:2] == '7d' ):
                self.acu_uart_link.write(bytes.fromhex('7d'))
                self.acu_uart_link.write(bytes.fromhex('5d'))                
            else:                    
                self.acu_uart_link.write(bytes.fromhex(self.instructions[i][0:2]))            
                
            #time.sleep(0.001)
            LS_ulv = lvutil.unsigned_logic_vector(8, int(self.instructions[i][2:], 16))
            MS_ulv = lvutil.unsigned_logic_vector(8, int(self.instructions[i][0:2], 16))
            cs = LS_ulv + MS_ulv
            
            if ( lvutil.signed_to_hexstring(8, cs.unsigned_value) == '7e' ):
                self.acu_uart_link.write(bytes.fromhex('7d'))
                self.acu_uart_link.write(bytes.fromhex('5e'))
            elif ( lvutil.signed_to_hexstring(8, cs.unsigned_value) == '7d' ):
                self.acu_uart_link.write(bytes.fromhex('7d'))
                self.acu_uart_link.write(bytes.fromhex('5d'))                
            else:                    
                self.acu_uart_link.write(bytes.fromhex(lvutil.signed_to_hexstring(8, cs.unsigned_value)))
            
            print("Instruction #" + str(i) + ": 0x" + self.instructions[i] + " sent (CS: " + lvutil.signed_to_hexstring(8, cs.unsigned_value) + ')')
            
            # wait for ROM write latency (needed if ACU bootstrap is in ROM prog mode)
            time.sleep(0.001)
        
        
        # send trailer
        self.acu_uart_link.write(bytes.fromhex("7E"))
        self.acu_uart_link.close()
        print("Firmware bytestream trailer sent.")
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------