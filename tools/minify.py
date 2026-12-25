#!/usr/bin/env python3
"""Minificador GLSL minimo: quita comentarios y espacios, respeta el preprocesador."""
import re, sys
src = open(sys.argv[1]).read()
src = re.sub(r'/\*.*?\*/', '', src, flags=re.S)
src = re.sub(r'//[^\n]*', '', src)
out, buf = [], []
def flush():
    if buf:
        s = re.sub(r'\s+', ' ', ' '.join(buf))
        s = re.sub(r'\s*([^\w\s])\s*', r'\1', s).strip()
        s = re.sub(r'(?<![\w.])0+(\.\d)', r'\1', s)          # 0.5 -> .5
        if s: out.append(s)
        buf.clear()
for line in src.split('\n'):
    if line.lstrip().startswith('#'):
        flush(); out.append(re.sub(r'\s+', ' ', line.strip()))
    elif line.strip():
        buf.append(line)
flush()
open(sys.argv[2], 'w').write('\n'.join(out) + '\n')
