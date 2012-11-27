# Main directories
TOP = $(CURDIR)
OBJDIR = $(TOP)/obj

# Source file directories
FORDIR = src/Fortran
CPPDIR = src/C
CUDIR = src/CUDA

# FORTRAN object files
F_SRC = $(wildcard $(FORDIR)/*.f95)
F_OBJ = $(patsubst %.f95,%.o,$(subst $(FORDIR),$(OBJDIR),$(F_SRC)))

# CPP object files
CPP_SRC = $(wildcard $(CPPDIR)/*.cpp)
CPP_OBJ = $(patsubst %.cpp,%.o,$(subst $(CPPDIR),$(OBJDIR),$(CPP_SRC)))

# CUDA object files
CU_SRC = $(wildcard $(CUDIR)/*.cu)
CU_OBJ = $(patsubst %.cu,%.o,$(subst $(CUDIR),$(OBJDIR),$(CU_SRC)))
CU_OBJ_RELEASE = $(filter-out $(OBJDIR)/MacTVD_GPU_Debug.o, $(CU_OBJ))
CU_OBJ_DEBUG = $(filter-out $(OBJDIR)/MacTVD_GPU.o, $(CU_OBJ))

# CUDA compiler
NVCC = /usr/local/cuda/bin/nvcc

# Compiler options
GCC_OPT = -c -O3
NVCC_OPT = -c -arch=sm_20 -O3 --use_fast_math -Xcompiler -fopenmp
#NVCC_OPT = -c -arch=sm_20 -O3 --use_fast_math --ptxas-options=-v -Xcompiler -fopenmp

# Note: Be wary of --use-fast_math
# For example it implements powf(x,y) as exp2f(y*__log2f(x)) and therefore can't handle raising negative numbers to any power (returns nan)

# CUDA libraries
CUDA_LIB_PATH = /usr/local/cuda/lib
CUDA_INC_PATH = /usr/local/cuda/include

# Header files
HEADER_F := $(FORDIR)/Header_F.h
HEADER_CPP := $(CPPDIR)/Header_CPP.h
HEADER_CU := $(CUDIR)/Header_CU.h

# include -lrt to be able to use clock_gettime
# use -Xcompiler -fopenmp with nvcc to compile CUDA + OpenMP code
# use -fopenmp with g++ to link code containing OpenMP

# DEBUG
debug: $(OBJDIR) $(F_OBJ) $(CPP_OBJ) $(CU_OBJ_DEBUG)
	rm -f $(OBJDIR)/MacTVD_GPU.o MacTVD_GPU MacTVD_GPU_Debug
	g++ -fopenmp -L$(CUDA_LIB_PATH) -lcuda -lcudart -lgfortran -lrt $(OBJDIR)/*.o -o MacTVD_GPU_Debug
	@echo "\n**** Compiled on: "`date`" ****"

# RELEASE
all: $(OBJDIR) $(F_OBJ) $(CPP_OBJ) $(CU_OBJ_RELEASE)
	rm -f $(OBJDIR)/MacTVD_GPU_Debug.o MacTVD_GPU MacTVD_GPU_Debug
	g++ -fopenmp -L$(CUDA_LIB_PATH) -lcuda -lcudart -lgfortran -lrt $(OBJDIR)/*.o -o MacTVD_GPU
	@echo "\n**** Compiled on: "`date`" ****"

# CREATE DIRS
$(OBJDIR):
	mkdir -p $@

# COMPILE - FORTRAN
$(OBJDIR)/%.o: $(FORDIR)/%.f95 $(HEADER_F)
	gfortran $(GCC_OPT) $< -o $@

# COMPILE - C++
$(OBJDIR)/%.o: $(CPPDIR)/%.cpp $(HEADER_CPP)
	g++ $(GCC_OPT) $< -o $@

# COMPILE - CUDA
$(OBJDIR)/%.o: $(CUDIR)/%.cu $(HEADER_CU)
	$(NVCC) $(NVCC_OPT) $< -o $@
	
	
# Clean project
clean:
	rm -f $(OBJDIR)/*
	rm -f MacTVD_GPU MacTVD_GPU_Debug
