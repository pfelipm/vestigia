# =====================================================================
#  VESTIGIA :: sintetizador  (x86-64, SSE2 + x87 para trascendentes)
#  Cada nota se sintetiza y se suma a un bus de 4 canales por muestra
#  [seco L, seco R, envio L, envio R]; despues, reverb FDN8 y limitador.
# =====================================================================
.intel_syntax noprefix
.global synth_render, audio_done, outbuf
.set SR, 48000
.set SECS, 258
.set NS, SR*SECS
.set BLK, 32

.macro PS name, v
.balign 16
\name: .float \v,\v,\v,\v
.endm
.section .rodata
PS c1,   1.0
PS c2,   2.0
PS c3,   3.0
PS khalf,0.5
PS c8,   8.0
PS c16,  16.0
PS kp225,0.225
PS c27,  27.0
PS c9,   9.0
PS kquart,0.25
PS kdamp,0.62
PS kdamp1,0.38
PS kfb,  0.915
PS kap,  0.62
PS kclip,3.0
PS kwet, 0.42
PS kmast,0.62
.balign 16
kabs:  .long 0x7fffffff,0x7fffffff,0x7fffffff,0x7fffffff
kone:  .long 0x3f800000,0x3f800000,0x3f800000,0x3f800000
kgl:   .float 0.55,0.15,0.40,0.24       # reparto estereo de las 4 sierras
kgr:   .float 0.15,0.55,0.24,0.40
kdet:  .float 1.0,-1.0,0.43,-0.61
kph:   .float 0.13,0.57,0.81,0.29
ksgl:  .float 0.5,-0.5,0.5,-0.5, 0.5,-0.5,0.5,-0.5
ksgr:  .float 0.5,0.5,-0.5,-0.5, 0.5,0.5,-0.5,-0.5
kfs:   .float 48000.0
kinv:  .float 0.0000208333333
kpifs: .float 0.0000654498469           # pi/fs
k2pi:  .float 6.28318531
c69:   .float 69.0
c12:   .float 0.0833333333
c440:  .float 440.0
kvel:  .float 0.01
ktick: .long 6000                        # 1/8 s
kblk:  .float 0.03125
kfmax: .float 17000.0
kfmin: .float 18.0
kpan:  .float 0.017
kgk:   .float 0.5
fdnd:  .long 2287,2683,3079,3461,3877,4259,4673,5087
apd:   .long 229,541,887,1361

.bss
.balign 64
fil:    .skip 3*128         # por filtro: ic1 ic2 a1 a2 a3 gLP gBP
g4:     .skip 16
voi:    .skip 128
ks:     .skip 4096*4
fdn:    .skip 8*4*8192
apb:    .skip 4*2048*16
pre:    .skip 2048*16
.balign 4096
bus:    .skip NS*16+4096
outbuf: .skip NS*8+4096
audio_done: .skip 8

# variables de la voz
.set vF,0        # frecuencia base
.set vV,4        # volumen
.set vT,8        # tiempo local (s)
.set vD,12       # duracion (s)
.set vS,16       # semilla
.set vE,20       # envolvente actual
.set vN,24       # n. de filtros
.set vX,28
.set vP,32       # fase seno
.set vQ,36       # fase moduladora
.set vFM,40
.set vI,44       # incremento seno
.set vJ,48
.set vPan,52

.text
# --- auxiliares x87: argumento y resultado en xmm0 (solo tocan xmm0) ---
fsinx:  movss [rsp-8],xmm0
        fld dword ptr [rsp-8]
        fsin
        fstp dword ptr [rsp-8]
        movss xmm0,[rsp-8]
        ret
ftanx:  movss [rsp-8],xmm0
        fld dword ptr [rsp-8]
        fptan
        fstp st(0)
        fstp dword ptr [rsp-8]
        movss xmm0,[rsp-8]
        ret
