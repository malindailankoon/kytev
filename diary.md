# diary

the latest entry is at the top. 



## 2026/12/27

alright this is very hyprocritical but i need this verification platform that i'm building for another project so i'm going to have to make this verificaiton environemnt asap so going to use gemini to finish up the rest. this commit has the last things i did. 

this is (hopefully) only for this sim stuff and the cpu designing i will do by myself. if not i'll be upfront as always, lol.



## 2026/12/24

going to start coding the axi4-lite interface between the virtual ram and the actual systemverilog.

have to look into how the sxi4-lite protocol works actually. 




## 2026/12/23

created a simple assembly file with three addi and add instructions. compiled them using the commands that gemini have me,

1) `riscv64-unknown-elf-gcc -march=rv32im -mabi=ilp32 -nostdlib -Ttext=0x80000000 sw/test.s -o sw/test.elf` 

 - `riscv64-unknown-elf-gcc`: this is the cross compiler, compiles inside x86 for riscv
    - `unknown`: no vendor specific hardware.
    - `elf`: it outputs a bare metal target, called an .elf file (Executable and Linkable Format), it's supposed to to have the machine code+headers+memory_addresses+label_names+debug_info. i'll check it out.
 - `-march=rv32im`: the machine architecture, the ISA
 - `-mabi=ilp32`: (Application Binary Interface). sets the software rules for data sizes and function calls. ilp32 means int, long, and pointers are all 32 bits wide (with no floating-point registers). Because the compiler defaults to 64-bit, leaving this out causes a mismatch error with rv32im.
 - `-nostdlib` (No Standard Library): normally gcc adds startup code and C libraries onto the program, this prevents that since my cpu won't have an OS (yet).
 - `-Ttext=0x80000000`: `.text` is the section where executable machine instructions live. this directive tells the linker that the program will reside in memory address starting at 0x80000000. this feels very wierd cuz this means the cpu will use normal addresses, and the virtual ram uses normal addresses and we add this in the middle sort of? gemini told me this is because we need to accomodate the Spike simulator. 
 - `sw/test.s -o sw/test.elf`: Takes `sw/test.s` as the input assembly file and writes the output to `sw/test.elf`.


when i ran it i got the following output:
```
/usr/lib/gcc/riscv64-unknown-elf/13.2.0/../../../riscv64-unknown-elf/bin/ld: warning: cannot find entry symbol _start; defaulting to 80000000
```

when the linker packages programs into .elf file, it looks for a `_start` label to identify where the execution starts, my assembly file had just three instructions and didn't have the label. i still got the .elf no problem

gemini told to add the label in future programs to look clean, now the assembly file looks like this:

```assembly
.global _start
_start:
    addi x28, x0, 0x5
    addi x29, x0, 0x9
    add x30, x28, x29
```

 - `.global _start`: the .global makes the _start label visible to the linker. 





2) `riscv64-unknown-elf-objcopy -O binary sw/test.elf sw/test.bin`

 - the load_bin() function doesn't understand elf format. If you loaded test.elf directly, address 0x80000000 would contain the ELF header bytes (0x7F 'E' 'L' 'F') instead of your first instruction, and your CPU would try to execute garbage.
 - `riscv64-unknown-elf-objcopy`: the program name
 - `-O binary`: sets the output as just binary of the instructions i wrote. 


 


3) `riscv64-unknown-elf-objdump -d sw/test.elf`
 - this converts the contents of the .elf file into human readable format and prints it. 
  - `d`: disassemble, Translates the machine code inside .text back into addresses, 32-bit hex words, and assembly instructions.

running this have the following output:

```
sw/test.elf:     file format elf32-littleriscv


Disassembly of section .text:

80000000 <_start>:
80000000:       00500e13                li      t3,5
80000004:       00900e93                li      t4,9
80000008:       01de0f33                add     t5,t3,t4
```

this doesn't match the instructions i wrote, and i can't find this in the instruction green card. 

these are what's called pseudo instructions, and li has two variants, one loads 12 bit immediates and the other 32 bits. since the numbers we added were smaller it uses the 12 bit one. 

we can add a directive to not use these psuedoinstructions: `riscv64-unknown-elf-objdump -d -M no-aliases,numeric sw/test.elf`

