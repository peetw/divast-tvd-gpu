#include "Header_CU.h"

void driverHYDMODX(	const dim3 GRID, const dim3 BLOCK, const int NFLCHZ, const float PRESET, const float DPMIN,
					const float PRESES, const float SSLOPE, const float dt, const float DX,
					const float ANGLAT, const float BETA, const bool* IWET_d, const bool* IALL_d,
					const float* H_d, const float* etl_d, const float* VARCHZ_d, const float* qm_d,
					bool* iact_d, float* qxl_d, float* qyl_d, float* chz_d, float* fx_d, float* fy_d,
					float* ettmp_d, float* qxtmp_d, float* qytmp_d,
					float* etu_d, float* qxu_d, float* qyu_d )
{
	// Get available memory
	size_t free, total;
	cuMemGetInfo(&free, &total);
	if( free <= 0)
	{
		printf("\n\n***DEVICE ERROR: NO FREE MEMORY. HYDMODX TERMINATING***\n\n");
		return;
	}

	// Check if there is enough free memory on the device (50MB has to be kept free)
	float mem_check = (free - 50*1024*1024);

	if (mem_check > 1.0)
	{
		// Calculate constants
		const float DTDX = dt / DX;
		const float HDT = 0.5 * dt;
		const float HDTDXG = 0.5 * DTDX * 9.81;
		const float DTDXBETA = DTDX * BETA;
		const float DTG = dt * 9.81;
		const float DTCORI = dt * 3.1415926 * sin( ANGLAT * (3.1415926 / 180.0) ) / 21600.0;
		const float DET = SSLOPE * DX;


		//==================================================================//
		//																	//
		//				HYDMODX_Predictor_Drying							//
		//																	//
		//==================================================================//

		// Launch kernel
		HYDMODX_Predictor_Drying<<< GRID, BLOCK >>>( PRESET, IALL_d, H_d, etl_d, iact_d, qxl_d, qyl_d );
		checkCUDAError( "HYDMODXPredDrying kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Predictor_Interface							//
		//																	//
		//==================================================================//

		// Launch kernel
		HYDMODX_Predictor_Interface<<< GRID, BLOCK >>>(	IWET_d, iact_d, qxl_d );
		checkCUDAError( "HYDMODXPredInter kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Predictor_Chezy								//
		//																	//
		//==================================================================//

		// Only calculate CHZ if NFLCHZ != 1
		if( NFLCHZ != 1 )
		{
			// Launch kernel
			kernelChezy<<< GRID, BLOCK >>>( NFLCHZ, iact_d, VARCHZ_d, H_d, etl_d, qxl_d, qyl_d, chz_d );
			checkCUDAError( "HYDMODXPredChezy kernel" );
		}


		//==================================================================//
		//																	//
		//				HYDMODX_Predictor_FUFV								//
		//																	//
		//==================================================================//

		// Launch kernel
		kernelFUFV<<< GRID, BLOCK >>>( iact_d, H_d, etl_d, qxl_d, qyl_d, fx_d, fy_d );
		checkCUDAError( "HYDMODXPredFUFV kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Predictor									//
		//																	//
		//==================================================================//

		// Launch kernel
		if( NFLCHZ == 1 )
		{
			HYDMODX_Predictor<<< GRID, BLOCK >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI,
													DET, IWET_d, iact_d, H_d, VARCHZ_d, fx_d, fy_d, qm_d,
													etl_d, qxl_d, qyl_d, ettmp_d, qxtmp_d, qytmp_d );
			checkCUDAError( "HYDMODXPred kernel" );
		}
		else
		{
			HYDMODX_Predictor<<< GRID, BLOCK >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI,
													DET, IWET_d, iact_d, H_d, chz_d, fx_d, fy_d, qm_d,
													etl_d, qxl_d, qyl_d, ettmp_d, qxtmp_d, qytmp_d );
			checkCUDAError( "HYDMODXPred kernel" );
		}


		//==================================================================//
		//																	//
		//				HYDMODX_Corrector_Drying							//
		//																	//
		//==================================================================//

		// Launch kernel
		HYDMODX_Corrector_Drying<<< GRID, BLOCK >>>(	DPMIN, IWET_d, IALL_d, H_d, etl_d, qxl_d, qyl_d, iact_d,
														ettmp_d, qxtmp_d, qytmp_d );
		checkCUDAError( "HYDMODXCorrectorDrying kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Corrector_Interface							//
		//																	//
		//==================================================================//

		// Launch kernel
		HYDMODX_Corrector_Interface<<< GRID, BLOCK >>>(	IWET_d, iact_d, qxtmp_d );
		checkCUDAError( "HYDMODXCorrectorInterface kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Corrector_Chezy								//
		//																	//
		//==================================================================//

		// Only calculate CHZ if NFLCHZ != 1
		if( NFLCHZ != 1 )
		{
			// Launch kernel
			kernelChezy<<< GRID, BLOCK >>>( NFLCHZ, iact_d, VARCHZ_d, H_d, ettmp_d, qxtmp_d, qytmp_d, chz_d );
			checkCUDAError( "HYDMODXCorrectorChezy kernel" );
		}


		//==================================================================//
		//																	//
		//				HYDMODX_Corrector_FUFV								//
		//																	//
		//==================================================================//

		// Launch kernel
		kernelFUFV<<< GRID, BLOCK >>>( iact_d, H_d, ettmp_d, qxtmp_d, qytmp_d, fx_d, fy_d );
		checkCUDAError( "HYDMODXCorrectorFUFV kernel" );


		//==================================================================//
		//																	//
		//				HYDMODX_Corrector									//
		//																	//
		//==================================================================//

		// Launch kernel
		if( NFLCHZ == 1 )
		{
			HYDMODX_Corrector<<< GRID, BLOCK >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI, DET,
													IWET_d, iact_d, H_d, VARCHZ_d, fx_d, fy_d, qm_d, etl_d,
													qxl_d, qyl_d, ettmp_d, qxtmp_d, qytmp_d, etu_d, qxu_d, qyu_d );
			checkCUDAError( "HYDMODXCorrector kernel" );
		}
		else
		{
			HYDMODX_Corrector<<< GRID, BLOCK >>>(	PRESES, DTDX, HDT, HDTDXG, DTDXBETA, DTG, DTCORI, DET,
													IWET_d, iact_d, H_d, chz_d, fx_d, fy_d, qm_d, etl_d,
													qxl_d, qyl_d, ettmp_d, qxtmp_d, qytmp_d, etu_d, qxu_d, qyu_d );
			checkCUDAError( "HYDMODXCorrector kernel" );
		}
	}
	else
	{
		printf("\n\n***DEVICE ERROR: INSUFFICIENT FREE MEMORY. HYDMODX TERMINATING***\n\n");
	}
}