fexp2x: movss [rsp-8],xmm0
        fld dword ptr [rsp-8]
        fld st(0)
        frndint
        fsub st(1),st(0)
        fxch st(1)
        f2xm1
        fld1
        faddp st(1),st(0)
        fscale
        fstp st(1)
        fstp dword ptr [rsp-8]
        movss xmm0,[rsp-8]
        ret

# seno rapido: \x en ciclos [0,1) -> sin(2pi x) ; usa \a \b
.macro FSIN x,a,b
        subss \x,[rip+khalf]
        movss \a,\x
        andps \a,[rip+kabs]
        mulss \a,[rip+c16]
        movss \b,[rip+c8]
        subss \b,\a
        mulss \x,\b                      # 8x-16x|x|  (signo invertido)
        movss \a,\x
        andps \a,[rip+kabs]
        mulss \a,\x
        subss \a,\x
        mulss \a,[rip+kp225]
        addss \x,\a
        xorps \a,\a
        subss \a,\x
        movss \x,\a
.endm

# =====================================================================
# synth_render(void*) : hilo de sintesis de toda la banda sonora
# =====================================================================
synth_render:
        push rbx
        push rbp
        push r12
        push r13
        push r14
        push r15
        sub rsp,24
        stmxcsr [rsp]
        or dword ptr [rsp],0x8040        # FTZ + DAZ
        ldmxcsr [rsp]
        lea r12,[rip+score]
        lea rbp,[rip+voi]
        mov r15d,0x1234567
1:      lea rax,[rip+score_end]
        cmp r12,rax
        jae 9f
        # --- evento: u16 tick, u8 instr, u8 nota, u8 dur, u8 vol ---
        movzx eax,word ptr [r12]
        imul eax,[rip+ktick]
        mov r13d,eax                     # muestra inicial
        shl r13,4
        lea rax,[rip+bus]
        add r13,rax
        movzx eax,byte ptr [r12+2]
        imul eax,eax,37*4
        lea rbx,[rip+instr]
        add rbx,rax
        movzx eax,byte ptr [r12+3]
        cvtsi2ss xmm0,eax
        subss xmm0,[rip+c69]
        mulss xmm0,[rip+c12]
        call fexp2x
        mulss xmm0,[rip+c440]
        movss [rbp+vF],xmm0
        movzx eax,byte ptr [r12+4]
        cvtsi2ss xmm0,eax
        mulss xmm0,[rip+khalf]
        mulss xmm0,[rip+kquart]
        movss [rbp+vD],xmm0
        movzx eax,byte ptr [r12+5]
        cvtsi2ss xmm0,eax
        mulss xmm0,[rip+kvel]
        movss [rbp+vV],xmm0
        add r12,6
        imul r15d,r15d,1664525
        add r15d,1013904223
        # panorama segun la nota: agudos a la derecha, graves a la izquierda
        movss xmm0,[rbx+21*4]
        movss xmm1,[rbp+vF]
        cvttss2si eax,xmm1
        and eax,31
        sub eax,16
        cvtsi2ss xmm1,eax
        mulss xmm1,[rip+kpan]
        addss xmm0,xmm1
        movss [rbp+vPan],xmm0
        # ganancias [secoL secoR envL envR]
        movss xmm1,[rip+khalf]
        subss xmm1,xmm0                  # L
        addss xmm0,[rip+khalf]           # R
        unpcklps xmm1,xmm0
        movlhps xmm1,xmm1
        movss xmm2,[rbx+19*4]
        movss xmm3,[rbx+20*4]
        shufps xmm2,xmm2,0
        shufps xmm3,xmm3,0
        movlhps xmm2,xmm3
        mulps xmm1,xmm2
        movss xmm2,[rbp+vV]
        shufps xmm2,xmm2,0
        mulps xmm1,xmm2
        movaps [rip+g4],xmm1
        cmp dword ptr [rbx],0
        jne pluck
        call voice
        jmp 1b
pluck:  call karplus
        jmp 1b