which outputs, 

```
sw/test.elf:     file format elf32-littleriscv


Disassembly of section .text:

80000000 <_start>:
80000000:       00500e13                addi    x28,x0,5
80000004:       00900e93                addi    x29,x0,9
80000008:       01de0f33                add     x30,x28,x29
```


ok, ran the test_ram.cpp with the .bin file and it works, now to start wiring the virtual ram to a systemverilog module over axi4-lite. i'll commit these things first, check out the 9:47 ish commit.



## 2026/12/22

found some bugs in the code, 
 - the write strobe in the ram.cpp had `0x` instead of `0b` prefix. (bug still presists) 
 - the checking of the specific bits in the write strobe used logical and operators, not the bitwise and. (but the bug still persists) 
 - i'm a fucking retard. i implemented the writing by checking if each write strobe bit is 1 and if it is then to write the corresponding data to the corresponding offset from the address. but my dumbass wrote this in if-else if blocks so only the first bit in the wstrb is checked. all of the checking should be in if blocks. **this fixed the bug** check the 14:22 commit. 


 well after getting feedback from gemini there are still some bugs. this is what it told:
 

 >**Bugs Caught in `ram.cpp`**
 >* **Unsigned wrap-around in bounds check (`read` / `write`):** Checking `(addr + 4) > RAM_BASE + RAM_SIZE` overflows 32-bit unsigned math on `0xFFFFFFFC` (`0xFFFFFFFC + 4 == 0x00000000`), letting an out-of-bounds aligned address slip past the guard and segfault. Need to rewrite the bounds math without adding to an untrusted `addr`.
 >* **Dangling `else` in `write()`:** The `else { return -2; }` only attaches to the final `if` (bit 3 of `wstrb`), so every valid partial write where bit 3 is `0` (`sb`, lower `sh`) falsely returns an error. Also need to reject masks with upper bits (`> 0b1111`) set.
 >* **Broken `load_bin()` logic:** Checking `read_bytes == RAM_SIZE` is backwards—it rejects normal programs smaller than 1 MB and silently truncates files larger than 1 MB. Also crashes if passed a `nullptr` `FILE*`; should take a file path string and handle open/size-check/close inside `RAM`.

 >**Bugs & Gaps in `test_ram.cpp`**
 >* **Copy-paste check bug:** Test 1.2 checked `x < 0` instead of `y < 0` (and Tests 4.1/4.2 printed `x` instead of `z`/`p`).
 >* **Missing coverage:** Need tests for partial `wstrb` writes, `0xFFFFFFFC` wrap-around, in-bounds unaligned addresses (`0x80000002`, catching `std::invalid_argument`), exact 1-word boundaries (`RAM_BASE - 4`, `RAM_BASE + RAM_SIZE`), and loading a real RISC-V `.bin` compared against `objdump`.

 >**Refactoring To-Do**
 >* Unify error handling across `read()`, `write()`, and `load_bin()` (exceptions everywhere instead of mixing exceptions with magic return codes `-1..-4` and `1`).
 >* Include the offending address in hex inside error messages.
 >* Replace `#define RAM_BASE` / `RAM_SIZE` with `static constexpr uint32_t` constants inside `RAM`, and make RAM size configurable via the constructor (default 1 MB).

 
i think i'm going to give up coding the virtual ram by myself. it's just so much coding and i don't want to waste my time doing this rather than coding the actual CPUs. because i only have around 6 months to get to multicore i can't waste my time handcoding every god damn thing to satisfy my ego. let's see what gemini will generate.

ooh there are alot to learn going through the code that he generated.
 - there is a difference between `addr > (RAM_BASE + RAM_SIZE - 4)` and `(addr + 4) > (RAM_BASE + RAM_SIZE)` in cpp. this is how gemini solved the overflow error. even though both of them are mathematically identical, `addr+4` will overflow for `addr=0xFFFFFFFC`.

commited the ai gennerated virtual ram file on 16:18 commit. also got to know that git automatically tracks the date and time of the commits so no need to add the data and time to the commit message. it kinda looks cool tho so i'm gonna keep doing it. 



## 2026/12/21

finished the ram.cpp and ram.hpp files for the virtual ram class. compiled them (without linking) to check any flaws. used the following command to do it,

