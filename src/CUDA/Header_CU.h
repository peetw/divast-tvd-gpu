#ifndef _HEADER_CU_H_
#define _HEADER_CU_H_



// Includes
#include <cstdio>
#include <iostream>
#include <fstream>
//#include <time.h>
#include <omp.h>
#include <cuda.h>
#include <cuda_runtime.h>

// Debugging pre-processor command
#define DEBUG false

// Select to use from std namespace
using std::ofstream;
using std::ostream;
using std::scientific;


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

	void process_output_data_( const int*, const int*, const float*, const float*, const float* );
}



// CUDA Declarations

//	======================================== Pre-hydrodynamic calcs =========================================	//

void driverActiveCells( const dim3, const dim3, const float, const bool*, const float*, const float*,
						bool* );

__global__ void kernelActiveCells( const float, const bool*, const float*, const float*, bool* );


//void driverTimeStep(	const size_t, const dim3, const dim3, const float, const float, const float,
//						const float, const bool*, const float*, const float*, const float*, const float*,
//						float*, float* );

void driverTimeStepWetting(	const size_t, const dim3, const dim3, const bool, const float,
							const float, const float, const float, const float, const bool*, const bool*,
							const float*, const float*, const float*, float*, float*, float* );

__global__ void kernelTimeStep(	const bool*, const float*, const float*, const float*, const float*, float* );


//void driverWetting(	const dim3, const dim3, const float, const bool*, const bool*, float* );

__global__ void kernelWetting( const float, const bool*, const bool*, float* );


//	========================================= Boundary conditions ===========================================	//

void driverHydbnd(	const int, const int, const int, const int, const int, const int,
					const int, const int, const int, const int, const int,
					const int, const int, const int, const int, const int,
					const int, const int, const int, const int, const float,
					const float, const int*, const float*, const float*, const float*,
					const float*, const float*, const float*, const float*, const float*,
					const float*, const float*, const float*, const float*, const float*,
					const float*, const float*, const float*, const float*, const float*,
					const float*, float*, float*, float*, float* );

__global__ void kernelHydbndVelocity(	const int, const int, const int, const int, const int, const int,
										const int, const int, const int, const int, const int, const float,
										const int*, const float*, const float*, const float*, const float*,
										const float*, const float*, const float*, const float*, const float*,
										const float*, float*, float* );

__global__ void kernelHydbndWaterLvl(	const int, const int, const int, const int, const int, const int,
										const int, const int, const int, const float, const int*,
										const float*, const float*, const float*, const float*, const float*,
										const float*, const float*, const float*, const float*, const float*,
										const float*, float* );

__global__ void kernelHydbndVertical(	const int, const int, const int, const int, const int, const int,
										const float, const float, const int*, const float*, const float*,
										const float*, const float*, const float*, const float*, float* );


void driverReset(	const dim3, const dim3, const bool*, const float*, const float*, const float*,
					float*, float*, float* );

__global__ void kernelReset( const bool*, const float*, const float*, const float*, float*, float*, float* );


//	============================================= HYDMOD X ==================================================	//

void driverHYDMODX(	const dim3, const dim3, const int, const float,
					const float, const float, const float, const float dt, const float, const float, const float,
					const bool*, const bool*, const float*, const float*, const float*, const float*,
					bool*, float*, float*, float*, float*, float*, float*, float*, float*,
					float*, float*, float* );

__global__ void HYDMODX_Predictor_Drying(	const float, const bool*, const float*, const float*, bool*,
											float*, float* );

__global__ void HYDMODX_Predictor_Interface( const bool*, const bool*, float* );

__global__ void HYDMODX_Predictor(	const float, const float, const float, const float, const float, const float,
									const float, const float, const bool*, const bool*, const float*, const float*,
									const float*, const float*, const float*, const float*, const float*,
									const float*, float*, float*, float* );

__global__ void HYDMODX_Corrector_Drying( 	const float, const bool*, const bool*, const float*, const float*,
											const float*, const float*, bool*, float*, float*, float* );

__global__ void HYDMODX_Corrector_Interface( const bool*, const bool*, float* );

