# =====================================================================
#  VESTIGIA :: motor   (Linux x86-64, sin libc: solo SDL3 + OpenGL 4.3)
#
#  Uso:  vestigia [w] [h|l] [segundo]
#        w ventana   h alta (1920)   l ligera (1120)   NNN empieza ahi
#  Teclas: Esc/Q salir   F pantalla completa   <- -> saltar 10 s
# =====================================================================
.intel_syntax noprefix
.global _start
.extern synth_render, audio_done, outbuf

.set GL_TEXTURE_2D,0x0DE1
.set GL_TEXTURE_3D,0x806F
.set GL_FRAMEBUFFER,0x8D40
.set FPS_END, 256

.macro SDL f
        call [rip+SDL_\f@GOTPCREL]
.endm
.macro GL f
        call [rip+p_\f]
.endm

.section .rodata
title:  .asciz "VESTIGIA"
.balign 4
fend:   .float 256.0
f0:     .float 0.0
f1:     .float 1.0
f10:    .float 10.0
fdt:    .float 0.1
fbar:   .float 0.08333333
fr:     .float 0.95
fg:     .float 0.62
fb:     .float 0.28
fdark:  .float 0.012
dns:    .double 1e-9
dms:    .double 1e9
# instante en que entra cada programa de escena
stab:   .float 28.0,58.0,90.0,114.0,160.0,194.0,222.0,9999.0
spec:   .long 0x8120, 2, 48000            # F32LE estereo 48 kHz
vsrc:   .asciz "#version 430\nvoid main(){gl_Position=vec4(gl_VertexID%2*4-1,gl_VertexID/2*4-1,0,1);}"
common: .incbin "build/common.glsl"
        .byte 0
scene:  .incbin "build/scene.glsl"
        .byte 0
taa:    .incbin "build/taa.glsl"
        .byte 0
post:   .incbin "build/post.glsl"
        .byte 0
.macro GLN f
  .ascii "gl\f\0"
.endm
.macro GLLIST m
  .irp f,CreateShader,ShaderSource,CompileShader,CreateProgram,AttachShader,LinkProgram,UseProgram,GenTextures,BindTexture,ActiveTexture,TexParameteri,TexStorage2D,TexImage3D,GenFramebuffers,BindFramebuffer,FramebufferTexture2D,GenVertexArrays,BindVertexArray,DrawArrays,Viewport,Uniform4f,Uniform2f,GenerateMipmap,ClearColor,Clear,Enable,Disable,Scissor
    \m \f
  .endr
.endm
glnames: GLLIST GLN
        .byte 0

.data
hdr:    .ascii "#version 430\n#define S "
hdrn:   .asciz "0\n"

.bss
.balign 16
.macro GLP f
p_\f:   .skip 8
.endm
glptrs: GLLIST GLP
win:    .skip 8
stream: .skip 8
srcs:   .skip 24
ev:     .skip 128
progs:  .skip 40                          # 0-7 escenas, 8 taa, 9 post
tex:    .skip 16                          # escena, historia A, historia B, ruido
fbo:    .skip 4
vao:    .skip 4
vsh:    .skip 4
winw:   .skip 4
winh:   .skip 4
rw:     .skip 4
rh:     .skip 4
vx:     .skip 16                          # rectangulo de salida (float)
frame:  .skip 4
flags:  .skip 4                           # bit0 ventana, bit1 h, bit2 l
start:  .skip 4
full:   .skip 4
.balign 8
t0:     .skip 8
tcur:   .skip 4
tprev:  .skip 4
.balign 16
noise:  .skip 64*64*64*2

.text
_start:
        xor ebp,ebp
        mov r12,[rsp]                     # argc
        lea r13,[rsp+8]                   # argv
        and rsp,-16
        # --- argumentos ---
args:   dec r12
        jle argend
        add r13,8
        mov rsi,[r13]
        movzx eax,byte ptr [rsi]
        cmp al,'w'
        jne 1f
        or dword ptr [rip+flags],1
1:      cmp al,'h'
        jne 1f
        or dword ptr [rip+flags],2
