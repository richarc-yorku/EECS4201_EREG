#include "verilated.h"
#include "verilated_vcd_c.h"
#include <vector>
#include <string>
#include <cstring>

// Two-layer expansion trick to stringify the macro value, not the macro name
#define STRINGIFY(x) #x
#define TOSTRING(x) STRINGIFY(x)
#define TOP_HEADER TOSTRING(VL_TOP.h)

#include TOP_HEADER

int main(int argc, char **argv) {
    std::vector<std::string> arg_storage;
    std::vector<char*> new_argv;

    // Keep argv[0] (program name) as-is
    arg_storage.push_back(argv[0]);
    for (int i = 1; i < argc; i++) {
        arg_storage.push_back(argv[i]);
    }

#ifdef MEM_PATH
    // Only inject +MEM_PATH if the user didn't already pass one explicitly
    bool has_mem_path = false;
    for (int i = 1; i < argc; i++) {
        if (std::strncmp(argv[i], "+MEM_PATH=", 10) == 0) {
            has_mem_path = true;
            break;
        }
    }
    if (!has_mem_path) {
        arg_storage.push_back(std::string("+MEM_PATH=") + MEM_PATH);
    }
#endif

    for (auto &s : arg_storage) {
        new_argv.push_back(const_cast<char*>(s.c_str()));
    }

    Verilated::commandArgs((int)new_argv.size(), new_argv.data());
    Verilated::traceEverOn(true);

    VL_TOP* tb = new VL_TOP;
    VerilatedVcdC* tfp = new VerilatedVcdC;

    tb->trace(tfp, 99);

    // Safe VCD filename handling (prevents out-of-bounds access if no CLI argument is passed)
    const char* vcd_filename = "wave.vcd";
    for (int i = 1; i < argc; i++) {
        if (argv[i][0] != '+') { // Ignore +plusargs like +TEST_DIR
            vcd_filename = argv[i];
            break;
        }
    }

    tfp->open(vcd_filename);

    while (!Verilated::gotFinish()) {
        tb->eval();
        tfp->dump(Verilated::time());
        Verilated::timeInc(1);
    }

    tfp->close();
    delete tfp;
    delete tb;
    return 0;
}