__global__ void HYDMODX_Corrector(	const float, const float, const float, const float, const float, const float,
									const float, const float, const bool*, const bool*, const float*, const float*,
									const float*, const float*, const float*, const float*, const float*,
									const float*, const float*, const float*, const float*,
									float*, float*, float* );

__global__ void kernelFUFV(	const bool*, const float*, const float*, const float*, const float*,
							float*, float* );


//	============================================= HYDMOD Y ==================================================	//

void driverHYDMODY(	const dim3, const dim3, const int, const float,
					const float, const float, const float, const float dt, const float, const float, const float,
					const bool*, const bool*, const float*, const float*, const float*, const float*,
					bool*, float*, float*, float*, float*, float*, float*, float*, float*,
					float*, float*, float* );

__global__ void HYDMODY_Predictor_Drying(	const float, const bool*, const float*, const float*,
											bool*, float*, float* );

__global__ void HYDMODY_Predictor_Interface(	const bool*, const bool*, float* );

__global__ void HYDMODY_Predictor(	const float, const float, const float, const float, const float, const float,
									const float, const float, const bool*, const bool*, const float*, const float*,
									const float*, const float*, const float*, const float*, const float*,
									const float*, float*, float*, float* );

__global__ void HYDMODY_Corrector_Drying( 	const float, const bool*, const bool*, const float*, const float*,
											const float*, const float*, bool*, float*, float*, float* );

__global__ void HYDMODY_Corrector_Interface(	const bool*, const bool*, float* );

__global__ void HYDMODY_Corrector(	const float, const float, const float, const float, const float, const float,
									const float, const float, const bool*, const bool*, const float*, const float*,
									const float*, const float*, const float*, const float*, const float*,
									const float*, const float*, const float*, const float*,
									float*, float*, float* );

__global__ void kernelGUGV(	const bool*, const float*, const float*, const float*, const float*, float*, float*);


__global__ void kernelChezy(	const int, const bool*, const float*, const float*, const float*, const float*,
								const float*, float* );


//	============================================== TVD X ====================================================	//

void driverTVDX(	const dim3, const dim3, const float, const float, const bool*,
					const bool*, const float*, const float*, const float*, const float*,
					float*, float*, float*, float*, float*, float* );

__global__ void TVDX_delta_kernel(	const bool*, const float*, const float*, const float*, float*, float*, float* );

__global__ void TVDX_gradient_kernel(	const float, const bool*, const float*, const float*, const float*,
										const float*, const float*, const float*, float*, float* );

__global__ void TVDX_diffusion_kernel(	const bool*, const float*, const float*, const float*, const float*,
										const float*, float*, float*, float* );

__global__ void TVDX_post_kernel(	const bool*, const bool*, const float*, const float*, const float*,
									float*, float*, float* );


__global__ void kernelTVDX( const float, const bool*, const float*, const float*, const float*, const float*,
							float*, float*, float* );


//	============================================== TVD Y ====================================================	//

void driverTVDY(	const dim3, const dim3, const float, const float, const bool*,
					const bool*, const float*, const float*, const float*, const float*,
					float*, float*, float*, float*, float*, float* );

__global__ void TVDY_delta_kernel(	const bool*, const float*, const float*, const float*, float*, float*, float* );

__global__ void TVDY_gradient_kernel(	const float, const bool*, const float*, const float*, const float*,
										const float*, const float*, const float*, float*, float* );

__global__ void TVDY_diffusion_kernel(	const bool*, const float*, const float*, const float*, const float*,
										const float*, float*, float*, float* );

__global__ void TVDY_post_kernel(	const bool*, const bool*, const float*, const float*, const float*,
									float*, float*, float* );

__global__ void kernelTVDY( const float, const bool*, const float*, const float*, const float*, const float*,
							float*, float*, float* );


//	============================================ Utilities ==================================================	//

void outputDebug(	const int, const int, const float, const size_t, const unsigned int, const float, const char*,
					const float*, const float*, const float*, const float*, const float*, const float*,
					float*, float*, float*, float*, float*, float* );

void checkCUDAError( const char* );

void printDimensions( const dim3, const dim3 );



#endif // _HEADER_CU_H_
