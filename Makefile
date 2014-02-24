# Main directories
BINDIR = bin
INPDIR = inp
OBJDIR = obj
OUTDIR = out
SRCDIR = src

# Directories to create if not already existant
MKDIR := $(BINDIR) $(INPDIR) $(OBJDIR) $(OUTDIR)

# Binary file
BIN := $(BINDIR)/divast-tvd-gpu

# C++ source files
CPP_SRC := $(wildcard $(SRCDIR)/*.cpp)
CPP_OBJ := $(patsubst %.cpp,%.o,$(subst $(SRCDIR),$(OBJDIR),$(CPP_SRC)))

# Dependency file
DEP = .depend

# NOTES
# Use -fopenmp with g++ to link code containing OpenMP
# Use -lrt to be able to use clock_gettime

# Compiler options
CXXFLAGS = -c -O3

# Linker options
#LDFLAGS = -fopenmp
#LDLIBS = -lrt

# Non-file targets
.PHONY: all clean

# Default target
all: $(MKDIR) $(BIN)

# Create directories
$(MKDIR):
	mkdir -p $@

# Create binary
$(BIN): $(CPP_OBJ)
	@$(RM) $(BIN)
	$(CXX) $(LDFLAGS) $^ $(LDPATHS) $(LDLIBS) -o $@
	@echo "\n**** Compiled on: "`date`" ****"

# Determine dependices
$(DEP): $(CPP_SRC)
	@$(CXX) -xc++ $(CXXFLAGS) -MM $^ >> $(DEP)
	@sed -i 's|.*:|$(OBJDIR)/&|' $(DEP)

-include $(DEP)

# Compile C++
$(OBJDIR)/%.o: $(SRCDIR)/%.cpp
	$(CXX) $(CXXFLAGS) $< -o $@

# Clean project
clean:
	$(RM) $(BIN)
	$(RM) $(DEP)
	$(RM) $(CPP_OBJ)