9:      call master
        mov dword ptr [rip+audio_done],1
        xor eax,eax
        add rsp,24
        pop r15
        pop r14
        pop r13
        pop r12
        pop rbp
        pop rbx
        ret

# ---------------------------------------------------------------------
# cuerda pulsada (Karplus-Strong con lectura fraccionaria)
# ---------------------------------------------------------------------
karplus:
        movss xmm0,[rip+kfs]
        divss xmm0,[rbp+vF]
        subss xmm0,[rip+khalf]
        cvttss2si r8d,xmm0               # N
        cvtsi2ss xmm1,r8d
        subss xmm0,xmm1                  # fraccion
        movss xmm7,xmm0
        lea rdi,[rip+ks]
        # excitacion: ruido suavizado (pua blanda)
        xor ecx,ecx
        xorps xmm2,xmm2
        xorps xmm6,xmm6
2:      mov eax,r15d
        imul r15d,r15d,1664525
        add r15d,1013904223
        sar eax,8
        cvtsi2ss xmm1,eax
        mulss xmm1,[rbx+22*4]            # escala
        subss xmm1,xmm2
        mulss xmm1,[rbx+23*4]            # brillo
        addss xmm2,xmm1
        movss [rdi+rcx*4],xmm2
        inc ecx
        cmp ecx,r8d
        jbe 2b
        lea r9d,[r8+1]                   # longitud del bucle
        movss xmm5,[rbx+24*4]            # realimentacion
        movss xmm8,[rip+khalf]
        # duracion sonora: 4 s
        mov edx,SR*4
        cvtsi2ss xmm9,edx
        movss xmm10,[rip+c1]
        divss xmm10,xmm9                 # rampa final
        movss xmm11,[rip+c1]
        movaps xmm12,[rip+g4]
        xor ecx,ecx
        xorps xmm13,xmm13
3:      lea eax,[rcx+1]
        cmp eax,r9d
        jb 4f
        xor eax,eax
4:      movss xmm0,[rdi+rcx*4]
        movss xmm1,[rdi+rax*4]
        movss xmm2,xmm1
        subss xmm2,xmm0
        mulss xmm2,xmm7
        addss xmm2,xmm0                  # x[n-N-frac]
        movss xmm3,xmm2
        addss xmm3,xmm6
        mulss xmm3,xmm8                  # media: amortigua agudos
        movss xmm6,xmm2
        mulss xmm3,xmm5
        movss [rdi+rcx*4],xmm3
        mov ecx,eax
        # quita la continua y aplica ganancia
        movss xmm4,xmm3
        subss xmm4,xmm13
        mulss xmm4,[rip+kdc]
        addss xmm13,xmm4
        subss xmm3,xmm13
        mulss xmm3,xmm11
        subss xmm11,xmm10
        shufps xmm3,xmm3,0
        mulps xmm3,xmm12
        addps xmm3,[r13]
        movaps [r13],xmm3
        add r13,16
        dec edx
        jnz 3b
        ret

# ---------------------------------------------------------------------
# voz sustractiva/FM universal
# ---------------------------------------------------------------------
voice:
        sub rsp,8
        xorps xmm0,xmm0
        movss [rbp+vT],xmm0
        movss [rbp+vE],xmm0
        movss [rbp+vP],xmm0
        movss [rbp+vQ],xmm0
        lea rdi,[rip+fil]
        mov ecx,3*16
        xor eax,eax
        rep stosq
        mov eax,r15d
        and eax,1023
        cvtsi2ss xmm0,eax
        movss [rbp+vS],xmm0
        # semillas de ruido
        movd xmm11,r15d
        pshufd xmm11,xmm11,0
        pxor xmm11,[rip+kph]
        movaps xmm15,[rip+kph]
        movss xmm0,[rbp+vS]
        mulss xmm0,[rip+kpan]
        cvttss2si eax,xmm0
        cvtsi2ss xmm1,eax
        subss xmm0,xmm1
        shufps xmm0,xmm0,0
        addps xmm15,xmm0
        # n. de filtros activos
        xor ecx,ecx
        cmp dword ptr [rbx+22*4],0
        je 1f
        inc ecx
        cmp dword ptr [rbx+27*4],0
        je 1f
        inc ecx
        cmp dword ptr [rbx+32*4],0
        je 1f
        inc ecx