1:      cmp al,'l'
        jne 1f
        or dword ptr [rip+flags],4
1:      xor ecx,ecx
2:      movzx eax,byte ptr [rsi]
        inc rsi
        sub eax,'0'
        cmp eax,9
        ja 3f
        imul ecx,ecx,10
        add ecx,eax
        jmp 2b
3:      test ecx,ecx
        jz args
        cmp ecx,250
        ja args
        mov [rip+start],ecx
        jmp args
argend:
        # --- ventana y contexto ---
        mov edi,0x30
        SDL Init
        test al,al
        jz die
        # el sintetizador trabaja en su propio hilo mientras compila la GPU
        lea rdi,[rip+synth_render]
        lea rsi,[rip+title]
        xor edx,edx
        xor ecx,ecx
        xor r8d,r8d
        SDL CreateThreadRuntime
        .irp kv,1704,1803,2001
        mov edi,\kv/100
        mov esi,\kv%100
        SDL GL_SetAttribute
        .endr
        mov ecx,0x2003                    # HIGH_PIXEL_DENSITY|OPENGL|FULLSCREEN
        mov dword ptr [rip+full],1
        test dword ptr [rip+flags],1
        jz 1f
        mov ecx,0x2022
        mov dword ptr [rip+full],0
1:      lea rdi,[rip+title]
        mov esi,1440
        mov edx,600
        SDL CreateWindow
        test rax,rax
        jz die
        mov [rip+win],rax
        mov rdi,rax
        SDL GL_CreateContext
        test rax,rax
        jz die
        mov edi,1
        SDL GL_SetSwapInterval
        SDL HideCursor
        SDL DisableScreenSaver
        # --- punteros GL ---
        lea r12,[rip+glnames]
        lea r13,[rip+glptrs]
2:      mov rdi,r12
        SDL GL_GetProcAddress
        test rax,rax
        jz die
        mov [r13],rax
        add r13,8
3:      inc r12
        cmp byte ptr [r12-1],0
        jne 3b
        cmp byte ptr [r12],0
        jne 2b
        mov edi,1
        lea rsi,[rip+vao]
        GL GenVertexArrays
        mov edi,[rip+vao]
        GL BindVertexArray
        # --- textura de ruido 64^3 (xorshift32) ---
        lea rdi,[rip+noise]
        mov eax,0x1234567
        mov ecx,64*64*64
4:      mov edx,eax
        shl edx,13
        xor eax,edx
        mov edx,eax
        shr edx,17
        xor eax,edx
        mov edx,eax
        shl edx,5
        xor eax,edx
        mov edx,eax
        shr edx,16
        mov [rdi],dx
        add rdi,2
        dec ecx
        jnz 4b
        mov edi,1
        lea rsi,[rip+tex+12]
        GL GenTextures
        mov edi,GL_TEXTURE_3D
        mov esi,[rip+tex+12]
        GL BindTexture
        sub rsp,32
        mov edi,GL_TEXTURE_3D
        xor esi,esi
        mov edx,0x822A                    # R16
        mov ecx,64
        mov r8d,64
        mov r9d,64
        mov qword ptr [rsp],0             # borde
        mov qword ptr [rsp+8],0x1903      # RED
        mov qword ptr [rsp+16],0x1403     # UNSIGNED_SHORT
        lea rax,[rip+noise]
        mov [rsp+24],rax
        GL TexImage3D
        add rsp,32
        mov edi,GL_TEXTURE_3D
        mov esi,0x2801
        mov edx,0x2601
        GL TexParameteri
        # --- sombreadores ---
        mov edi,0x8B31
        GL CreateShader
        mov [rip+vsh],eax
        mov ebx,eax
        lea rax,[rip+vsrc]
        mov [rip+srcs],rax
        mov edi,ebx
        mov esi,1
        lea rdx,[rip+srcs]
        xor ecx,ecx
        GL ShaderSource
        mov edi,ebx
        GL CompileShader
        lea rax,[rip+hdr]
        mov [rip+srcs],rax
        lea rax,[rip+common]
        mov [rip+srcs+8],rax
        xor r12d,r12d
