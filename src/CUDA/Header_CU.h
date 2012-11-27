#ifndef _HEADER_CU_H_
#define _HEADER_CU_H_

// Includes
#include <stdio.h>
#include <iostream>
#include <fstream>
#include <cuda.h>

// Debugging pre-processor command
#define DEBUG false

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

	void process_output_data_( const int*, const int*, const float*, const float*, const float* );
}



// CUDA Declarations

//	======================================== Pre-hydrodynamic calcs =========================================	//

void driverActiveCells( cudaStream_t*, const dim3, const dim3, const float, const bool*, const float*, const float*,
						bool* );

__global__ void kernelActiveCells( const float, const bool*, const float*, const float*, bool* );


//void driverTimeStep(	cudaStream_t*, const size_t, const dim3, const dim3, const float, const float, const float,
//						const float, const bool*, const float*, const float*, const float*, const float*,
//						float*, float* );

void driverTimeStepWetting(	cudaStream_t*, const size_t, const dim3, const dim3, const bool, const float,
							const float, const float, const float, const float, const bool*, const bool*,
							const float*, const float*, const float*, float*, float*, float* );

__global__ void kernelTimeStep(	const bool*, const float*, const float*, const float*, const float*, float* );


//void driverWetting(	cudaStream_t*, const dim3, const dim3, const float, const bool*, const bool*, float* );

__global__ void kernelWetting( const float, const bool*, const bool*, float* );


//	========================================= Boundary conditions ===========================================	//

