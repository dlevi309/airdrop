TARGET := airdrop

SRC    := src/main.m
CFLAGS := -Wall -O3 -fobjc-arc
LDLIBS := -F /System/Library/PrivateFrameworks/ -framework Sharing

SIGN   := ldid -Sent.xml
STRIP  := strip -rSx -no_code_signature_warning

.PHONY: all clean

all: $(TARGET)

$(TARGET): $(SRC)
	$(CC) $(LDFLAGS) $^ $(CFLAGS) $(LDLIBS) -o $@
	$(STRIP) $(TARGET)
	$(SIGN) $(TARGET)

clean:
	$(RM) $(TARGET)
