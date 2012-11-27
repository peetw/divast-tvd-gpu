#include "Header_CU.h"

void driverHYDMODX(	cudaStream_t* stream, const size_t ARRAY_MEM_1, const size_t ARRAY_MEM_4,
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
	float* fx_d;
	float* fy_d;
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
		cudaMalloc( (void**) &fx_d,  ARRAY_MEM_4 );
		cudaMalloc( (void**) &fy_d,  ARRAY_MEM_4 );
		cudaMalloc( (void**) &etm_d, ARRAY_MEM_4 );
		cudaMalloc( (void**) &qxm_d, ARRAY_MEM_4 );
		cudaMalloc( (void**) &qym_d, ARRAY_MEM_4 );

		if( NFLCHZ != 1 )
			cudaMalloc( (void**) &chz_d, ARRAY_MEM_4 );

		// Set elements to zero
		cudaMemset( iact_d, false, ARRAY_MEM_1 );
		cudaMemset( fx_d,   0.0,   ARRAY_MEM_4 );
		cudaMemset( fy_d,   0.0,   ARRAY_MEM_4 );
		cudaMemset( etm_d,  0.0,   ARRAY_MEM_4 );
		cudaMemset( qxm_d,  0.0,   ARRAY_MEM_4 );
		cudaMemset( qym_d,  0.0,   ARRAY_MEM_4 );
		cudaMemset( etu_d,  0.0,   ARRAY_MEM_4 );
		cudaMemset( qxu_d,  0.0,   ARRAY_MEM_4 );
		cudaMemset( qyu_d,  0.0,   ARRAY_MEM_4 );


		//==================================================================//
		//																	//
		//				HYDMODX_Predictor_Drying							//
		//																	//
		//==================================================================//

		// Launch kernel
		HYDMODX_Predictor_Drying<<< GRID, BLOCK, 0, stream[0] >>>( PRESET, IALL_d, H_d, etl_d, iact_d, qxl_d, qyl_d );
		checkCUDAError( "HYDMODXPredDrying kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Predictor_Interface							//
		//																	//
		//==================================================================//

		// Launch kernel
		HYDMODX_Predictor_Interface<<< GRID, BLOCK, 0, stream[0] >>>(	IWET_d, iact_d, qxl_d );
		checkCUDAError( "HYDMODXPredInter kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Predictor_Chezy								//
		//																	//
		//==================================================================//

		// Only calculate CHZ if NFLCHZ != 1
		if( NFLCHZ != 1 )
		{
			// Wait until Predictor_Interface kernel is complete
			cudaStreamSynchronize( stream[0] );

			// Launch kernel
			kernelChezy<<< GRID, BLOCK, 0, stream[1] >>>( NFLCHZ, iact_d, VARCHZ_d, H_d, etl_d, qxl_d, qyl_d, chz_d );
			checkCUDAError( "HYDMODXPredChezy kernel" );
		}


		//==================================================================//
		//																	//
		//				HYDMODX_Predictor_FUFV								//
		//																	//
		//==================================================================//

		// Launch kernel
		kernelFUFV<<< GRID, BLOCK, 0, stream[0] >>>( iact_d, H_d, etl_d, qxl_d, qyl_d, fx_d, fy_d, 0, 0 );
		checkCUDAError( "HYDMODXPredFUFV kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Predictor									//
		//																	//
		//==================================================================//

		// Launch kernel
		if( NFLCHZ == 1 )
		{
			HYDMODX_Predictor<<< GRID, BLOCK, 0, stream[0] >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI,
																DET, IWET_d, iact_d, H_d, VARCHZ_d, fx_d, fy_d, qm_d,
																etl_d, qxl_d, qyl_d, etm_d, qxm_d, qym_d, 0, 0 );
			checkCUDAError( "HYDMODXPred kernel" );
		}
		else
		{
			// Wait until chezy kernel has completed
			cudaStreamSynchronize( stream[1] );

			HYDMODX_Predictor<<< GRID, BLOCK, 0, stream[0] >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI,
																DET, IWET_d, iact_d, H_d, chz_d, fx_d, fy_d, qm_d,
																etl_d, qxl_d, qyl_d, etm_d, qxm_d, qym_d, 0, 0 );
			checkCUDAError( "HYDMODXPred kernel" );
		}

		// Set elements to zero
		cudaMemset( fx_d, 0.0, ARRAY_MEM_4 );
		cudaMemset( fy_d, 0.0, ARRAY_MEM_4 );


		//==================================================================//
		//																	//
		//				HYDMODX_Corrector_Drying							//
		//																	//
		//==================================================================//

		// Launch kernel
		HYDMODX_Corrector_Drying<<< GRID, BLOCK, 0, stream[0] >>>(	DPMIN, IWET_d, IALL_d, H_d, etl_d, qxl_d, qyl_d, iact_d,
																	etm_d, qxm_d, qym_d );
		checkCUDAError( "HYDMODXCorrectorDrying kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Corrector_Interface							//
		//																	//
		//==================================================================//

		// Launch kernel
		HYDMODX_Corrector_Interface<<< GRID, BLOCK, 0, stream[0] >>>(	IWET_d, iact_d, qxm_d );
		checkCUDAError( "HYDMODXCorrectorInter kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Corrector_Chezy								//
		//																	//
		//==================================================================//

		// Only calculate CHZ if NFLCHZ != 1
		if( NFLCHZ != 1 )
		{
			// Wait until Corrector_Interface kernel is complete
			cudaStreamSynchronize( stream[0] );

			// Launch kernel
			kernelChezy<<< GRID, BLOCK, 0, stream[1] >>>( NFLCHZ, iact_d, VARCHZ_d, H_d, etm_d, qxm_d, qym_d, chz_d );
			checkCUDAError( "HYDMODXCorrectorChezy kernel" );
		}


		//==================================================================//
		//																	//
		//				HYDMODX_Corrector_FUFV								//
		//																	//
		//==================================================================//

		// Launch kernel
		kernelFUFV<<< GRID, BLOCK, 0, stream[0] >>>( iact_d, H_d, etm_d, qxm_d, qym_d, fx_d, fy_d, 0, 0 );
		checkCUDAError( "HYDMODXCorrectorFUFV kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Corrector									//
		//																	//
		//==================================================================//

		// Launch kernel
		if( NFLCHZ == 1 )
		{
			HYDMODX_Corrector<<< GRID, BLOCK, 0, stream[0] >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI, DET,
													IWET_d, iact_d, H_d, VARCHZ_d, fx_d, fy_d, qm_d, etl_d,
													qxl_d, qyl_d, etm_d, qxm_d, qym_d, etu_d, qxu_d, qyu_d, 0, 0 );
			checkCUDAError( "HYDMODXCorrector kernel" );
		}
		else
		{
			// Wait until chezy kernel has completed
			cudaStreamSynchronize( stream[1] );

			HYDMODX_Corrector<<< GRID, BLOCK, 0, stream[0] >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI, DET,
													IWET_d, iact_d, H_d, chz_d, fx_d, fy_d, qm_d, etl_d,
													qxl_d, qyl_d, etm_d, qxm_d, qym_d, etu_d, qxu_d, qyu_d, 0, 0 );
			checkCUDAError( "HYDMODXCorrector kernel" );

			// Deallocate chezy array
			cudaFree( chz_d );
		}
	}
	else
	{
		printf("\n\nNot enough free memory to keep whole\n\n");
	}


	// Deallocate device memory
	cudaFree( fx_d );
	cudaFree( fy_d );
	cudaFree( etm_d );
	cudaFree( qxm_d );
	cudaFree( qym_d );
}