void driverHydbnd(	cudaStream_t*, const int, const int, const int, const int, const int, const int,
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


void driverReset(	cudaStream_t*, const dim3, const dim3, const bool*, const float*, const float*, const float*,
					float*, float*, float* );

__global__ void kernelReset( const bool*, const float*, const float*, const float*, float*, float*, float* );


//	============================================= HYDMOD X ==================================================	//

void driverHYDMODX(	cudaStream_t*, const size_t, const size_t, const dim3, const dim3, const int, const float,
					const float, const float, const float, const float dt, const float, const float, const float,
					const bool*, const bool*, const float*, const float*, const float*, const float*,
					bool*, float*, float*, float*, float*, float* );

__global__ void HYDMODX_Predictor_Drying(	const float, const bool*, const float*, const float*, bool*,
											float*, float* );

__global__ void HYDMODX_Predictor_Interface( const bool*, const bool*, float* );

__global__ void HYDMODX_Predictor(	const float, const float, const float, const float, const float, const float,
									const float, const float, const bool*, const bool*, const float*, const float*,
									const float*, const float*, const float*, const float*, const float*,
									const float*, float*, float*, float*,
									const unsigned int, const unsigned int );

__global__ void HYDMODX_Corrector_Drying( 	const float, const bool*, const bool*, const float*, const float*,
											const float*, const float*, bool*, float*, float*, float* );

__global__ void HYDMODX_Corrector_Interface( const bool*, const bool*, float* );

__global__ void HYDMODX_Corrector(	const float, const float, const float, const float, const float, const float,
									const float, const float, const bool*, const bool*, const float*, const float*,
									const float*, const float*, const float*, const float*, const float*,
									const float*, const float*, const float*, const float*, float*, float*, float*,
									const unsigned int, const unsigned int );

__global__ void kernelFUFV(	const bool*, const float*, const float*, const float*, const float*, float*, float*,
							const unsigned int, const unsigned int );


//	============================================= HYDMOD Y ==================================================	//

void driverHYDMODY(	cudaStream_t*, const size_t, const size_t, const dim3, const dim3,	const int, const float,
					const float, const float, const float, const float, const float, const float, const float,
					const bool*, const bool*, const float*, const float*, const float*, const float*,
					bool*, float*, float*, float*, float*, float* );

__global__ void HYDMODY_Predictor_Drying(	const float, const bool*, const float*, const float*,
											bool*, float*, float* );

__global__ void HYDMODY_Predictor_Interface(	const bool*, const bool*, float*,
												const unsigned int, const unsigned int );

__global__ void HYDMODY_Predictor(	const float, const float, const float, const float, const float, const float,
									const float, const float, const bool*, const bool*, const float*, const float*,
									const float*, const float*, const float*, const float*, const float*,
									const float*, float*, float*, float*,
									const unsigned int, const unsigned int );

__global__ void HYDMODY_Corrector_Drying( 	const float, const bool*, const bool*, const float*, const float*,
											const float*, const float*, bool*, float*, float*, float* );

__global__ void HYDMODY_Corrector_Interface(	const bool*, const bool*, float*,
												const unsigned int, const unsigned int );

__global__ void HYDMODY_Corrector(	const float, const float, const float, const float, const float, const float,
									const float, const float, const bool*, const bool*, const float*, const float*,
									const float*, const float*, const float*, const float*, const float*,
									const float*, const float*, const float*, const float*, float*, float*, float*,
									const unsigned int, const unsigned int );

__global__ void kernelGUGV(	const bool*, const float*, const float*, const float*, const float*, float*, float*);


__global__ void kernelChezy(	const int, const bool*, const float*, const float*, const float*, const float*,
								const float*, float* );


//	============================================== TVD X ====================================================	//

void driverTVDX(	cudaStream_t*, const size_t, const dim3, const dim3, const float, const float, const bool*,
					const bool*, const float*, float*, float*, float*, float*, float*, float* );

__global__ void TVDX_delta_kernel(	const bool*, const float*, const float*, const float*, float*, float*, float*,
									const unsigned int, const unsigned int, const unsigned int );

__global__ void TVDX_gradient_kernel(	const float, const bool*, const float*, const float*, const float*,
										const float*, const float*, const float*, float*, float*,
										const unsigned int, const unsigned int, const unsigned int );

__global__ void TVDX_diffusion_kernel(	const bool*, const float*, const float*, const float*, const float*,
										const float*, float*, float*, float*,
										const unsigned int, const unsigned int, const unsigned int );

__global__ void TVDX_post_kernel(	const bool*, const bool*, const float*, const float*, const float*,
									float*, float*, float*, const unsigned int, const unsigned int );


//	============================================== TVD Y ====================================================	//

void driverTVDY(	cudaStream_t*, const size_t, const dim3, const dim3, const float, const float, const bool*,
					const bool*, const float*, float*, float*, float*, float*, float*, float* );

__global__ void TVDY_delta_kernel(	const bool*, const float*, const float*, const float*, float*, float*, float*,
									const unsigned int, const unsigned int );

__global__ void TVDY_gradient_kernel(	const float, const bool*, const float*, const float*, const float*,
										const float*, const float*, const float*, float*, float*,
										const unsigned int, const unsigned int, const unsigned int );

__global__ void TVDY_diffusion_kernel(	const bool*, const float*, const float*, const float*, const float*,
										const float*, float*, float*, float*,
										const unsigned int, const unsigned int );

__global__ void TVDY_post_kernel(	const bool*, const bool*, const float*, const float*, const float*,
									float*, float*, float*, const unsigned int, const unsigned int );


//	=========================================== Output data =================================================	//

void calcMaxWaterLvl( cudaStream_t*, const size_t, const float*, float*, float* );

void outputMonPoints(	cudaStream_t*, ostream&, const size_t, const int, const int, const int, const float,
						const float, const float, const int*, const int*, const float*, const float*, const float*,
						const float*, float*, float*, bool&, float& );

void outputDomain(	cudaStream_t*, ostream&, const size_t, const int, const int, const float, const float,
					const float, const bool, const bool*, const float*, const float*, const float*, const float*,
					float*, float*, float& );

void outputMaxWaterLvl(	ostream&, const int, const int, const float, const float*, const float* );

void outputDebug(	const char*, const size_t, const float, const float*, const float*, const float*, const float*,
					const float*, const float*, float*, float*, float*, float*, float*, float* );


//	============================================ Utilities ==================================================	//

void checkCUDAError( const char* );

void printDimensions( const dim3, const dim3 );


// C Declarations
void printElapsedTime( const char*, const struct timespec*, const  struct timespec* );

void readFilenames( const size_t, char*, char*, char*, char*, char*, char*, char*, char* );



/* OLD FORTRAN DECLARATIONS
void active_cells_( const int*, const int*, const float*, const float*, const float*, const bool*, bool* );

void time_step_( 	const int*, const int*, const float*, const float*, const float*, const float*,
					const float*, const float*, const float*, const float*, const bool*, float* );

void wetting_( const int*, const int*, const float*, const float*, const bool*, const bool*, float* );

void hydbnd_(	const int*, const int*, const int*, const int*, const int*, const int*, const int*,
				const int*, const int*, const int*, const int*, const int*, const int*, const int*,
				const int*, const int*, const int*, const int*, const int*, const int*, const int*,
				const float*, const float*, const float*, const float*, const float*, const float*,
				const float*, const float*, const float*, const float*, const float*, const float*,
				const float*, const float*, const float*, const float*, const float*, const float*,
				const float*, const float*, const float*, const float*, float*, float*, float*, float* );
 */

#endif // _HEADER_CU_H_