1:      mov [rbp+vN],ecx

vblock: # ======= tasa de control: cada 32 muestras =======
        # --- tono: vibrato que entra poco a poco + envolvente de tono ---
        movss xmm0,[rbp+vT]
        mulss xmm0,[rbx+10*4]
        mulss xmm0,[rip+k2pi]
        addss xmm0,[rbp+vS]
        call fsinx
        movss xmm1,[rbp+vT]
        mulss xmm1,[rip+c2]
        minss xmm1,[rip+c1]
        mulss xmm0,xmm1
        mulss xmm0,[rbx+9*4]
        addss xmm0,[rip+c1]
        movss xmm8,xmm0
        movss xmm0,[rbp+vT]
        mulss xmm0,[rbx+12*4]
        xorps xmm1,xmm1
        subss xmm1,xmm0
        movss xmm0,xmm1
        call fexp2x
        mulss xmm0,[rbx+11*4]
        addss xmm0,xmm8
        mulss xmm0,[rbp+vF]
        movss xmm8,xmm0                  # f instantanea
        mulss xmm0,[rip+kinv]
        movss [rbp+vI],xmm0
        movss xmm1,xmm0
        mulss xmm1,[rbx+14*4]
        movss [rbp+vJ],xmm1
        shufps xmm0,xmm0,0
        movss xmm1,[rbx+4*4]
        shufps xmm1,xmm1,0
        mulps xmm1,[rip+kdet]
        addps xmm1,[rip+c1]
        mulps xmm0,xmm1
        movaps xmm14,xmm0                # incrementos de las 4 sierras
        # --- modulacion del corte: lfo doble + envolvente ---
        movss xmm0,[rbp+vT]
        mulss xmm0,[rbx+16*4]
        addss xmm0,[rbp+vS]
        call fsinx
        movss xmm9,xmm0
        movss xmm0,[rbp+vT]
        mulss xmm0,[rbx+16*4]
        mulss xmm0,[rip+kdamp1]
        subss xmm0,[rbp+vS]
        call fsinx
        addss xmm9,xmm0
        mulss xmm9,[rbx+15*4]
        addss xmm9,[rip+c1]
        movss xmm0,[rbp+vT]
        mulss xmm0,[rbx+18*4]
        xorps xmm1,xmm1
        subss xmm1,xmm0
        movss xmm0,xmm1
        call fexp2x
        mulss xmm0,[rbx+17*4]
        addss xmm9,xmm0                  # multiplicador
        # --- coeficientes SVF (Zavalishin) ---
        mov ecx,[rbp+vN]
        lea rsi,[rbx+22*4]
        lea rdi,[rip+fil]
        test ecx,ecx
        jz 3f
2:      movss xmm0,[rsi+4]
        mulss xmm0,xmm8
        addss xmm0,[rsi]
        mulss xmm0,xmm9
        minss xmm0,[rip+kfmax]
        maxss xmm0,[rip+kfmin]
        mulss xmm0,[rip+kpifs]
        call ftanx                       # g
        movss xmm1,[rsi+8]               # k
        movss xmm2,xmm0
        addss xmm2,xmm1
        mulss xmm2,xmm0
        addss xmm2,[rip+c1]
        movss xmm3,[rip+c1]
        divss xmm3,xmm2                  # a1
        movss xmm4,xmm3
        mulss xmm4,xmm0                  # a2
        mulss xmm0,xmm4                  # a3
        shufps xmm3,xmm3,0
        shufps xmm4,xmm4,0
        shufps xmm0,xmm0,0
        movaps [rdi+32],xmm3
        movaps [rdi+48],xmm4
        movaps [rdi+64],xmm0
        movss xmm0,[rsi+12]
        shufps xmm0,xmm0,0
        movaps [rdi+80],xmm0
        mulss xmm1,[rsi+16]
        shufps xmm1,xmm1,0
        movaps [rdi+96],xmm1
        add rsi,20
        sub rdi,-128
        dec ecx
        jnz 2b
