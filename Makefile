# Makefile - convenience wrapper around build.sh and the test harness.
#
#   make        build kgb.gb
#   make test   build and run the PyBoy check harness
#   make clean  remove build artifacts

.PHONY: all test clean

all: kgb.gb

kgb.gb: $(wildcard src/*.asm) $(wildcard src/*.inc) build.sh
	./build.sh

test: kgb.gb
	python3 test/check.py

clean:
	rm -rf build kgb.gb kgb.sym