``` g++ -std=c++17 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Werror -c ram.cpp ```

when learning how to code classes in cpp i got feedback from ai that there is a better way to do the write functions instead of using a bunch of if-elseif code. i didn't ask for it cuz i wanted to see if this works before trying to improve it. 


lol i sent my codes to my main supervising ai and he's absolutely roasting it. i'll commit my code before fixing the things he's pointinig out.

these are all the things gemini is pointing out:

```
Missing Spec Requirements (3 Blockers)
Zero bounds checking in read() and write().

If a buggy CPU requests 0x00000004, addr - 0x8000'0000 wraps around to a 2-billion-plus index and crashes your program with a raw segfault instead of printing the bad hex address and failing cleanly.

If a CPU requests 0x800FFFFD (1 byte from the end of RAM), mem[addr_abs + 3] reads past the end of the vector into garbage memory.

Both read() and write() must verify the address is within [BASE, BASE + size) and that all 4 bytes of the word fit inside RAM—without letting unsigned addition or subtraction wrap around.

Zero alignment checking.

Passing an unaligned address like 0x80000002 silently reads/writes across two 32-bit words instead of rejecting it loudly. Check that the address is divisible by 4 before touching mem.

No .bin file loader.

Your RAM has no method to open a raw binary file from disk, check that it exists and fits inside RAM, and load its bytes starting at 0x80000000.

Design Flaws in What You Wrote
The if / else if ladder in write() has to go.

You wrote 45 lines of copy-pasted branches checking 7 hardcoded wstrb patterns. That leaves out the other 9 valid 4-bit masks (like 0b1010 or 0b1110), silently ignores any wstrb where an upper bit above bit 3 happens to be set, and is a magnet for typos.

Replace all 7 branches with 4 independent bit checks (or a 4-iteration loop) that test bit 0, bit 1, bit 2, and bit 3 separately. The entire write() logic shrinks to under 10 lines and automatically handles every possible 4-bit strobe.

Bad constructor interface.

Taking std::vector<uint8_t>& init_vals forces whoever uses RAM to build a 1 MB vector themselves outside the class—and then mem(init_vals) copies all 1 MB a second time.

Have the constructor take the RAM size in bytes (with a 1 MB default) and initialize mem to all zeros internally. Loading program bytes belongs in your separate .bin loader method, not the constructor.

Hardcoded magic number 0x8000'0000.

You already typed 0x8000'0000 twice, and you are about to need it again for bounds checking and .bin loading. Define it once as a named constant inside RAM so every function uses the exact same base address.

Mark read() as const.

Reading from memory should never modify the RAM object. Putting const at the end of read()'s signature tells the compiler to enforce that rule for you.

What to Do Next
Fix the issues above in ram.hpp and ram.cpp, then write sim/test_ram.cpp (with main()) that actually compiles into an executable and tests:

Full-word writes and reads at 0x80000000 and the very last valid word address (0x800FFFFC).

Partial writes using wstrb (0b0001, 0b1100, etc.) proving little-endian byte order and untouched neighboring bytes.

Loading a real .bin file compiled from a tiny RISC-V assembly file in sw/ and matching the words read from RAM against riscv64-unknown-elf-objdump.

Triggering your safety traps (below 0x80000000, past the end, 0xFFFFFFFC wrap-around, and an unaligned address like 0x80000002).

Bring back the updated ram.hpp, ram.cpp, test_ram.cpp, and your test printout once it runs—or paste any compiler/linker error if you get stuck.
```

did the fixes to the ram.hpp and .cpp, and wrote a simple test_ram.cpp. compiling the setup using, 

```g++ -std=c++17 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Werror test_ram.cpp ram.cpp -o test_ram```

well there are some errors in the read or write functions, when i read from the written memory locations i get 0xEF instead of 0xDEADBEEF. i'll work on this tomorrow. it's 11.15 rn.



## up to 2026/12/21

didn't keep explicit track of the tasks during upto this point, but what i did was setup all the tools: verilator, g++, spike simulator, gtkwave, gcc toolchain for risc-v (check the main readme for installation guide). and also started working on the virtual ram file that will be used by the simulation cpu in verilator. 