3:      # --- envolvente al final del bloque ---
        movss xmm7,[rbp+vT]
        addss xmm7,[rip+kbt]
        movss [rbp+vT],xmm7
        movss xmm0,xmm7
        divss xmm0,[rbx+5*4]
        comiss xmm0,[rip+c1]
        jb 4f
        movss xmm0,[rbx+5*4]
        subss xmm0,xmm7
        mulss xmm0,[rbx+6*4]
        call fexp2x
        movss xmm1,[rip+c1]
        subss xmm1,[rbx+7*4]
        mulss xmm0,xmm1
        addss xmm0,[rbx+7*4]
4:      movss xmm1,xmm7
        subss xmm1,[rbp+vD]
        xorps xmm2,xmm2
        comiss xmm1,xmm2
        jbe 5f
        divss xmm1,[rbx+8*4]
        movss xmm3,[rip+c1]
        subss xmm3,xmm1
        comiss xmm3,xmm2
        jbe vend
        mulss xmm3,xmm3
        mulss xmm0,xmm3
5:      movss xmm10,[rbp+vE]
        movss [rbp+vE],xmm0
        subss xmm0,xmm10
        mulss xmm0,[rip+kblk]
        movss xmm9,xmm0
        shufps xmm10,xmm10,0
        shufps xmm9,xmm9,0
        lea rax,[rip+bus+NS*16-BLK*16]
        cmp r13,rax
        jae vend
        mov edx,BLK

vsamp:  # ======= tasa de audio =======
        xorps xmm0,xmm0
        cmp dword ptr [rbx+4],0
        je 1f
        # 4 sierras con polyBLEP
        addps xmm15,xmm14
        movaps xmm1,xmm15
        cmpnltps xmm1,[rip+c1]
        andps xmm1,[rip+c1]
        subps xmm15,xmm1
        movaps xmm0,xmm15
        addps xmm0,xmm0
        subps xmm0,[rip+c1]
        movaps xmm1,xmm15
        divps xmm1,xmm14                 # t/dt
        movaps xmm2,xmm1
        cmpltps xmm2,[rip+c1]
        movaps xmm3,xmm1
        mulps xmm3,xmm1
        addps xmm1,xmm1
        subps xmm1,xmm3
        subps xmm1,[rip+c1]
        andps xmm1,xmm2
        subps xmm0,xmm1
        movaps xmm1,xmm15
        subps xmm1,[rip+c1]
        divps xmm1,xmm14                 # (t-1)/dt
        addps xmm1,[rip+c1]
        xorps xmm2,xmm2
        cmpltps xmm2,xmm1
        mulps xmm1,xmm1
        andps xmm1,xmm2
        subps xmm0,xmm1
        movaps xmm1,xmm0
        mulps xmm0,[rip+kgl]
        mulps xmm1,[rip+kgr]
        movaps xmm2,xmm0
        unpcklps xmm0,xmm1
        unpckhps xmm2,xmm1
        addps xmm0,xmm2
        movhlps xmm2,xmm0
        addps xmm0,xmm2                  # [L R . .]
        movss xmm1,[rbx+4]
        shufps xmm1,xmm1,0
        mulps xmm0,xmm1
