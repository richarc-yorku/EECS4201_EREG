// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See Vtop_tb.h for the primary calling header

#include "Vtop_tb__pch.h"

void Vtop_tb___024root___timing_ready(Vtop_tb___024root* vlSelf);

VL_ATTR_COLD void Vtop_tb___024root___eval_static(Vtop_tb___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___eval_static\n"); );
    Vtop_tb__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
    {
        // Inlined CFunc: _eval_static__TOP
        vlSelfRef.top_tb__DOT__clk = 0U;
        vlSelfRef.top_tb__DOT__rst = 1U;
        vlSelfRef.top_tb__DOT__is_program = 0U;
        vlSelfRef.top_tb__DOT__ecall_delay_cnt = 0U;
        vlSelfRef.top_tb__DOT__program_delay_cnt = 0U;
        vlSelfRef.top_tb__DOT__counter = 0U;
        vlSelfRef.top_tb__DOT__total_cycles = 0U;
        vlSelfRef.top_tb__DOT__insn_exe = 0U;
        vlSelfRef.top_tb__DOT__stalls = 0U;
        vlSelfRef.top_tb__DOT__squashes = 0U;
        vlSelfRef.top_tb__DOT__cpi = 0.0;
        vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__ram__DOT__unnamedblk1__DOT__mem_path = ""s;
        vlSelfRef.top_tb__DOT__hut__DOT__fetch1__DOT__pc = 0x01000000U;
    }
    vlSelfRef.__VactTriggered[0U] = (4ULL | vlSelfRef.__VactTriggered[0U]);
    vlSelfRef.__Vtrigprevexpr___TOP__top_tb__DOT__clk__0 = 0U;
    vlSelfRef.__Vtrigprevexpr_hcb75b344__1 = 0U;
    Vtop_tb___024root___timing_ready(vlSelf);
    do {
        vlSelfRef.__VactTriggeredAcc[vlSelfRef.__Vi] 
            = vlSelfRef.__VactTriggered[vlSelfRef.__Vi];
        vlSelfRef.__Vi = ((IData)(1U) + vlSelfRef.__Vi);
    } while ((0U >= vlSelfRef.__Vi));
}

#ifdef VL_DEBUG
VL_ATTR_COLD void Vtop_tb___024root___dump_triggers__stl(const VlUnpacked<QData/*63:0*/, 1> &triggers, const std::string &tag);
#endif  // VL_DEBUG
VL_ATTR_COLD bool Vtop_tb___024root___trigger_anySet__stl(const VlUnpacked<QData/*63:0*/, 1> &in);
VL_ATTR_COLD void Vtop_tb___024root___stl_sequent__TOP__0(Vtop_tb___024root* vlSelf);

VL_ATTR_COLD bool Vtop_tb___024root___eval_stl(Vtop_tb___024root* vlSelf, CData/*0:0*/ firstIteration) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___eval_stl\n"); );
    Vtop_tb__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    CData/*0:0*/ __VstlExecute;
    // Body
    vlSelfRef.__VstlTriggered[0U] = ((0xfffffffffffffffeULL 
                                      & vlSelfRef.__VstlTriggered[0U]) 
                                     | (IData)((IData)(firstIteration)));
#ifdef VL_DEBUG
    if (VL_UNLIKELY(vlSymsp->_vm_contextp__->debug())) {
        Vtop_tb___024root___dump_triggers__stl(vlSelfRef.__VstlTriggered, "stl"s);
    }
#endif
    __VstlExecute = Vtop_tb___024root___trigger_anySet__stl(vlSelfRef.__VstlTriggered);
    if (__VstlExecute) {
        {
            // Inlined CFunc: _eval_body__stl
            if ((1ULL & vlSelfRef.__VstlTriggered[0U])) {
                Vtop_tb___024root___stl_sequent__TOP__0(vlSelf);
                {
                    // Inlined CFunc: __Vm_traceActivitySetAll
                    vlSelfRef.__Vm_traceActivity[0U] = 1U;
                    vlSelfRef.__Vm_traceActivity[1U] = 1U;
                }
            }
        }
    }
    return (__VstlExecute);
}

