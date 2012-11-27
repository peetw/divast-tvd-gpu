# Main directories
TOP = $(CURDIR)
BINDIR = $(TOP)/bin
INPDIR = $(TOP)/inp
OBJDIR = $(TOP)/obj
OUTDIR = $(TOP)/out
SRCDIR = $(TOP)/src
FORDIR = $(SRCDIR)/fortran
CPPDIR = $(SRCDIR)/c
CUDIR = $(SRCDIR)/cuda

# Directories to create if not already existant
MKDIR = $(BINDIR) $(INPDIR) $(OBJDIR) $(OUTDIR)

# Binary
BIN = $(BINDIR)/MacTVD_GPU

# FORTRAN object files
F_SRC = $(wildcard $(FORDIR)/*.f95)
F_OBJ = $(patsubst %.f95,%.o,$(subst $(FORDIR),$(OBJDIR),$(F_SRC)))

# CPP object files
CPP_SRC = $(wildcard $(CPPDIR)/*.cpp)
CPP_OBJ = $(patsubst %.cpp,%.o,$(subst $(CPPDIR),$(OBJDIR),$(CPP_SRC)))

# CUDA object files
CU_SRC = $(wildcard $(CUDIR)/*.cu)
CU_OBJ = $(patsubst %.cu,%.o,$(subst $(CUDIR),$(OBJDIR),$(CU_SRC)))

# Dependency file
DEP = .depend

# Compilers
FOR = gfortran
NVCC = /usr/local/cuda/bin/nvcc

# Compiler options
FORFLAGS = -c -O3
CXXFLAGS = -c -O3
NVCCFLAGS = -c -arch=sm_20 -O3 --use_fast_math -Xcompiler -fopenmp
#NVCCFLAGS = -c -arch=sm_20 -O3 --use_fast_math --ptxas-options=-v -Xcompiler -fopenmp

# Note: Be wary of --use-fast_math
# For example it implements powf(x,y) as exp2f(y*__log2f(x)) and therefore can't handle raising negative numbers to any power (returns nan)

# Libraries
CXXLIBS = -lcuda -lcudart -lgfortran -lrt
CXXLIBPATHS = -L/usr/local/cuda/lib
#CUDA_INC_PATH = /usr/local/cuda/include

# Header files
HEADER_F = $(FORDIR)/Header_F.h

# include -lrt to be able to use clock_gettime
# use -Xcompiler -fopenmp with nvcc to compile CUDA + OpenMP code
# use -fopenmp with g++ to link code containing OpenMP

# DEFAULT TARGET
all: $(MKDIR) $(BIN)

# CREATE DIRECTORIES
$(MKDIR):
	mkdir -p $@

# CREATE BINARY
$(BIN): $(F_OBJ) $(CPP_OBJ) $(CU_OBJ)
	@$(RM) $(BIN)
	$(CXX) -fopenmp $(CXXLIBPATHS) $(CXXLIBS) $(OBJDIR)/*.o -o $@
	@echo "\n**** Compiled on: "`date`" ****"

# DETERMINE DEPENDICES
$(DEP): $(CPP_SRC) $(CU_SRC)
	@$(RM) $(DEP)
	@$(CXX) -xc++ $(CXXFLAGS) -MM $^ >> $(DEP)
	@sed -i 's|.*:|$(OBJDIR)/&|' $(DEP)

-include $(DEP)

# COMPILE - FORTRAN
$(OBJDIR)/%.o: $(FORDIR)/%.f95 $(HEADER_F)
	$(FOR) $(FORFLAGS) $< -o $@

# COMPILE - C++
$(OBJDIR)/%.o: $(CPPDIR)/%.cpp
	$(CXX) $(CXXFLAGS) $< -o $@

# COMPILE - CUDA
$(OBJDIR)/%.o: $(CUDIR)/%.cu
	$(NVCC) $(NVCCFLAGS) $< -o $@
	
	
# CLEAN PROJECT
clean:
	$(RM) $(OBJDIR)/*
	$(RM) $(BINDIR)/*
	$(RM) .depend