1:      cmp dword ptr [rbx+8],0
        je 2f
        # seno con FM
        movss xmm1,[rbp+vQ]
        addss xmm1,[rbp+vJ]
        cvttss2si eax,xmm1
        cvtsi2ss xmm2,eax
        subss xmm1,xmm2
        movss [rbp+vQ],xmm1
        FSIN xmm1,xmm2,xmm3
        mulss xmm1,[rbx+13*4]
        mulss xmm1,xmm10                 # el indice sigue a la envolvente
        movss xmm4,[rbp+vP]
        addss xmm4,[rbp+vI]
        cvttss2si eax,xmm4
        cvtsi2ss xmm2,eax
        subss xmm4,xmm2
        movss [rbp+vP],xmm4
        addss xmm4,xmm1
        addss xmm4,[rip+c8]
        cvttss2si eax,xmm4
        cvtsi2ss xmm2,eax
        subss xmm4,xmm2
        FSIN xmm4,xmm2,xmm3
        mulss xmm4,[rbx+8]
        shufps xmm4,xmm4,0
        addps xmm0,xmm4
2:      cmp dword ptr [rbx+12],0
        je 3f
        movdqa xmm1,xmm11
        pslld xmm1,13
        pxor xmm11,xmm1
        movdqa xmm1,xmm11
        psrld xmm1,17
        pxor xmm11,xmm1
        movdqa xmm1,xmm11
        pslld xmm1,5
        pxor xmm11,xmm1
        movdqa xmm1,xmm11
        psrld xmm1,9
        por xmm1,[rip+kone]
        subps xmm1,[rip+c1]
        subps xmm1,[rip+khalf]
        movss xmm2,[rbx+12]
        shufps xmm2,xmm2,0
        mulps xmm1,xmm2
        addps xmm0,xmm1
3:      # banco de filtros en paralelo
        mov ecx,[rbp+vN]
        test ecx,ecx
        jz 5f
        lea rdi,[rip+fil]
        movaps xmm7,xmm0
        xorps xmm0,xmm0
4:      movaps xmm1,[rdi]                # ic1
        movaps xmm2,[rdi+16]             # ic2
        movaps xmm3,xmm7
        subps xmm3,xmm2                  # v3
        movaps xmm4,[rdi+32]
        mulps xmm4,xmm1
        movaps xmm5,[rdi+48]
        movaps xmm6,xmm5
        mulps xmm5,xmm3
        addps xmm4,xmm5                  # v1
        mulps xmm6,xmm1
        mulps xmm3,[rdi+64]
        addps xmm6,xmm3
        addps xmm6,xmm2                  # v2
        movaps xmm3,xmm4
        addps xmm3,xmm3
        subps xmm3,xmm1
        movaps [rdi],xmm3
        movaps xmm3,xmm6
        addps xmm3,xmm3
        subps xmm3,xmm2
        movaps [rdi+16],xmm3
        mulps xmm6,[rdi+80]
        mulps xmm4,[rdi+96]
        addps xmm0,xmm6
        addps xmm0,xmm4
        sub rdi,-128
        dec ecx
        jnz 4b
5:      movlhps xmm0,xmm0
        mulps xmm0,xmm10
        addps xmm10,xmm9
        mulps xmm0,[rip+g4]
        addps xmm0,[r13]
        movaps [r13],xmm0
        add r13,16
        dec edx
        jnz vsamp
        jmp vblock
vend:   add rsp,8
        ret

# ---------------------------------------------------------------------
# mezcla final: predelay, 4 difusores, FDN de 8 lineas (Householder)
# ---------------------------------------------------------------------
master:
        lea rsi,[rip+bus]
        lea rdi,[rip+outbuf]
        lea r8,[rip+fdn]
        lea r9,[rip+apb]
        lea r10,[rip+pre]
        xor ecx,ecx
        xorps xmm14,xmm14                # estado amortiguacion 0-3
        xorps xmm15,xmm15                #                      4-7
        xorps xmm13,xmm13                # paso alto de la mezcla
mloop:  movaps xmm0,[rsi]
        movaps xmm12,xmm0                # seco en la mitad baja
        movhlps xmm0,xmm0                # envio L R
        mov eax,ecx
        and eax,2047
        shl eax,4
        movaps xmm1,[r10+rax]
        movaps [r10+rax],xmm0
        movaps xmm0,xmm1
        # difusores paso-todo
        lea r11,[rip+apd]
        mov rbx,r9
        mov edx,4