VL_ATTR_COLD void Vtop_tb___024root___eval_dump_triggers__stl(Vtop_tb___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___eval_dump_triggers__stl\n"); );
    Vtop_tb__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
#ifdef VL_DEBUG
    Vtop_tb___024root___dump_triggers__stl(vlSelfRef.__VstlTriggered, "stl"s);
#endif
}

#ifdef VL_DEBUG
VL_ATTR_COLD void Vtop_tb___024root___dump_triggers__ico(const VlUnpacked<QData/*63:0*/, 1> &triggers, const std::string &tag);
#endif  // VL_DEBUG

VL_ATTR_COLD void Vtop_tb___024root___eval_dump_triggers__ico(Vtop_tb___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___eval_dump_triggers__ico\n"); );
    Vtop_tb__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
#ifdef VL_DEBUG
    Vtop_tb___024root___dump_triggers__ico(vlSelfRef.__VicoTriggered, "ico"s);
#endif
}

#ifdef VL_DEBUG
VL_ATTR_COLD void Vtop_tb___024root___dump_triggers__act(const VlUnpacked<QData/*63:0*/, 1> &triggers, const std::string &tag);
#endif  // VL_DEBUG

VL_ATTR_COLD void Vtop_tb___024root___eval_dump_triggers__act(Vtop_tb___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___eval_dump_triggers__act\n"); );
    Vtop_tb__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
#ifdef VL_DEBUG
    Vtop_tb___024root___dump_triggers__act(vlSelfRef.__VactTriggered, "act"s);
#endif
}

VL_ATTR_COLD void Vtop_tb___024root___eval_dump_triggers__nba(Vtop_tb___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___eval_dump_triggers__nba\n"); );
    Vtop_tb__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
#ifdef VL_DEBUG
    Vtop_tb___024root___dump_triggers__act(vlSelfRef.__VnbaTriggered, "nba"s);
#endif
}

VL_ATTR_COLD void Vtop_tb___024root___eval_dump_triggers__obs(Vtop_tb___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___eval_dump_triggers__obs\n"); );
    Vtop_tb__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
}

VL_ATTR_COLD void Vtop_tb___024root___eval_dump_triggers__react(Vtop_tb___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___eval_dump_triggers__react\n"); );
    Vtop_tb__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
}

VL_ATTR_COLD void Vtop_tb___024root___eval_final(Vtop_tb___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___eval_final\n"); );
    Vtop_tb__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
}

#ifdef VL_DEBUG
VL_ATTR_COLD void Vtop_tb___024root___dump_triggers__stl(const VlUnpacked<QData/*63:0*/, 1> &triggers, const std::string &tag) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___dump_triggers__stl\n"); );
    // Body
    if ((1U & (~ (IData)(Vtop_tb___024root___trigger_anySet__stl(triggers))))) {
        VL_DBG_MSGS("         No '" + tag + "' region triggers active\n");
    }
    if ((1U & (IData)(triggers[0U]))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 0 is active: Internal 'stl' trigger - first iteration\n");
    }
}
#endif  // VL_DEBUG

VL_ATTR_COLD bool Vtop_tb___024root___trigger_anySet__stl(const VlUnpacked<QData/*63:0*/, 1> &in) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___trigger_anySet__stl\n"); );
    // Locals
    IData/*31:0*/ n;
    // Body
    n = 0U;
    do {
        if (in[n]) {
            return (1U);
        }
        n = ((IData)(1U) + n);
    } while ((1U > n));
    return (0U);
}

extern const VlWide<16>/*511:0*/ Vtop_tb__ConstPool__CONST_h93e1b771_0;

