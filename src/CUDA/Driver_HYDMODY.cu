#include "Header_CU.h"

void driverHYDMODY(	cudaStream_t* stream, const size_t ARRAY_MEM_1, const size_t ARRAY_MEM_4,
					const dim3 GRID, const dim3 BLOCK, const int NFLCHZ, const float PRESET, const float DPMIN,
					const float PRESES, const float SSLOPE, const float dt, const float DX,
					const float ANGLAT, const float BETA, const bool* IWET_d, const bool* IALL_d,
					const float* H_d, const float* etl_d, const float* VARCHZ_d, const float* qm_d,
					bool* iact_d, float* qxl_d, float* qyl_d, float* etu_d, float* qxu_d, float* qyu_d )
{
	// Calculate constants
	const float DTDX = dt / DX;
	const float HDT = 0.5 * dt;
	const float HDTDXG = 0.5 * DTDX * 9.81;
	const float DTDXBETA = DTDX * BETA;
	const float DTG = dt * 9.81;
	const float DTCORI = dt * 3.1415926 * sin( ANGLAT * (3.1415926 / 180.0) ) / 21600.0;
	const float DET = SSLOPE * DX;

	// Initialize device arrays
	float* chz_d;
	float* gx_d;
	float* gy_d;
	float* etm_d;
	float* qxm_d;
	float* qym_d;


	// Get available memory
	size_t free, total;
	cuMemGetInfo(&free, &total);
	if( free <= 0)
	{
		printf("\n\n***DEVICE ERROR: NO FREE MEMORY. HYDMODY TERMINATING***\n\n");
		return;
	}

	// Check if there is enough free memory on the device (50MB has to be kept free)
	float mem_check = (free - 50*1024*1024) / float(6*ARRAY_MEM_4);

	if( NFLCHZ == 1 )
		mem_check = (free - 50*1024*1024) / float(5*ARRAY_MEM_4);

	if (mem_check > 1.0) // There is enough memory available for each array in its entirety
	{
		// Allocate device memory
		cudaMalloc( (void**) &gx_d,  ARRAY_MEM_4 );
		cudaMalloc( (void**) &gy_d,  ARRAY_MEM_4 );
		cudaMalloc( (void**) &etm_d, ARRAY_MEM_4 );
		cudaMalloc( (void**) &qxm_d, ARRAY_MEM_4 );
		cudaMalloc( (void**) &qym_d, ARRAY_MEM_4 );

		if( NFLCHZ != 1 )
			cudaMalloc( (void**) &chz_d, ARRAY_MEM_4 );

		// Set elements to zero
		cudaMemset( iact_d, false, ARRAY_MEM_1 );
		cudaMemset( gx_d,   0.0,   ARRAY_MEM_4 );
		cudaMemset( gy_d,   0.0,   ARRAY_MEM_4 );
		cudaMemset( etm_d,  0.0,   ARRAY_MEM_4 );
		cudaMemset( qxm_d,  0.0,   ARRAY_MEM_4 );
		cudaMemset( qym_d,  0.0,   ARRAY_MEM_4 );
		cudaMemset( etu_d,  0.0,   ARRAY_MEM_4 );
		cudaMemset( qxu_d,  0.0,   ARRAY_MEM_4 );
		cudaMemset( qyu_d,  0.0,   ARRAY_MEM_4 );

		//==========================================================//
		//															//
		//				HYDMODY_Predictor_Drying					//
		//															//
		//==========================================================//

		// Launch kernel
		HYDMODY_Predictor_Drying<<< GRID, BLOCK, 0, stream[0] >>>( PRESET, IALL_d, H_d, etl_d, iact_d, qxl_d, qyl_d );
		checkCUDAError( "HYDMODY_Predictor Drying kernel" );


		//==========================================================//
		//															//
		//				HYDMODY_Predictor_Interface					//
		//															//
		//==========================================================//

		// Launch kernel
		HYDMODY_Predictor_Interface<<< GRID, BLOCK, 0, stream[0] >>>(	IWET_d, iact_d, qyl_d, 0, 0 );
		checkCUDAError( "HYDMODY_Predictor Inter kernel" );


		//==========================================================//
		//															//
		//				HYDMODY_Predictor_Chezy						//
		//															//
		//==========================================================//

		// Only calculate CHZ if NFLCHZ != 1
		if( NFLCHZ != 1 )
		{
			// Wait until Predictor_Interface kernel is complete
			cudaStreamSynchronize( stream[0] );

			// Launch kernel
			kernelChezy<<< GRID, BLOCK, 0, stream[1] >>>( NFLCHZ, iact_d, VARCHZ_d, H_d, etl_d, qxl_d, qyl_d, chz_d );
			checkCUDAError( "HYDMODY_Predictor Chezy kernel" );
		}


		//==========================================================//
		//															//
		//				HYDMODY_Predictor_GUGV						//
		//															//
		//==========================================================//

		// Launch kernel
		kernelGUGV<<< GRID, BLOCK, 0, stream[0] >>>( iact_d, H_d, etl_d, qxl_d, qyl_d, gx_d, gy_d );
		checkCUDAError( "HYDMODY_Predictor GUGV kernel" );


		//==========================================================//
		//															//
		//				HYDMODY_Predictor							//
		//															//
		//==========================================================//

		// Launch kernel
		if( NFLCHZ == 1 )
		{
			HYDMODY_Predictor<<< GRID, BLOCK, 0, stream[0] >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI,
																DET, IWET_d, iact_d, H_d, VARCHZ_d, gx_d, gy_d, qm_d,
																etl_d, qxl_d, qyl_d, etm_d, qxm_d, qym_d, 0, 0 );
			checkCUDAError( "HYDMODY_Predictor kernel" );
		}
		else
		{
			// Wait until chezy kernel has completed
			cudaStreamSynchronize( stream[1] );

			HYDMODY_Predictor<<< GRID, BLOCK, 0, stream[0] >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI,
																DET, IWET_d, iact_d, H_d, chz_d, gx_d, gy_d, qm_d,
																etl_d, qxl_d, qyl_d, etm_d, qxm_d, qym_d, 0, 0 );
			checkCUDAError( "HYDMODY_Predictor kernel" );
		}

		// Set elements to zero
		cudaMemset( gx_d, 0.0, ARRAY_MEM_4 );
		cudaMemset( gy_d, 0.0, ARRAY_MEM_4 );


		//==========================================================//
		//															//
		//				HYDMODY_Corrector_Drying					//
		//															//
		//==========================================================//

		// Launch kernel
		HYDMODY_Corrector_Drying<<< GRID, BLOCK, 0, stream[0] >>>(	DPMIN, IWET_d, IALL_d, H_d, etl_d, qxl_d, qyl_d,
																	iact_d, etm_d, qxm_d, qym_d );
		checkCUDAError( "HYDMODY_Corrector Drying kernel" );


		//==========================================================//
		//															//
		//				HYDMODY_Corrector_Interface					//
		//															//
		//==========================================================//

		// Launch kernel
		HYDMODY_Corrector_Interface<<< GRID, BLOCK, 0, stream[0] >>>(	IWET_d, iact_d, qym_d, 0, 0 );
		checkCUDAError( "HYDMODY_Corrector Inter kernel" );


		//==========================================================//
		//															//
		//				HYDMODY_Corrector_Chezy						//
		//															//
		//==========================================================//

		// Only calculate CHZ if NFLCHZ != 1
		if( NFLCHZ != 1 )
		{
			// Wait until Corrector_Interface kernel is complete
			cudaStreamSynchronize( stream[0] );

			// Launch kernel
			kernelChezy<<< GRID, BLOCK, 0, stream[1] >>>( NFLCHZ, iact_d, VARCHZ_d, H_d, etm_d, qxm_d, qym_d, chz_d );
			checkCUDAError( "HYDMODY_Corrector Chezy kernel" );
		}


		//==========================================================//
		//															//
		//				HYDMODY_Corrector_GUGV						//
		//															//
		//==========================================================//

		// Launch kernel
		kernelGUGV<<< GRID, BLOCK, 0, stream[0] >>>( iact_d, H_d, etm_d, qxm_d, qym_d, gx_d, gy_d );
		checkCUDAError( "HYDMODY_Corrector GUGV kernel" );


		//==========================================================//
		//															//
		//				HYDMODY_Corrector_Hydmod					//
		//															//
		//==========================================================//

		// Launch kernel
		if( NFLCHZ == 1 )
		{
			HYDMODY_Corrector<<< GRID, BLOCK, 0, stream[0] >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI,
																DET, IWET_d, iact_d, H_d, VARCHZ_d, gx_d, gy_d,
																qm_d, etl_d, qxl_d,qyl_d, etm_d, qxm_d, qym_d,
																etu_d, qxu_d, qyu_d, 0, 0 );
			checkCUDAError( "HYDMODY_Corrector kernel" );
		}
		else
		{
			// Wait until chezy kernel has completed
			cudaStreamSynchronize( stream[1] );

			HYDMODY_Corrector<<< GRID, BLOCK, 0, stream[0] >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI,
																DET, IWET_d, iact_d, H_d, chz_d, gx_d, gy_d, qm_d,
																etl_d, qxl_d,qyl_d, etm_d, qxm_d, qym_d,
																etu_d, qxu_d, qyu_d, 0, 0 );
			checkCUDAError( "HYDMODY_Corrector kernel" );

			// Deallocate chezy array
			cudaFree( chz_d );
		}
	}
	else
	{
		printf("\n\nNot enough free memory to keep whole\n\n");
	}


	// Deallocate device memory
	cudaFree( gx_d );
	cudaFree( gy_d );
	cudaFree( etm_d );
	cudaFree( qxm_d );
	cudaFree( qym_d );
}
