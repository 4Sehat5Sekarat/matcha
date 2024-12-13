SHELL := /bin/sh

SRCDIR := src
OBJDIR := obj
GENDIR := generated

CC ?= gcc
PKGCONFIG ?= pkg-config

# Generate compiler flags
CFLAGS := -Wall -Wextra -Werror -std=c11 -pedantic
CFLAGS += -pipe -O2
CFLAGS += -MMD -MP
CFLAGS += $(shell $(PKGCONFIG) --cflags wayland-client)

ifeq ($(shell $(CC) --version | grep -q gcc && echo yes),yes)
	GCC_VERSION := $(shell $(CC) -dumpversion | cut -d. -f1)
	CFLAGS += $(intcmp $(GCC_VERSION),13,,-fanalyzer)
endif

LIBS := $(shell $(PKGCONFIG) --libs wayland-client)

WL_PROTOCOLS := $(shell $(PKGCONFIG) --variable=pkgdatadir wayland-protocols)
SCANNER := wayland-scanner
SCANNER_FLAGS := private-code
PROTOCOL := $(WL_PROTOCOLS)/unstable/idle-inhibit/idle-inhibit-unstable-v1.xml

PROTOCOL_SRC := $(GENDIR)/idle-inhibit-unstable-v1.c
PROTOCOL_HDR := $(GENDIR)/idle-inhibit-unstable-v1.h

SRCS := $(wildcard $(SRCDIR)/*.c) $(PROTOCOL_SRC)
OBJS := $(SRCS:$(SRCDIR)/%.c=$(OBJDIR)/%.o)
OBJS := $(OBJS:$(GENDIR)/%.c=$(OBJDIR)/%.o)
DEPS := $(OBJS:.o=.d)

TARGET := matcha

.PHONY: all clean install uninstall debug-build
.NOTPARALLEL: clean

all: $(TARGET)

debug-build:
	$(MAKE) --debug=why all

# Create necessary directories
$(OBJDIR) $(GENDIR):
	@mkdir -p $@

# Generate protocol source
$(PROTOCOL_SRC) $(PROTOCOL_HDR) &: $(PROTOCOL) | $(GENDIR)
	$(SCANNER) private-code $< $(PROTOCOL_SRC)
	$(SCANNER) client-header $< $(PROTOCOL_HDR)

$(OBJDIR)/%.o: $(SRCDIR)/%.c $(PROTOCOL_HDR) | $(OBJDIR)
	$(CC) $(CFLAGS) -I$(GENDIR) -c $< -o $@

$(OBJDIR)/idle-inhibit-unstable-v1.o: $(PROTOCOL_SRC) | $(OBJDIR)
	$(CC) $(CFLAGS) -I$(GENDIR) -c $< -o $@

$(TARGET): $(OBJS)
	$(CC) $(OBJS) $(LIBS) -o $@

-include $(DEPS)

clean:
	rm -rf $(OBJDIR) $(GENDIR) $(TARGET)

install: $(TARGET)
	install -Dm755 $(TARGET) "$(DESTDIR)$(PREFIX)/bin/$(TARGET)"

uninstall:
	rm -f "$(DESTDIR)$(PREFIX)/bin/$(TARGET)"