VL_ATTR_COLD void Vtop_tb___024root___stl_sequent__TOP__0(Vtop_tb___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___stl_sequent__TOP__0\n"); );
    Vtop_tb__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Locals
    CData/*3:0*/ __VdfgRegularize_h6e95ff9d_0_2;
    __VdfgRegularize_h6e95ff9d_0_2 = 0;
    IData/*31:0*/ __VdfgRegularize_h6e95ff9d_0_4;
    __VdfgRegularize_h6e95ff9d_0_4 = 0;
    CData/*3:0*/ __VdfgRegularize_h6e95ff9d_0_5;
    __VdfgRegularize_h6e95ff9d_0_5 = 0;
    IData/*31:0*/ __VdfgRegularize_h6e95ff9d_0_8;
    __VdfgRegularize_h6e95ff9d_0_8 = 0;
    CData/*3:0*/ __VdfgRegularize_h6e95ff9d_0_11;
    __VdfgRegularize_h6e95ff9d_0_11 = 0;
    // Body
    vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__pc_i 
        = (vlSelfRef.top_tb__DOT__hut__DOT__fetch1__DOT__pc 
           & (- (IData)((1U & (~ (IData)(vlSelfRef.top_tb__DOT__rst))))));
    vlSelfRef.top_tb__DOT__hut__DOT__f_insn = 0U;
    if (vlSelfRef.top_tb__DOT__rst) {
        vlSelfRef.top_tb__DOT__hut__DOT__f_insn = 0U;
    } else if (VL_LIKELY((((0x01000000U <= vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__pc_i) 
                           & (0x01100000U > ((IData)(3U) 
                                             + vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__pc_i)))))) {
        vlSelfRef.top_tb__DOT__hut__DOT__f_insn = vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__ram__DOT__main_memory
            [(0x0003ffffU & ((vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__pc_i 
                              - (IData)(0x01000000U)) 
                             >> 2U))];
    } else {
        vlSelfRef.top_tb__DOT__hut__DOT__f_insn = 0xdeadbeefU;
        VL_WRITEF_NX("IMEMORY: 00B read @0x%08h (mapped 0x%08h)\n",2
                     , '#',32,vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__pc_i
                     , '#',32,((vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__pc_i 
                                - (IData)(0x01000000U)) 
                               >> 2U));
    }
    vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__regwren_o 
        = ((0x33U == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
           | ((3U == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
              | ((0x67U == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
                 | ((0x6fU == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
                    | ((0x13U == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
                       | ((0x37U == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
                          | (0x17U == (0x0000007fU 
                                       & vlSelfRef.top_tb__DOT__hut__DOT__f_insn))))))));
    vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__rd_o 
        = (0x0000001fU & ((vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                           >> 7U) & (- (IData)(((0x23U 
                                                 != 
                                                 (0x0000007fU 
                                                  & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
                                                & (0x63U 
                                                   != 
                                                   (0x0000007fU 
                                                    & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)))))));
    vlSelfRef.top_tb__DOT__hut__DOT__fetch1__DOT__jump_branch_i 
        = (((0x63U == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
            && (1U & (0x73U >> (7U & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                      >> 0x0000000cU))))) 
           | ((0x6fU == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
              | (0x67U == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn))));
    vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__rs1sel_o 
        = ((0x37U != (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
           & ((0x17U != (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
              & (0x6fU != (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn))));
    __VdfgRegularize_h6e95ff9d_0_4 = ((((- (IData)(
                                                   (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                    >> 0x0000001fU))) 
                                        << 0x0000000cU) 
                                       | (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                          >> 0x00000014U)) 
                                      & (- (IData)(
                                                   (3U 
                                                    == 
                                                    (3U 
                                                     & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)))));
    __VdfgRegularize_h6e95ff9d_0_8 = (0xfffff000U & 
                                      (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                       & (- (IData)(
                                                    (3U 
                                                     == 
                                                     (3U 
                                                      & vlSelfRef.top_tb__DOT__hut__DOT__f_insn))))));
    vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__rs2sel_o 
        = ((0x63U == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
           | (0x33U == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)));
    __VdfgRegularize_h6e95ff9d_0_5 = ((0x00002000U 
                                       & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                       ? ((0x00001000U 
                                           & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                           ? 2U : 3U)
                                       : ((0x00001000U 
                                           & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                           ? ((0x20U 
                                               == (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                   >> 0x00000019U))
                                               ? 7U
                                               : 6U)
                                           : 4U));
    __VdfgRegularize_h6e95ff9d_0_2 = (0x0000000fU & 
                                      ((- (IData)((1U 
                                                   & (~ 
                                                      (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                       >> 1U))))) 
                                       | (- (IData)(
                                                    (1U 
                                                     & (~ vlSelfRef.top_tb__DOT__hut__DOT__f_insn))))));
    vlSelfRef.top_tb__DOT__hut__DOT__e_alu1__DOT__bc__DOT__rs1_i 
        = ((IData)(vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__rs1sel_o)
            ? vlSelfRef.top_tb__DOT__hut__DOT__register_file1__DOT__x
           [(0x0000001fU & ((vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                             >> 0x0000000fU) & (- (IData)((IData)(vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__rs1sel_o)))))]
            : vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__pc_i);
    vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__rs2_o 
        = (0x0000001fU & ((vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                           >> 0x00000014U) & (- (IData)(
                                                        ((0x23U 
                                                          == 
                                                          (0x0000007fU 
                                                           & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) 
                                                         | (IData)(vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__rs2sel_o))))));
    __VdfgRegularize_h6e95ff9d_0_11 = (0x0000000fU 
                                       & ((- (IData)(
                                                     (1U 
                                                      & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                         >> 2U)))) 
                                          | ((- (IData)(
                                                        (1U 
                                                         & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                            >> 3U)))) 
                                             | (IData)(__VdfgRegularize_h6e95ff9d_0_2))));
    if ((0x00000040U & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) {
        vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__imm_o 
            = ((- (IData)((1U & (~ (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                    >> 4U))))) & ((
                                                   (8U 
                                                    & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                                    ? 
                                                   (((((0x00000ffeU 
                                                        & ((- (IData)(
                                                                      (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                                       >> 0x0000001fU))) 
                                                           << 1U)) 
                                                       | (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                          >> 0x0000001fU)) 
                                                      << 0x00000014U) 
                                                     | ((((0x000001feU 
                                                           & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                              >> 0x0000000bU)) 
                                                          | (1U 
                                                             & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                                >> 0x00000014U))) 
                                                         << 0x0000000bU) 
                                                        | (0x000007feU 
                                                           & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                              >> 0x00000014U)))) 
                                                    & (- (IData)(
                                                                 (7U 
                                                                  == 
                                                                  (7U 
                                                                   & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)))))
                                                    : 
                                                   ((4U 
                                                     & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                                     ? __VdfgRegularize_h6e95ff9d_0_4
                                                     : 
                                                    ((((- (IData)(
                                                                  (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                                   >> 0x0000001fU))) 
                                                       << 0x0000000dU) 
                                                      | ((((2U 
                                                            & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                               >> 0x0000001eU)) 
                                                           | (1U 
                                                              & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                                 >> 7U))) 
                                                          << 0x0000000bU) 
                                                         | ((0x000007e0U 
                                                             & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                                >> 0x00000014U)) 
                                                            | (0x0000001eU 
                                                               & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                                  >> 7U))))) 
                                                     & (- (IData)(
                                                                  (3U 
                                                                   == 
                                                                   (3U 
                                                                    & vlSelfRef.top_tb__DOT__hut__DOT__f_insn))))))) 
                                                  & (- (IData)(
                                                               (1U 
                                                                & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                                   >> 5U))))));
        vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__alusel_o 
            = (0x0000000fU & ((IData)(__VdfgRegularize_h6e95ff9d_0_2) 
                              | ((- (IData)((1U & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                   >> 4U)))) 
                                 | ((- (IData)((1U 
                                                & (~ 
                                                   (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                    >> 5U))))) 
                                    | ((- (IData)((1U 
                                                   & (~ 
                                                      (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                       >> 2U))))) 
                                       & (- (IData)(
                                                    (1U 
                                                     & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                        >> 3U)))))))));
    } else if ((0x00000020U & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) {
        if ((0x00000010U & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) {
            vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__imm_o 
                = ((- (IData)((IData)((4U == (0x0000000cU 
                                              & vlSelfRef.top_tb__DOT__hut__DOT__f_insn))))) 
                   & __VdfgRegularize_h6e95ff9d_0_8);
            vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__alusel_o 
                = (0x0000000fU & ((- (IData)((1U & 
                                              (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                               >> 2U)))) 
                                  | ((IData)(__VdfgRegularize_h6e95ff9d_0_2) 
                                     | (((0x00004000U 
                                          & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                          ? (IData)(__VdfgRegularize_h6e95ff9d_0_5)
                                          : ((0x00002000U 
                                              & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                              ? ((0x00001000U 
                                                  & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                                  ? 9U
                                                  : 8U)
                                              : ((0x00001000U 
                                                  & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                                  ? 5U
                                                  : 
                                                 (1U 
                                                  & (- (IData)(
                                                               (0x20U 
                                                                == 
                                                                (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                                 >> 0x00000019U)))))))) 
                                        | (- (IData)(
                                                     (1U 
                                                      & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                         >> 3U))))))));
        } else {
            vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__imm_o 
                = ((((- (IData)((vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                 >> 0x0000001fU))) 
                     << 0x0000000cU) | ((0x00000fe0U 
                                         & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                            >> 0x00000014U)) 
                                        | (0x0000001fU 
                                           & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                              >> 7U)))) 
                   & (- (IData)((IData)((3U == (0x0000000fU 
                                                & vlSelfRef.top_tb__DOT__hut__DOT__f_insn))))));
            vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__alusel_o 
                = (0x0000000fU & (IData)(__VdfgRegularize_h6e95ff9d_0_11));
        }
    } else if ((0x00000010U & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)) {
        vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__imm_o 
            = (((4U & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                 ? __VdfgRegularize_h6e95ff9d_0_8 : __VdfgRegularize_h6e95ff9d_0_4) 
               & (- (IData)((1U & (~ (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                      >> 3U))))));
        vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__alusel_o 
            = (0x0000000fU & (((4U & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                ? (IData)(__VdfgRegularize_h6e95ff9d_0_2)
                                : ((- (IData)((1U & 
                                               (~ vlSelfRef.top_tb__DOT__hut__DOT__f_insn)))) 
                                   | (((0x00004000U 
                                        & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                        ? (IData)(__VdfgRegularize_h6e95ff9d_0_5)
                                        : ((0x00002000U 
                                            & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                            ? ((0x00001000U 
                                                & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                                                ? 9U
                                                : 8U)
                                            : (5U & 
                                               (- (IData)(
                                                          (1U 
                                                           & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                              >> 0x0000000cU))))))) 
                                      | (- (IData)(
                                                   (1U 
                                                    & (~ 
                                                       (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                        >> 1U)))))))) 
                              | (- (IData)((1U & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                  >> 3U))))));
    } else {
        vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__imm_o 
            = (__VdfgRegularize_h6e95ff9d_0_4 & ((- (IData)(
                                                            (1U 
                                                             & (~ 
                                                                (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                                 >> 3U))))) 
                                                 & (- (IData)(
                                                              (1U 
                                                               & (~ 
                                                                  (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                                   >> 2U)))))));
        vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__alusel_o 
            = (0x0000000fU & (IData)(__VdfgRegularize_h6e95ff9d_0_11));
    }
    vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__ram__DOT__data_i 
        = (((0U == (7U & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                          >> 0x0000000cU))) ? ((vlSelfRef.top_tb__DOT__hut__DOT__register_file1__DOT__x
                                                [vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__rs2_o] 
                                                << 0x00000018U) 
                                               | ((0x00ff0000U 
                                                   & (vlSelfRef.top_tb__DOT__hut__DOT__register_file1__DOT__x
                                                      [vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__rs2_o] 
                                                      << 0x00000010U)) 
                                                  | ((0x0000ff00U 
                                                      & (vlSelfRef.top_tb__DOT__hut__DOT__register_file1__DOT__x
                                                         [vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__rs2_o] 
                                                         << 8U)) 
                                                     | (0x000000ffU 
                                                        & vlSelfRef.top_tb__DOT__hut__DOT__register_file1__DOT__x
                                                        [vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__rs2_o]))))
             : ((1U == (7U & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                              >> 0x0000000cU))) ? (
                                                   (vlSelfRef.top_tb__DOT__hut__DOT__register_file1__DOT__x
                                                    [vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__rs2_o] 
                                                    << 0x00000010U) 
                                                   | (0x0000ffffU 
                                                      & vlSelfRef.top_tb__DOT__hut__DOT__register_file1__DOT__x
                                                      [vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__rs2_o]))
                 : ((2U == (7U & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                  >> 0x0000000cU)))
                     ? vlSelfRef.top_tb__DOT__hut__DOT__register_file1__DOT__x
                    [vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__rs2_o]
                     : 0U))) & (- (IData)((0x23U == 
                                           (0x0000007fU 
                                            & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)))));
    vlSelfRef.top_tb__DOT__hut__DOT__e_alu1__DOT__bc__DOT__rs2_i 
        = ((IData)(vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__rs2sel_o)
            ? vlSelfRef.top_tb__DOT__hut__DOT__register_file1__DOT__x
           [vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__rs2_o]
            : vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__imm_o);
    vlSelfRef.top_tb__DOT__hut__DOT__e_alu1__DOT__res_o 
        = Vtop_tb__ConstPool__CONST_h93e1b771_0[(0x07ffffffU 
                                                 & (IData)(vlSelfRef.top_tb__DOT__hut__DOT__control1__DOT__alusel_o))];
    vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__ram__DOT__bytelane_i 
        = (0x0000000fU & (((0U == (7U & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                         >> 0x0000000cU)))
                            ? ((IData)(1U) << (3U & vlSelfRef.top_tb__DOT__hut__DOT__e_alu1__DOT__res_o))
                            : ((1U == (7U & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                             >> 0x0000000cU)))
                                ? ((IData)(3U) << (3U 
                                                   & vlSelfRef.top_tb__DOT__hut__DOT__e_alu1__DOT__res_o))
                                : (((IData)(0x0fU) 
                                    << (3U & vlSelfRef.top_tb__DOT__hut__DOT__e_alu1__DOT__res_o)) 
                                   & (- (IData)((2U 
                                                 == 
                                                 (7U 
                                                  & (vlSelfRef.top_tb__DOT__hut__DOT__f_insn 
                                                     >> 0x0000000cU)))))))) 
                          & (- (IData)((0x23U == (0x0000007fU 
                                                  & vlSelfRef.top_tb__DOT__hut__DOT__f_insn))))));
    vlSelfRef.top_tb__DOT__hut__DOT__fetch1__DOT__next_pc_i 
        = ((IData)(vlSelfRef.top_tb__DOT__hut__DOT__fetch1__DOT__jump_branch_i)
            ? (0xfffffffeU & vlSelfRef.top_tb__DOT__hut__DOT__e_alu1__DOT__res_o)
            : vlSelfRef.top_tb__DOT__hut__DOT__decode1__DOT__pc_i);
    vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__mem_con__DOT__shifted_data = 0U;
    vlSelfRef.top_tb__DOT__hut__DOT__m_data_o = 0U;
    if (vlSelfRef.top_tb__DOT__rst) {
        vlSelfRef.top_tb__DOT__hut__DOT__m_data_o = 0U;
    } else if ((3U == (0x0000007fU & vlSelfRef.top_tb__DOT__hut__DOT__f_insn))) {
        vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__mem_con__DOT__shifted_data 
            = VL_SHIFTR_III(32,32,32, (((~ (IData)(vlSelfRef.top_tb__DOT__rst)) 
                                        & (3U == (0x0000007fU 
                                                  & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)))
                                        ? vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__ram__DOT__main_memory
                                       [(0x0003ffffU 
                                         & ((vlSelfRef.top_tb__DOT__hut__DOT__e_alu1__DOT__res_o 
                                             - (IData)(0x01000000U)) 
                                            >> 2U))]
                                        : 0U), (0x00000018U 
                                                & (vlSelfRef.top_tb__DOT__hut__DOT__e_alu1__DOT__res_o 
                                                   << 3U)));
        vlSelfRef.top_tb__DOT__hut__DOT__m_data_o = 
            ((0x00004000U & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
              ? ((0x00002000U & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                  ? vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__mem_con__DOT__shifted_data
                  : ((0x00001000U & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                      ? (0x0000ffffU & vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__mem_con__DOT__shifted_data)
                      : (0x000000ffU & vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__mem_con__DOT__shifted_data)))
              : ((0x00002000U & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                  ? vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__mem_con__DOT__shifted_data
                  : ((0x00001000U & vlSelfRef.top_tb__DOT__hut__DOT__f_insn)
                      ? (((- (IData)((1U & (vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__mem_con__DOT__shifted_data 
                                            >> 0x0fU)))) 
                          << 0x00000010U) | (0x0000ffffU 
                                             & vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__mem_con__DOT__shifted_data))
                      : (((- (IData)((1U & (vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__mem_con__DOT__shifted_data 
                                            >> 7U)))) 
                          << 8U) | (0x000000ffU & vlSelfRef.top_tb__DOT__hut__DOT__memory1__DOT__mem_con__DOT__shifted_data)))));
    }
}

bool Vtop_tb___024root___trigger_anySet__ico(const VlUnpacked<QData/*63:0*/, 1> &in);

#ifdef VL_DEBUG
VL_ATTR_COLD void Vtop_tb___024root___dump_triggers__ico(const VlUnpacked<QData/*63:0*/, 1> &triggers, const std::string &tag) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___dump_triggers__ico\n"); );
    // Body
    if ((1U & (~ (IData)(Vtop_tb___024root___trigger_anySet__ico(triggers))))) {
        VL_DBG_MSGS("         No '" + tag + "' region triggers active\n");
    }
    if ((1U & (IData)(triggers[0U]))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 0 is active: Internal 'ico' trigger - first iteration\n");
    }
}
#endif  // VL_DEBUG

bool Vtop_tb___024root___trigger_anySet__act(const VlUnpacked<QData/*63:0*/, 1> &in);

#ifdef VL_DEBUG
VL_ATTR_COLD void Vtop_tb___024root___dump_triggers__act(const VlUnpacked<QData/*63:0*/, 1> &triggers, const std::string &tag) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___dump_triggers__act\n"); );
    // Body
    if ((1U & (~ (IData)(Vtop_tb___024root___trigger_anySet__act(triggers))))) {
        VL_DBG_MSGS("         No '" + tag + "' region triggers active\n");
    }
    if ((1U & (IData)(triggers[0U]))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 0 is active: @(negedge top_tb.clk)\n");
    }
    if ((1U & (IData)((triggers[0U] >> 1U)))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 1 is active: @(posedge top_tb.clk)\n");
    }
    if ((1U & (IData)((triggers[0U] >> 2U)))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 2 is active: @( (~ top_tb.rst))\n");
    }
    if ((1U & (IData)((triggers[0U] >> 3U)))) {
        VL_DBG_MSGS("         '" + tag + "' region trigger index 3 is active: @([true] __VdlySched.awaitingCurrentTime())\n");
    }
}
#endif  // VL_DEBUG

VL_ATTR_COLD void Vtop_tb___024root___ctor_var_reset(Vtop_tb___024root* vlSelf) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    Vtop_tb___024root___ctor_var_reset\n"); );
    Vtop_tb__Syms* const __restrict vlSymsp VL_ATTR_UNUSED = vlSelf->vlSymsp;
    auto& vlSelfRef = std::ref(*vlSelf).get();
    // Body
    const uint64_t __VscopeHash = VL_MURMUR64_HASH(vlSelf->vlNamep);
    vlSelf->top_tb__DOT__hut__DOT__f_insn = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 13542611203290200054ull);
    vlSelf->top_tb__DOT__hut__DOT__pc_en = VL_SCOPED_RAND_RESET_I(1, __VscopeHash, 12839372786232784835ull);
    vlSelf->top_tb__DOT__hut__DOT__stall = VL_SCOPED_RAND_RESET_I(1, __VscopeHash, 9536733866580906414ull);
    vlSelf->top_tb__DOT__hut__DOT__flush = VL_SCOPED_RAND_RESET_I(1, __VscopeHash, 3394939018531267369ull);
    vlSelf->top_tb__DOT__hut__DOT__m_data_o = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 16783930623799575444ull);
    vlSelf->top_tb__DOT__hut__DOT__memory1__DOT__ram__DOT__data_i = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 12794331752739484218ull);
    vlSelf->top_tb__DOT__hut__DOT__memory1__DOT__ram__DOT__bytelane_i = VL_SCOPED_RAND_RESET_I(4, __VscopeHash, 13366731079126673286ull);
    for (int __Vi0 = 0; __Vi0 < 262144; ++__Vi0) {
        vlSelf->top_tb__DOT__hut__DOT__memory1__DOT__ram__DOT__main_memory[__Vi0] = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 6545294551680388856ull);
    }
    for (int __Vi0 = 0; __Vi0 < 1000; ++__Vi0) {
        vlSelf->top_tb__DOT__hut__DOT__memory1__DOT__ram__DOT__temp_memory[__Vi0] = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 1124325946118666933ull);
    }
    vlSelf->top_tb__DOT__hut__DOT__memory1__DOT__mem_con__DOT__shifted_data = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 1561893070667784643ull);
    vlSelf->top_tb__DOT__hut__DOT__e_alu1__DOT__res_o = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 13503343453840059102ull);
    vlSelf->top_tb__DOT__hut__DOT__e_alu1__DOT__bc__DOT__rs1_i = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 2254048448602608567ull);
    vlSelf->top_tb__DOT__hut__DOT__e_alu1__DOT__bc__DOT__rs2_i = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 5160049074500139488ull);
    for (int __Vi0 = 0; __Vi0 < 32; ++__Vi0) {
        vlSelf->top_tb__DOT__hut__DOT__register_file1__DOT__x[__Vi0] = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 14110349021503105127ull);
    }
    vlSelf->top_tb__DOT__hut__DOT__control1__DOT__regwren_o = VL_SCOPED_RAND_RESET_I(1, __VscopeHash, 7992456510845296927ull);
    vlSelf->top_tb__DOT__hut__DOT__control1__DOT__rs1sel_o = VL_SCOPED_RAND_RESET_I(1, __VscopeHash, 6503083993129009099ull);
    vlSelf->top_tb__DOT__hut__DOT__control1__DOT__rs2sel_o = VL_SCOPED_RAND_RESET_I(1, __VscopeHash, 6935671663346340326ull);
    vlSelf->top_tb__DOT__hut__DOT__control1__DOT__alusel_o = VL_SCOPED_RAND_RESET_I(4, __VscopeHash, 1195781392309250614ull);
    vlSelf->top_tb__DOT__hut__DOT__decode1__DOT__pc_i = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 10763308406859024021ull);
    vlSelf->top_tb__DOT__hut__DOT__decode1__DOT__rd_o = VL_SCOPED_RAND_RESET_I(5, __VscopeHash, 7218902778205431791ull);
    vlSelf->top_tb__DOT__hut__DOT__decode1__DOT__rs2_o = VL_SCOPED_RAND_RESET_I(5, __VscopeHash, 12335263348211142902ull);
    vlSelf->top_tb__DOT__hut__DOT__decode1__DOT__imm_o = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 2668340478757507266ull);
    vlSelf->top_tb__DOT__hut__DOT__fetch1__DOT__next_pc_i = VL_SCOPED_RAND_RESET_I(32, __VscopeHash, 15765481210073023072ull);
    vlSelf->top_tb__DOT__hut__DOT__fetch1__DOT__jump_branch_i = VL_SCOPED_RAND_RESET_I(1, __VscopeHash, 9615424405168761670ull);
    for (int __Vi0 = 0; __Vi0 < 1; ++__Vi0) {
        vlSelf->__VstlTriggered[__Vi0] = 0;
    }
    for (int __Vi0 = 0; __Vi0 < 1; ++__Vi0) {
        vlSelf->__VicoTriggered[__Vi0] = 0;
    }
    for (int __Vi0 = 0; __Vi0 < 1; ++__Vi0) {
        vlSelf->__VactTriggered[__Vi0] = 0;
    }
    for (int __Vi0 = 0; __Vi0 < 1; ++__Vi0) {
        vlSelf->__VactTriggeredAcc[__Vi0] = 0;
    }
    vlSelf->__Vtrigprevexpr___TOP__top_tb__DOT__clk__0 = 0;
    vlSelf->__Vtrigprevexpr_hcb75b344__1 = 0;
    for (int __Vi0 = 0; __Vi0 < 1; ++__Vi0) {
        vlSelf->__VnbaTriggered[__Vi0] = 0;
    }
    vlSelf->__Vi = 0;
    for (int __Vi0 = 0; __Vi0 < 2; ++__Vi0) {
        vlSelf->__Vm_traceActivity[__Vi0] = 0;
    }
}