1:      mov eax,ecx
        sub eax,[r11]
        and eax,2047
        shl eax,4
        movaps xmm2,[rbx+rax]            # d
        movaps xmm3,xmm2
        mulps xmm3,[rip+kap]
        subps xmm0,xmm3                  # v = x - g d
        mov eax,ecx
        and eax,2047
        shl eax,4
        movaps [rbx+rax],xmm0
        mulps xmm0,[rip+kap]
        addps xmm0,xmm2
        add rbx,2048*16
        add r11,4
        dec edx
        jnz 1b
        # lecturas de las 8 lineas
        lea r11,[rip+fdnd]
        xor edx,edx
2:      mov eax,ecx
        sub eax,[r11+rdx*4]
        and eax,8191
        shl eax,5
        add rax,r8
        movss xmm3,[rax+rdx*4]
        movss [rsp+rdx*4-40],xmm3
        inc edx
        cmp edx,8
        jb 2b
        movups xmm4,[rsp-40]
        movups xmm5,[rsp-24]
        # absorcion de agudos
        subps xmm4,xmm14
        mulps xmm4,[rip+kdamp]
        addps xmm14,xmm4
        subps xmm5,xmm15
        mulps xmm5,[rip+kdamp]
        addps xmm15,xmm5
        # salida
        movaps xmm6,xmm14
        mulps xmm6,[rip+ksgl]
        movaps xmm7,xmm15
        mulps xmm7,[rip+ksgl]
        addps xmm6,xmm7
        movaps xmm8,xmm14
        mulps xmm8,[rip+ksgr]
        movaps xmm7,xmm15
        mulps xmm7,[rip+ksgr]
        addps xmm8,xmm7
        movaps xmm7,xmm6
        unpcklps xmm6,xmm8
        unpckhps xmm7,xmm8
        addps xmm6,xmm7
        movhlps xmm7,xmm6
        addps xmm6,xmm7                  # reverb L R
        # matriz de Householder: x - (2/8) suma
        movaps xmm1,xmm14
        addps xmm1,xmm15
        movhlps xmm2,xmm1
        addps xmm1,xmm2
        movaps xmm2,xmm1
        shufps xmm2,xmm2,1
        addss xmm1,xmm2
        shufps xmm1,xmm1,0
        mulps xmm1,[rip+kquart]
        movaps xmm4,xmm14
        subps xmm4,xmm1
        mulps xmm4,[rip+kfb]
        movaps xmm5,xmm15
        subps xmm5,xmm1
        mulps xmm5,[rip+kfb]
        unpcklps xmm0,xmm0               # L L R R
        addps xmm4,xmm0
        shufps xmm0,xmm0,0x4e
        subps xmm5,xmm0
        mov eax,ecx
        and eax,8191
        shl eax,5
        movaps [r8+rax],xmm4
        movaps [r8+rax+16],xmm5
        # mezcla, continua fuera y saturacion suave x(27+x2)/(27+9x2)
        mulps xmm6,[rip+kwet]
        addps xmm6,xmm12
        movaps xmm1,xmm6
        subps xmm1,xmm13
        mulps xmm1,[rip+kdc]
        addps xmm13,xmm1
        subps xmm6,xmm13
        mulps xmm6,[rip+kmast]
        minps xmm6,[rip+kclip]
        maxps xmm6,[rip+kclipn]
        movaps xmm1,xmm6
        mulps xmm1,xmm1
        movaps xmm2,xmm1
        mulps xmm2,[rip+c9]
        addps xmm2,[rip+c27]
        addps xmm1,[rip+c27]
        mulps xmm6,xmm1
        divps xmm6,xmm2
        movlps [rdi],xmm6
        add rdi,8
        add rsi,16
        inc ecx
        cmp ecx,NS
        jb mloop
        ret

.section .rodata
PS kclipn,-3.0
PS kdc,   0.0018
kbt:   .float 0.000666666667
.include "src/score.s"
.section .note.GNU-stack,"",@progbits
