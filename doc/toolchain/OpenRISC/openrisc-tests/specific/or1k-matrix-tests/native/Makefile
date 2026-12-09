CROSS_COMPILE?=or1k-elf-
TARGET?=or1ksim_or1k
CFLAGS=-Wall -O2 -g
AS = $(CROSS_COMPILE)as
CC = $(CROSS_COMPILE)gcc
LD = $(CROSS_COMPILE)gcc

CTESTS = $(shell cat $(TARGET).tests | grep \\.c)
STESTS = $(shell cat $(TARGET).tests | grep .S)
STARGETS = $(STESTS:%.S=$(BUILDDIR)/%)
CTARGETS = $(CTESTS:%.c=$(BUILDDIR)/%)

BUILDDIR=build

.PHONY: all all-asm all-c clean lib
all: lib all-asm all-c

all-asm: $(STARGETS)
all-c: $(CTARGETS)

lib:
	$(MAKE) --directory=$@

lib/libsupport.a: lib

$(BUILDDIR)/%: %.S lib/libsupport.a $(wildcard or1k/*.h) $(wildcard include/*.h)
	@mkdir -p $(dir $@)
	$(CC) -nostartfiles -Iinclude -Iinclude/$(TARGET) -Llib $< -lsupport -o $@

$(BUILDDIR)/%: %.c lib/libsupport.a
	@mkdir -p $(dir $@)
	$(CC) -Iinclude -Iinclude/$(TARGET) $(CFLAGS) -Llib $< -lsupport -o $@

clean:
	make CFLAGS="$(CFLAGS)" -C lib/ clean
	rm -rf $(BUILDDIR)