cprog:  call bar                          # brasa de carga
        mov eax,r12d
        and eax,7
        add al,'0'
        mov [rip+hdrn],al
        lea rax,[rip+scene]
        cmp r12d,8
        jb 1f
        lea rax,[rip+taa]
        je 1f
        lea rax,[rip+post]
1:      mov [rip+srcs+16],rax
        mov edi,0x8B30
        GL CreateShader
        mov ebx,eax
        mov edi,eax
        mov esi,3
        lea rdx,[rip+srcs]
        xor ecx,ecx
        GL ShaderSource
        mov edi,ebx
        GL CompileShader
        GL CreateProgram
        mov r14d,eax
        lea rcx,[rip+progs]
        mov [rcx+r12*4],eax
        mov edi,eax
        mov esi,[rip+vsh]
        GL AttachShader
        mov edi,r14d
        mov esi,ebx
        GL AttachShader
        mov edi,r14d
        GL LinkProgram
        inc r12d
        cmp r12d,10
        jb cprog
        mov edi,1
        lea rsi,[rip+fbo]
        GL GenFramebuffers
        # --- espera al sintetizador ---
1:      cmp dword ptr [rip+audio_done],0
        jne 2f
        call bar
        lea rdi,[rip+ev]
        SDL PollEvent
        jmp 1b
2:      # --- audio ---
        mov edi,-1
        lea rsi,[rip+spec]
        xor edx,edx
        xor ecx,ecx
        SDL OpenAudioDeviceStream
        mov [rip+stream],rax
        mov eax,[rip+start]
        cvtsi2ss xmm0,eax
        call seek
        mov rdi,[rip+stream]
        test rdi,rdi
        jz loop
        SDL ResumeAudioStreamDevice

# ================= bucle principal =================
loop:   lea rdi,[rip+ev]
        SDL PollEvent
        test al,al
        jz draw
        mov eax,[rip+ev]
        cmp eax,0x100
        je quit
        cmp eax,0x300
        jne loop
        mov eax,[rip+ev+28]
        cmp eax,0x1b
        je quit
        cmp eax,'q'
        je quit
        cmp eax,'f'
        jne 1f
        xor dword ptr [rip+full],1
        mov rdi,[rip+win]
        mov esi,[rip+full]
        SDL SetWindowFullscreen
        jmp loop
1:      movss xmm0,[rip+tcur]
        cmp eax,0x40000050
        jne 2f
        subss xmm0,[rip+f10]
        call seek
        jmp loop
2:      cmp eax,0x4000004f
        jne loop
        addss xmm0,[rip+f10]
        call seek
        jmp loop

draw:   call resize
        SDL GetTicksNS
        sub rax,[rip+t0]
        cvtsi2sd xmm0,rax
        mulsd xmm0,[rip+dns]
        cvtsd2ss xmm0,xmm0
        movss xmm1,[rip+tcur]
        movss [rip+tprev],xmm1
        movss [rip+tcur],xmm0
        comiss xmm0,[rip+fend]
        jae quit
        # programa de escena vigente
        xor ebx,ebx
        lea rcx,[rip+stab]
1:      comiss xmm0,[rcx+rbx*4]
        jb 2f
        inc ebx
        jmp 1b
