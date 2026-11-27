# convert is a specification; its tests run against each implementation.
#
#   make test    the shared suite against convert-cpp and convert-rust
#   make bench   readers and writers of both, see bench/run.sh

.PHONY: test bench clean

test:
	$(MAKE) -C ../convert-cpp
	$(MAKE) -C ../convert-rust

bench:
	bash bench/run.sh

clean:
	rm -rf bench/work bench/convert-bench-* bench/*-build
	$(MAKE) -C ../convert-cpp clean
	$(MAKE) -C ../convert-rust clean
