// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//										HYDMODX_Predictor_Drying												//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //
__global__ void HYDMODX_Predictor_Drying(	const float PRESET, const bool* IALL, const float* H, const float* etl,
											bool* iact, float* qxl, float* qyl )
{
	// Element index
	int I = blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Determine if cell is active
	if( IALL[I] )
	{
		float dptmp = H[I] + etl[I];

		if( dptmp > PRESET )
		{
			iact[I] = true;
		}
		else
		{
			iact[I] = false; /////
			qxl[I] = 0.0;
			qyl[I] = 0.0;
		}
	}
}



// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//											HYDMODX_Predictor_Interface											//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //

__global__ void HYDMODX_Predictor_Interface( const bool* IWET, const bool* iact, float* qxl )
{
	// Element index
	int I = blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Ignore the first and last rows
	if( (threadIdx.y == 0 && blockIdx.y == 0) || (threadIdx.y == blockDim.y-1 && blockIdx.y == gridDim.y-1) )
	{	}
	else if( IWET[I] && iact[I] && (!iact[I-1] || !iact[I+1]) )
	{
		qxl[I] = 0.0;	// !THE VELOCITY AT WET/DRY INTERFACE SHOULD BE ZERO
	}
}


// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//											HYDMODX_Predictor													//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //
__global__ void HYDMODX_Predictor(	const float PRESES, const float DTDX, const float HDT, const float HDTDXG,
									const float DTDXBETA, const float DTG, const float DTCORI, const float DET,
									const bool* IWET, const bool* iact, const float* H,	const float* chz,
									const float* fx, const float* fy, const float* qm,
									const float* etl, const float* qxl, const float* qyl,
									float* etm, float* qxm, float* qym,
									const unsigned int k, const unsigned int N )
{
	// Element index
	volatile int I = 	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
						threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Ignore first and last rows and first and last columns
	if( (threadIdx.y == 0 && blockIdx.y == 0) ||
		(threadIdx.y == blockDim.y-1 && blockIdx.y == gridDim.y-1) ||
		(threadIdx.x == 0 && blockIdx.x == 0 && k == 0) ||
		(threadIdx.x == blockDim.x-1 && blockIdx.x == gridDim.x-1 && k == N) )
	{	}
	else if( IWET[I] )
	{
		volatile float qxltmp = qxl[I];
		volatile float etltmp = etl[I];

		if( iact[I] )	// Active cells
		{
			volatile float qyltmp = qyl[I];

			if( iact[I-1] && iact[I+1] )
			{
				volatile float ttmp = etl[I+1];

				volatile float dptmp = H[I] + etltmp;
				volatile float dptmpP1 = H[I+1] + ttmp;

				ttmp = ttmp - etltmp;

				volatile float qxmtmp = qxltmp - DTDXBETA*(fx[I+1] - fx[I]) + DTCORI*qyltmp;

				if( (dptmp < PRESES || dptmpP1 < PRESES) && (fabsf(ttmp) > DET) )
				{
					qxmtmp = qxmtmp - HDTDXG * (dptmp + dptmpP1) * copysignf(DET,ttmp);
				}
				else
				{
					qxmtmp = qxmtmp - HDTDXG * (dptmp + dptmpP1) * ttmp;
				}

				ttmp = DTG * sqrtf(powf(qxltmp,2) + powf(qyltmp,2)) / powf((dptmp*chz[I]),2);

				if( ttmp < 0.3 )
				{
					qxm[I] = qxmtmp - ttmp*qxltmp;		// EXPLICIT SCHEME FOR BED FRICTION TERM
				}
				else
				{
					qxm[I] = qxmtmp / (1.0+ttmp);		// IMPLICIT SCHEME FOR BED FRICTION TERM
				}
			}
			else
			{
				qxm[I] = 0.0;
			}

			qym[I] = qyltmp - DTDXBETA*(fy[I+1] - fy[I]);
			etm[I] = etltmp - DTDX*(qxl[I+1] - qxltmp) + HDT*qm[I];
		}
		else	// Inactive cells
		{
			etm[I] = etltmp - DTDX*(qxl[I+1] - qxltmp) + HDT*qm[I];
			qxm[I] = qxltmp;
			qym[I] = qyl[I];
		}
	}
}




// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//									HYDMODX_Corrector_Drying													//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //
__global__ void HYDMODX_Corrector_Drying( 	const float DPMIN, const bool* IWET, const bool* IALL,
											const float* H, const float* etl, const float* qxl, const float* qyl,
											bool* iact, float* etm, float* qxm, float* qym )
{
	// Element index
	int I = blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Boundary conditions
	if( !IWET[I] && IALL[I] )
	{
		etm[I] = etl[I];
		qxm[I] = qxl[I];
		qym[I] = qyl[I];
	}

	// Determine if cell is active
	if( IALL[I] )
	{
		float dptmp = H[I] + etm[I];

		if( iact[I] && (dptmp < DPMIN) )
		{
			iact[I] = false;
			qxm[I] = 0.0;
			qym[I] = 0.0;
		}
	}
}



// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//									HYDMODX_Corrector_Interface													//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //
__global__ void HYDMODX_Corrector_Interface( const bool* IWET, const bool* iact, float* qxm )
{
	// Element index
	int I = blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Ignore the first and last rows
	if( (threadIdx.y == 0 && blockIdx.y == 0) ||
		(threadIdx.y == blockDim.y-1 && blockIdx.y == gridDim.y-1) )
	{	}
	else if( IWET[I] && iact[I] && (!iact[I-1] || !iact[I+1]) )
	{
		qxm[I] = 0.0;	// !THE VELOCITY AT WET/DRY INTERFACE SHOULD BE ZERO
	}
}



// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//									HYDMODX_Corrector															//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //
__global__ void HYDMODX_Corrector(	const float PRESES, const float DTDX, const float HDT, const float HDTDXG,
									const float DTDXBETA, const float DTG, const float DTCORI, const float DET,
									const bool* IWET, const bool* iact, const float* H, const float* chz,
									const float* fx, const float* fy, const float* qm,
									const float* etl, const float* qxl, const float* qyl,
									const float* etm, const float* qxm, const float* qym,
									float* etu, float* qxu, float* qyu,
									const unsigned int k, const unsigned int N )
{
	// Element index
	volatile int I = 	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
						threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Ignore first and last rows and first and last columns
	if( (threadIdx.y == 0 && blockIdx.y == 0) ||
		(threadIdx.y == blockDim.y-1 && blockIdx.y == gridDim.y-1) ||
		(threadIdx.x == 0 && blockIdx.x == 0 && k == 0) ||
		(threadIdx.x == blockDim.x-1 && blockIdx.x == gridDim.x-1 && k == N) )
	{	}
	else if( IWET[I] )
	{
		volatile float qxmtmp = qxm[I];

		if( iact[I] )	// Active cells
		{
			volatile float etmtmp = etm[I];
			volatile float qymtmp = qym[I];
			volatile float qxutmp;

			if( iact[I-1] && iact[I+1] )
			{
				volatile float ttmp = etm[I-1];

				volatile float dptmp = H[I] + etmtmp;
				volatile float dptmpM1 = H[I-1] + ttmp;

				ttmp = etmtmp - ttmp;

				qxutmp = qxl[I] - DTDXBETA*(fx[I]-fx[I-1]) + DTCORI*qymtmp;

				if( (dptmp < PRESES || dptmpM1 < PRESES) && (fabsf(ttmp) > DET) )
				{
					qxutmp = qxutmp - HDTDXG * (dptmp + dptmpM1) * copysignf(DET,ttmp);
				}
				else
				{
					qxutmp = qxutmp - HDTDXG * (dptmp + dptmpM1) * ttmp;
				}

				ttmp = DTG * sqrtf(powf(qxmtmp,2) + powf(qymtmp,2)) / powf((dptmp*chz[I]),2);

				if( ttmp < 0.3 )
				{
					qxutmp = qxutmp - ttmp*qxmtmp;		// EXPLICIT SCHEME FOR BED FRICTION TERM
				}
				else
				{
					qxutmp = qxutmp / (1.0+ttmp);		// IMPLICIT SCHEME FOR BED FRICTION TERM
				}
			}
			else
			{
				qxutmp = 0.0;
			}

			qxu[I] = 0.5 * ( qxmtmp + qxutmp );
			qyu[I] = 0.5 * ( qymtmp + qyl[I] - DTDXBETA * (fy[I] - fy[I-1]) );
			etu[I] = 0.5 * ( etmtmp + etl[I] - DTDX * (qxmtmp - qxm[I-1]) + HDT * qm[I] );
		}
		else	// Inactive cells
		{
			etu[I] = 0.5 * ( etm[I] + etl[I] - DTDX * (qxmtmp - qxm[I-1]) + HDT * qm[I] );
			qxu[I] = 0.5 * ( qxmtmp + qxl[I] );
			qyu[I] = 0.5 * ( qym[I] + qyl[I] );
		}
	}
}
