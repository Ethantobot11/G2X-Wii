# -----------------------------------------------------------------------------
# G2X-Wii - builds a Haxe project into a Wii .elf and .dol
#
#   make     -> build/Main.elf + build/Main.dol (via hxcpp wii toolchain)
#   make clean
#
# The .elf/.dol are produced by hxcpp (see build.hxml); elf2dol runs as the
# hxcpp postlink step. Load the .dol with your Wii loader or Dolphin.
# -----------------------------------------------------------------------------

HAXE      ?= haxe
HXML      ?= build.hxml
BUILD     ?= build
TARGET    ?= Main

ELF       := $(BUILD)/$(TARGET).elf
DOL       := $(BUILD)/$(TARGET).dol

.PHONY: all clean

all:
	$(HAXE) $(HXML)
	@echo built ... $(ELF)
	@echo built ... $(DOL)

clean:
	rm -rf $(BUILD)