2:      lea rcx,[rip+progs]
        mov ebx,[rcx+rbx*4]
        mov r12d,[rip+frame]
        and r12d,1
        lea r13,[rip+tex+4]
        mov edi,GL_FRAMEBUFFER
        mov esi,[rip+fbo]
        GL BindFramebuffer
        xor edi,edi
        xor esi,esi
        mov edx,[rip+rw]
        mov ecx,[rip+rh]
        GL Viewport
        # 1) escena -> color HDR + profundidad
        mov esi,[rip+tex]
        call target
        mov edi,ebx
        call pass
        # 2) acumulacion temporal
        mov edi,1
        mov esi,[rip+tex]
        call bind
        mov edi,2
        mov esi,[r13+r12*4]
        call bind
        xor r12d,1
        mov esi,[r13+r12*4]
        call target
        mov edi,[rip+progs+32]
        call pass
        # 3) piramide de mipmaps (bloom) y acabado
        mov edi,1
        mov esi,[r13+r12*4]
        call bind
        mov edi,GL_TEXTURE_2D
        GL GenerateMipmap
        mov edi,GL_FRAMEBUFFER
        xor esi,esi
        GL BindFramebuffer
        xor edi,edi
        xor esi,esi
        mov edx,[rip+winw]
        mov ecx,[rip+winh]
        GL Viewport
        mov edi,[rip+progs+36]
        GL UseProgram
        movss xmm0,[rip+vx]
        movss xmm1,[rip+vx+4]
        movss xmm2,[rip+vx+8]
        movss xmm3,[rip+vx+12]
        mov edi,2
        GL Uniform4f
        mov edi,[rip+progs+36]
        call pass
        mov rdi,[rip+win]
        SDL GL_SwapWindow
        inc dword ptr [rip+frame]
        jmp loop

quit:
die:    SDL Quit
        xor edi,edi
        mov eax,231                       # exit_group
        syscall

# ---------------- subrutinas ----------------
# pass(edi=programa): uniformes comunes y triangulo a pantalla completa
pass:   push rbx
        GL UseProgram
        movss xmm0,[rip+tcur]
        movaps xmm1,xmm0
        subss xmm1,[rip+tprev]
        maxss xmm1,[rip+f0]
        minss xmm1,[rip+fdt]
        cvtsi2ss xmm2,dword ptr [rip+frame]
        xorps xmm3,xmm3
        xor edi,edi
        GL Uniform4f
        cvtsi2ss xmm0,dword ptr [rip+rw]
        cvtsi2ss xmm1,dword ptr [rip+rh]
        mov edi,1
        GL Uniform2f
        mov edi,4
        xor esi,esi
        mov edx,3
        GL DrawArrays
        pop rbx
        ret
# target(esi=textura)
target: sub rsp,8
        mov ecx,esi
        mov edi,GL_FRAMEBUFFER
        mov esi,0x8CE0
        mov edx,GL_TEXTURE_2D
        xor r8d,r8d
        GL FramebufferTexture2D
        add rsp,8
        ret
# bind(edi=unidad, esi=textura)
bind:   push rsi
        add edi,0x84C0
        GL ActiveTexture
        pop rsi
        sub rsp,8
        mov edi,GL_TEXTURE_2D
        GL BindTexture
        add rsp,8
        ret

# seek(xmm0=segundo): recoloca reloj y audio
seek:   push rbx
        maxss xmm0,[rip+f0]
        movss [rip+tcur],xmm0
        cvtss2sd xmm0,xmm0
        mulsd xmm0,[rip+dms]
        cvttsd2si rbx,xmm0
        cmp qword ptr [rip+stream],0
        je 1f
        mov rdi,[rip+stream]
        SDL ClearAudioStream
        mov rax,rbx
        mov ecx,62500                     # ns -> 3 muestras cada 62500 ns
        xor edx,edx
        div rcx
        lea rax,[rax+rax*2]
        shl rax,3
        lea rsi,[rip+outbuf]
        add rsi,rax
        mov edx,48000*258*8
        sub edx,eax
        jle 1f
        mov rdi,[rip+stream]
        SDL PutAudioStreamData
1:      SDL GetTicksNS
        sub rax,rbx
        mov [rip+t0],rax
        pop rbx
        ret

