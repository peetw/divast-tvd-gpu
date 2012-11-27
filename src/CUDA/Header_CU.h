#ifndef _HEADER_CU_H_
#define _HEADER_CU_H_

// Main includes
#include <stdio.h>
#include <iostream>
#include <fstream>
#include <omp.h>
#include <cuda.h>
#include <cuda_runtime.h>

// Project includes
#include "driver.h"
#include "kernel.h"
#include "util.h"


// Select to use from std namespace
using std::ofstream;
using std::ostream;
using std::scientific;


// Fortran Declarations
extern "C"
{
	void read_params_(	char*, const size_t*, int*, int*, int*, int*, int*, int*, int*, int*, int*, int*, int*,
						int*, int*, int*, int*, int*, int*, int*, int*, int*, int*, int*, int*, int*, int*, int*,
						float*, float*, float*, float*, float*, float*, float*, float*,
						float*, float*, float*, float*, float* );

	void read_time_series_( char*, const size_t*, const int*, const int*, int*, float*, float* );

	void read_boundary_cond_(	char*, const size_t*, int*, int*, int*, int*, int*, int*, int*, int*,
								int*, int*, int*, int*, int*, int*, int*, int*,
								float*, float*, float*, float*, float*, float*, float*, float*,
								float*, float*, float*, float*, float*, float*, float*, float*);

	void read_monitoring_points_( char*, const size_t*, const int*, int*, int* );

	void read_domain_( char*, const size_t*, const int*, const int*, bool*, bool* );

	void read_initial_vals_(	char*, const size_t*, const int*, const int*, float*, float*, float*, float*,
								float*, float*, float* );
}



// Calucalte next power of 2 number
inline unsigned int nextPow2( unsigned int x )
{
    --x;
    x |= x >> 1;
    x |= x >> 2;
    x |= x >> 4;
    x |= x >> 8;
    x |= x >> 16;
    return ++x;
}


#endif // _HEADER_CU_H_
