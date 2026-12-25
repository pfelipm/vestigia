# VESTIGIA - solo hacen falta binutils, python3 y SDL3
GLSL := $(patsubst shaders/%,build/%,$(wildcard shaders/*.glsl))
vestigia: build/main.o build/synth.o
	ld -o $@ $^ -dynamic-linker /lib64/ld-linux-x86-64.so.2 -lSDL3 \
	   -s -z norelro -z noseparate-code --hash-style=gnu --build-id=none -O1 --as-needed
	@printf 'tamano: %s de 65536 bytes\n' $$(stat -c %s $@); test $$(stat -c %s $@) -le 65536
build/main.o: src/main.s $(GLSL)
	as $< -o $@
build/synth.o: src/synth.s src/score.s
	mkdir -p build; as $< -o $@
build/%.glsl: shaders/%.glsl tools/minify.py
	mkdir -p build; python3 tools/minify.py $< $@
clean:
	rm -rf build vestigia
.PHONY: clean