# barra de carga: una brasa que crece en la oscuridad
bar:    push rbx
        mov rdi,[rip+win]
        lea rsi,[rip+winw]
        lea rdx,[rip+winh]
        SDL GetWindowSizeInPixels
        xor edi,edi
        xor esi,esi
        mov edx,[rip+winw]
        mov ecx,[rip+winh]
        GL Viewport
        xorps xmm0,xmm0
        xorps xmm1,xmm1
        xorps xmm2,xmm2
        xorps xmm3,xmm3
        GL ClearColor
        mov edi,0x4000
        GL Clear
        mov edi,0x0C11
        GL Enable
        mov eax,[rip+winw]
        xor edx,edx
        mov ecx,40
        div ecx
        mov ebx,eax
        lea ecx,[r12+1]
        imul ebx,ecx                      # ancho = (n+1)*w/40
        mov edi,[rip+winw]
        sub edi,ebx
        shr edi,1
        mov esi,[rip+winh]
        shr esi,1
        mov edx,ebx
        mov ecx,2
        GL Scissor
        movss xmm0,[rip+fr]
        movss xmm1,[rip+fg]
        movss xmm2,[rip+fb]
        movss xmm3,[rip+f1]
        GL ClearColor
        mov edi,0x4000
        GL Clear
        mov edi,0x0C11
        GL Disable
        mov rdi,[rip+win]
        SDL GL_SwapWindow
        pop rbx
        ret

# resize: si cambia la ventana recalcula encuadre 2.4:1 y rehace buffers
resize: push rbx
        push r12
        sub rsp,24
        mov rdi,[rip+win]
        lea rsi,[rsp]
        lea rdx,[rsp+4]
        SDL GetWindowSizeInPixels
        mov eax,[rsp]
        mov ecx,[rsp+4]
        cmp dword ptr [rip+rw],0
        je 1f
        cmp eax,[rip+winw]
        jne 1f
        cmp ecx,[rip+winh]
        je 9f
1:      mov [rip+winw],eax
        mov [rip+winh],ecx
        # w = min(W, H*12/5), h = w*5/12
        lea ebx,[rcx+rcx*2]
        shl ebx,2
        mov r8d,eax
        mov eax,ebx
        xor edx,edx
        mov r9d,5
        div r9d
        cmp eax,r8d
        cmova eax,r8d
        mov ebx,eax                       # ancho util
        lea eax,[rbx+rbx*4]
        xor edx,edx
        mov r9d,12
        div r9d
        mov r10d,eax                      # alto util
        mov eax,r8d
        sub eax,ebx
        shr eax,1
        cvtsi2ss xmm0,eax
        movss [rip+vx],xmm0
        mov eax,ecx
        sub eax,r10d
        shr eax,1
        cvtsi2ss xmm0,eax
        movss [rip+vx+4],xmm0
        cvtsi2ss xmm0,ebx
        movss [rip+vx+8],xmm0
        cvtsi2ss xmm0,r10d
        movss [rip+vx+12],xmm0
        # resolucion interna segun calidad
        mov eax,1440
        test dword ptr [rip+flags],2
        jz 2f
        mov eax,1920
2:      test dword ptr [rip+flags],4
        jz 3f
        mov eax,1120
3:      cmp ebx,eax
        cmova ebx,eax
        cmp ebx,240
        jae 4f
        mov ebx,240
4:      mov [rip+rw],ebx
        lea eax,[rbx+rbx*4]
        xor edx,edx
        div r9d
        mov [rip+rh],eax
        mov edi,3
        lea rsi,[rip+tex]
        GL GenTextures
        xor r12d,r12d
5:      mov edi,1
        lea rcx,[rip+tex]
        mov esi,[rcx+r12*4]
        call bind
        mov edi,GL_TEXTURE_2D
        mov esi,7
        mov edx,0x881A                    # RGBA16F
        test r12d,r12d
        jnz 6f
        mov esi,1
        mov edx,0x8814                    # RGBA32F
6:      mov ecx,[rip+rw]
        mov r8d,[rip+rh]
        GL TexStorage2D
        .irp p,0x2802,0x2803
        mov edi,GL_TEXTURE_2D
        mov esi,\p
        mov edx,0x812F
        GL TexParameteri
        .endr
        mov edi,GL_TEXTURE_2D
        mov esi,0x2801
        mov edx,0x2703
        test r12d,r12d
        jnz 7f
        mov edx,0x2601
7:      GL TexParameteri
        inc r12d
        cmp r12d,3
        jb 5b
        mov dword ptr [rip+frame],0
9:      add rsp,24
        pop r12
        pop rbx
        ret
.section .note.GNU-stack,"",@progbits
