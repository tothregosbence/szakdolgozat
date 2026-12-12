from tkinter.ttk import *
from tkinter import *
from tkinter import filedialog
from tkinter import messagebox
import serial
from serial import tools
from serial.tools import list_ports
from time import gmtime, strftime
import acu_utility
import acu_assembler
import acu_firmware_loader
#---------------------------------------------------------------------------------------------------
class acu_gui(Frame):
    
    def __init__(self, parent):
        
        imem_sizes = [64, 128, 256, 512, 1024, 2048, 4096, 8192, 16384, 32768, 65536]
        self.imem = None
        self.assembler = None
        
        com_port_names = []
        for com_port in tools.list_ports.comports():
            com_port_names.append(com_port.device)        
        
        #--------------------
        # -- CREATE LAYOUT --
        #--------------------
        
        Frame.__init__(self, parent)
    
        self.parent = parent
        self.parent.title('ACU software tools')
        top = self.winfo_toplevel()
        self.grid(sticky = 'NEWS')
        
        
        
        
        
        # Main notebook ------------------------------------
        notebook_main = Notebook(self)
        notebook_main.grid(row = 0, column = 0, padx = 5, pady = 5)
        #---------------------------------------------------    
        
        
        
        
        
        # FRAME: Assembler ---------------------------------
        frm_assembler = Frame(notebook_main)
        frm_assembler.grid(row = 0, column = 0, padx = 5, pady = 5, sticky = 'NW')
        frm_assembler.columnconfigure(2, weight = 1)
        
        lbl_asm_source = Label(frm_assembler, text = 'Assembly source path:')
        lbl_asm_source.grid(row = 0, column = 0, padx = 5, pady = 5, sticky = 'E')
        
        self.asm_path = StringVar()
        self.ent_asm_path = Entry(frm_assembler, textvariable = self.asm_path, width = 50, bg = 'palegreen', font = ('consolas', 8, 'bold'))
        self.ent_asm_path.grid(row = 0, column = 1, columnspan = 3, padx = 5, pady = 5, sticky = 'W')
        
        btn_browse_asm = Button(frm_assembler, text = '...', fg = 'black', bg = 'green2', font = ('helvetica', 8, 'bold'), command = self.browse_asm_clicked)
        btn_browse_asm.grid(row = 0, column = 4, padx = 5, pady = 5, sticky = 'W')
        
        self.pseudo = IntVar()
        chk_pseudo = Checkbutton(frm_assembler, text = 'Pseudo-instructions', variable = self.pseudo)
        chk_pseudo.grid(row = 0, column = 5, padx = 5, pady = 5, sticky = 'W')
        
        btn_create_firmware_image = Button(frm_assembler, text = 'Create firmware image', fg = 'black', bg = 'green2', font = ('helvetica', 8, 'bold'), command = self.create_firmware_image_clicked)
        btn_create_firmware_image.grid(row = 1, column = 1, padx = 5, pady = 5, sticky = 'W')
        
        lbl_bytecode_destination_path = Label(frm_assembler, text = 'Bytecode destination path:')
        lbl_bytecode_destination_path.grid(row = 2, column = 0, padx = 5, pady = 5, sticky = 'E')
    
        self.bytecode_destination_path = StringVar()
        self.ent_bytecode_destination_path = Entry(frm_assembler, textvariable = self.bytecode_destination_path, width = 50, bg = 'palegreen', font = ('consolas', 8, 'bold'))
        self.ent_bytecode_destination_path.grid(row = 2, column = 1, columnspan = 3, padx = 5, pady = 5)
    
        btn_browse_bytecode_destination = Button(frm_assembler, text = '...', fg = 'black', bg = 'green2', font = ('helvetica', 8, 'bold'), command = self.browse_bytecode_destination_clicked)
        btn_browse_bytecode_destination.grid(row = 2, column = 4, padx = 5, pady = 5)
        
        lbl_select_imem_size_ass = Label(frm_assembler, text = 'Instruction memory size:')
        lbl_select_imem_size_ass.grid(row = 2, column = 5, padx = 5, pady = 5, sticky = 'E')
    
        self.selected_imem_size_ass = StringVar()
        combo_imem_sizes_ass = Combobox(frm_assembler, values = imem_sizes, textvariable = self.selected_imem_size_ass, width = 8, font = ('consolas', 8, 'bold'))
        combo_imem_sizes_ass.grid(row = 2, column = 6, padx = 5, pady = 5, sticky = 'W')
        
        btn_generate_bytecode = Button(frm_assembler, text = 'Generate bytecode', fg = 'black', bg = 'green2', font = ('helvetica', 8, 'bold'), command = self.generate_bytecode_clicked)
        btn_generate_bytecode.grid(row = 3, column = 1, padx = 5, pady = 5, sticky = 'W')
        #------------------------------------------
        
        
        
        
        
        # FRAME: Downloader -----------------------
        frm_downloader = Frame(notebook_main)
        frm_downloader.grid(row = 1, column = 0, padx = 5, pady = 5, sticky = 'WE')
        frm_downloader.columnconfigure(5, weight = 1)
        frm_downloader.rowconfigure(2, weight = 1)
        
        lbl_bytecode_source_path = Label(frm_downloader, text = 'Bytecode source path:')
        lbl_bytecode_source_path.grid(row = 0, column = 0, padx = 5, pady = 5, sticky = 'E')
    
        self.bytecode_source_path = StringVar()
        self.ent_bytecode_source_path = Entry(frm_downloader, textvariable = self.bytecode_source_path, width = 50, bg = 'pale turquoise', font = ('consolas', 8, 'bold'))
        self.ent_bytecode_source_path.grid(row = 0, column = 1, columnspan = 2, padx = 5, pady = 5, sticky = 'W')
    
        btn_browse_bytecode_source = Button(frm_downloader, text = '...', fg = 'black', bg = 'cyan', font = ('helvetica', 8, 'bold'), command = self.browse_bytecode_source_clicked)
        btn_browse_bytecode_source.grid(row = 0, column = 3, padx = 5, pady = 5, sticky = 'W')
        
        btn_copy_bytecode_path_from_assembler = Button(frm_downloader, text = 'Copy from assembler', fg = 'black', bg = 'cyan', font = ('helvetica', 8, 'bold'), command = self.copy_bytecode_path_from_assembler_clicked)
        btn_copy_bytecode_path_from_assembler.grid(row = 0, column = 4, padx = 4, pady = 5, sticky = 'W')
        
        lbl_select_imem_size_dwn = Label(frm_downloader, text = 'Instruction memory size:')
        lbl_select_imem_size_dwn.grid(row = 1, column = 0, padx = 5, pady = 5, sticky = 'NE')
    
        self.selected_imem_size_dwn = StringVar()
        self.combo_imem_sizes_dwn = Combobox(frm_downloader, values = imem_sizes, textvariable = self.selected_imem_size_dwn, width = 8, font = ('consolas', 8, 'bold'))
        self.combo_imem_sizes_dwn.grid(row = 1, column = 1, padx = 5, pady = 5, sticky = 'NW')
        
        btn_copy_imem_size_from_assembler = Button(frm_downloader, text = 'Copy from assembler', fg = 'black', bg = 'cyan', font = ('helvetica', 8, 'bold'), command = self.copy_imem_size_from_assembler_clicked)
        btn_copy_imem_size_from_assembler.grid(row = 1, column = 4, padx = 4, pady = 5, sticky = 'NW')
        
        lbl_select_port = Label(frm_downloader, text = 'Port:')
        lbl_select_port.grid(row = 2, column = 0, padx = 5, pady = 5, sticky = 'NE')
        
        self.selected_com_port = StringVar()
        combo_com_ports = Combobox(frm_downloader, values = com_port_names, textvariable = self.selected_com_port, font = ('consolas', 8, 'bold'), width = 8)
        combo_com_ports.grid(row = 2, column = 1, padx = 5, pady = 5, sticky = 'NW')
        
        btn_download = Button(frm_downloader, text = 'Download', fg = 'black', bg = 'cyan', font = ('helvetica', 8, 'bold'), command = self.download_clicked)
        btn_download.grid(row = 2, column = 4, padx = 5, pady = 5, sticky = 'NW')
        #------------------------------------------
        
        
        
        
        
        # Add tabs to the notebook -------------------------
        notebook_main.add(frm_assembler, text = 'Assembler')
        notebook_main.add(frm_downloader, text = 'Downloader')
        #---------------------------------------------------        
        
        
        
        
        
        # FRAME: Log --------------------------------
        frm_messages = LabelFrame(self, text = 'Messages')
        frm_messages.grid(row = 1, column = 0, padx = 5, pady = 5, sticky = 'WE')
        frm_messages.columnconfigure(0, weight = 1)
    
        self.txt_messages = Text(frm_messages, width = 40, height = 10, state = DISABLED, font = ('consolas', 8, 'bold'))
        self.txt_messages.grid(row = 0, column = 0, padx = 5, pady = 5, sticky = 'WE')
    
        scroll_messages = Scrollbar(frm_messages, command = self.txt_messages.yview)
        self.txt_messages['yscrollcommand'] = scroll_messages.set
        scroll_messages.grid(row = 0, column = 1, sticky = 'NS')
    
        btn_messages_clear = Button(frm_messages, text = 'Clear', fg = 'black', bg = 'gold', font = ('helvetica', 8, 'bold'), command = self.messages_clear_clicked)
        btn_messages_clear.grid(row = 0, column = 2, padx = 5, pady = 5, sticky = 'N')
        #---------------------------------------------------   
        
        #-----------------
        # -- END LAYOUT --
        #-----------------
        
    #-------------------------------------------------------------------------------------------
    #-------------------------------------------------------------------------------------------
    #-------------------------------------------------------------------------------------------
    
    #---------------------
    # -- MISC FUNCTIONS --
    #---------------------
    
    def add_message(self, message):
        self.txt_messages.configure(state = NORMAL)
        self.txt_messages.insert(END, str(strftime("%d.%m.%Y %H:%M:%S", gmtime()) + ' >> ' + str(message)))
        self.txt_messages.see(END)
        self.txt_messages.configure(state = DISABLED)
    
    #----------------
    # -- CALLBACKS --
    #----------------
    
    def browse_asm_clicked(self):
        
        path = filedialog.askopenfilename(initialdir = '/', title = 'Open file')
        
        if ( path != '' ):
            self.ent_asm_path.delete(0, END)
            self.ent_asm_path.insert(END, path)
            self.add_message('ASM source path set to: ' + path + '\n')
        
        
        
        
        
    def browse_bytecode_destination_clicked(self):
        
        path = filedialog.asksaveasfilename(initialdir = '/', title = 'Save file')
        
        if ( path != '' ):
            self.ent_bytecode_destination_path.delete(0, END)
            self.ent_bytecode_destination_path.insert(END, path)
            self.add_message('Bytecode destination path set to: ' + path + '\n')
            
            
            
            
            
    def create_firmware_image_clicked(self):
        self.imem = acu_utility.acu_imem()
        try:
            self.assembler = acu_assembler.acu_assembler(self.asm_path.get(), self.imem)
            self.assembler.make_imem(self.pseudo.get())
            for e in self.assembler.warnings:
                self.add_message('>>> ' + e + '\n')
            self.add_message('Firmware image created successfully.\n')
        except Exception as e:
            self.add_message(str(e) + '\n')
            
            
            
            
            
    def generate_bytecode_clicked(self):
        if (self.selected_imem_size_ass.get() == ''):
            self.add_message('Instruction memory size not set!\n')
            return
        try:
            path = self.bytecode_destination_path.get()
            self.assembler.generate_bytecode(path, int(self.selected_imem_size_ass.get()))
            self.add_message('Bytecode generated successfully to ' + path + '\n')
        except Exception as e:
            self.add_message(str(e) + '\n')
            
            
            
            
            
    def browse_bytecode_source_clicked(self):
        
        path = filedialog.askopenfilename(initialdir = '/', title = 'Open file')
        
        if ( path != '' ):
            self.ent_bytecode_source_path.delete(0, END)
            self.ent_bytecode_source_path.insert(END, path)
            self.add_message('Bytecode source path set to: ' + path + '\n')
            
            
            
            
            
    def copy_bytecode_path_from_assembler_clicked(self):
        path = self.bytecode_destination_path.get()
        self.ent_bytecode_source_path.delete(0, END)
        self.ent_bytecode_source_path.insert(END, path)
        self.add_message('Bytecode source path set to: ' + path + '\n')
        
        
        
        
        
    def copy_imem_size_from_assembler_clicked(self):
        self.combo_imem_sizes_dwn.set(self.selected_imem_size_ass.get())
        
        
        
        
    def download_clicked(self):
        
        if ( self.selected_com_port.get() == '' ):
            self.add_message('COM port not set!\n')
            return
        if ( self.selected_imem_size_dwn.get() == '' ):
            self.add_message('Instruction memory size not set!\n')
            return            
        
        self.add_message('Downloading started...\n')
        self.update()
        
        try:
            loader = acu_firmware_loader.acu_firmware_loader()
            loader.read_bytecode(self.bytecode_source_path.get())            
            loader.load_firmware(self.selected_com_port.get(), int(self.selected_imem_size_dwn.get()))
            self.add_message('Bytecode successfully downloaded!\n')
        except Exception as e:
            self.add_message(str(e) + '\n')
            
            
            
            
            
    def messages_clear_clicked(self):
        self.txt_messages.configure(state = NORMAL)
        self.txt_messages.delete('1.0', END)
        self.txt_messages.configure(state = DISABLED)
    
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
def main():
    
    root = Tk()
    app = acu_gui(root)
    #root.protocol('WM_DELETE_WINDOW', app.quit_clicked)
    root.mainloop()
    
    
if __name__ == '__main__':
    main()
#---------------------------------------------------------------------------------------------------