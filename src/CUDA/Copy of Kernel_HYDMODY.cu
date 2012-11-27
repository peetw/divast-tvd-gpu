// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//										HYDMODY_Predictor_Drying												//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //
__global__ void HYDMODY_Predictor_Drying(	const float PRESET, const bool* IALL, const float* H, const float* etl,
											bool* iact, float* qxl, float* qyl )
{
	// Element index
	int J = blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Determine if cell is active
	if( IALL[J] )
	{
		float dptmp = H[J] + etl[J];

		if( dptmp > PRESET )
		{
			iact[J] = true;
		}
		else
		{
			iact[J] = false; /////
			qxl[J] = 0.0;
			qyl[J] = 0.0;
		}
	}
}



// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//											HYDMODY_Predictor_Interface											//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //

__global__ void HYDMODY_Predictor_Interface(	const bool* IWET, const bool* iact, float* qyl,
												const unsigned int k, const unsigned int N )
{
	// Element index
	int J = blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;
	int indx = J;
	int offset = gridDim.y*blockDim.y;

	if( k > 0 )
		indx = J + offset;

	// Ignore the first and last columns
	if( (threadIdx.x == 0 && blockIdx.x == 0 && k == 0) ||
		(threadIdx.x == blockDim.x-1 && blockIdx.x == gridDim.x-1 && k == N) )
	{	}
	else if( IWET[J] && iact[indx] && (!iact[indx-offset] || !iact[indx+offset]) )
	{
		qyl[J] = 0.0;	// !THE VELOCITY AT WET/DRY INTERFACE SHOULD BE ZERO
	}
}


// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//											HYDMODY_Predictor													//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //
__global__ void HYDMODY_Predictor(	const float PRESES, const float DTDX, const float HDT, const float HDTDXG,
									const float DTDXBETA, const float DTG, const float DTCORI, const float DET,
									const bool* IWET, const bool* iact, const float* H,	const float* chz,
									const float* gx, const float* gy, const float* qm,
									const float* etl, const float* qxl, const float* qyl,
									float* etm, float* qxm, float* qym,
									const unsigned int k, const unsigned int N )
{
	// Element index
	volatile int J = 	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
						threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;
	int indx = J;
	int offset = gridDim.y*blockDim.y;

	if( k > 0 )
		indx = J + offset;

	// Ignore first and last rows and first and last columns
	if( (threadIdx.y == 0 && blockIdx.y == 0) ||
		(threadIdx.y == blockDim.y-1 && blockIdx.y == gridDim.y-1) ||
		(threadIdx.x == 0 && blockIdx.x == 0 && k == 0) ||
		(threadIdx.x == blockDim.x-1 && blockIdx.x == gridDim.x-1 && k == N) )
	{	}
	else if( IWET[J] )
	{
		volatile float qyltmp = qyl[J];
		volatile float etltmp = etl[J];

		if( iact[indx] )	// Active cells
		{
			volatile float qxltmp = qxl[J];

			if( iact[indx-offset] && iact[indx+offset] )
			{
				volatile float ttmp = etl[J+offset];

				volatile float dptmp = H[J] + etltmp;
				volatile float dptmpP1 = H[J+offset] + ttmp;

				ttmp = ttmp - etltmp;

				volatile float qymtmp = qyltmp - DTDXBETA*(gy[J+offset] - gy[J]) - DTCORI*qxltmp;

				if( (dptmp < PRESES || dptmpP1 < PRESES) && (fabsf(ttmp) > DET) )
				{
					qymtmp = qymtmp - HDTDXG * (dptmp + dptmpP1) * copysignf(DET,ttmp);
				}
				else
				{
					qymtmp = qymtmp - HDTDXG * (dptmp + dptmpP1) * ttmp;
				}

				ttmp = DTG * sqrtf(powf(qxltmp,2) + powf(qyltmp,2)) / powf((dptmp*chz[J]),2);

				if( ttmp < 0.3 )
				{
					qym[J] = qymtmp - ttmp*qyltmp;		// EXPLICIT SCHEME FOR BED FRICTION TERM
				}
				else
				{
					qym[J] = qymtmp / (1.0+ttmp);		// IMPLICIT SCHEME FOR BED FRICTION TERM
				}
			}
			else
			{
				qym[J] = 0.0;
			}

			qxm[J] = qxltmp - DTDXBETA*(gx[J+offset] - gx[J]);
			etm[J] = etltmp - DTDX*(qyl[J+offset] - qyltmp) + HDT*qm[J];
		}
		else	// Inactive cells
		{
			etm[J] = etltmp - DTDX*(qyl[J+offset] - qyltmp) + HDT*qm[J];
			qym[J] = qyltmp;
			qxm[J] = qxl[J];
		}
	}
}















// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//									HYDMODY_Corrector_Drying													//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //
__global__ void HYDMODY_Corrector_Drying( 	const float DPMIN, const bool* IWET, const bool* IALL,
											const float* H, const float* etl, const float* qxl, const float* qyl,
											bool* iact, float* etm, float* qxm, float* qym )
{
	// Element index
	int J = blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Boundary conditions
	if( !IWET[J] && IALL[J] )
	{
		etm[J] = etl[J];
		qxm[J] = qxl[J];
		qym[J] = qyl[J];
	}

	// Determine if cell is active
	if( IALL[J] )
	{
		float dptmp = H[J] + etm[J];

		if( iact[J] && (dptmp < DPMIN) )
		{
			iact[J] = false;
			qxm[J] = 0.0;
			qym[J] = 0.0;
		}
	}
}



// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//									HYDMODY_Corrector_Interface													//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //
__global__ void HYDMODY_Corrector_Interface(	const bool* IWET, const bool* iact, float* qym,
												const unsigned int k, const unsigned int N )
{
	// Element index
	int J = blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;
	int indx = J;
	int offset = gridDim.y*blockDim.y;

	if( k > 0 )
		indx = J + offset;

	// Ignore the first and last columns
	if( (threadIdx.x == 0 && blockIdx.x == 0 && k == 0) ||
		(threadIdx.x == blockDim.x-1 && blockIdx.x == gridDim.x-1 && k == N) )
	{	}
	else if( IWET[J] && iact[indx] && (!iact[indx-offset] || !iact[indx+offset]) )
	{
		qym[J] = 0.0;	// !THE VELOCITY AT WET/DRY INTERFACE SHOULD BE ZERO
	}
}



// ============================================================================================================ //
// ============================================================================================================ //
//																												//
//									HYDMODY_Corrector															//
//																												//
// ============================================================================================================ //
// ============================================================================================================ //
__global__ void HYDMODY_Corrector(	const float PRESES, const float DTDX, const float HDT, const float HDTDXG,
									const float DTDXBETA, const float DTG, const float DTCORI, const float DET,
									const bool* IWET, const bool* iact, const float* H, const float* chz,
									const float* gx, const float* gy, const float* qm,
									const float* etl, const float* qxl, const float* qyl,
									const float* etm, const float* qxm, const float* qym,
									float* etu, float* qxu, float* qyu,
									const unsigned int k, const unsigned int N )
{
	// Element index
	volatile int J = 	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
						threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;
	int indx = J;
	int offset = gridDim.y*blockDim.y;
	int JM1 = J - offset;

	if( k > 0 )
	{
		indx = J + offset;
		JM1 = J;
	}

	// Ignore first and last rows and first and last columns
	if( (threadIdx.y == 0 && blockIdx.y == 0) ||
		(threadIdx.y == blockDim.y-1 && blockIdx.y == gridDim.y-1) ||
		(threadIdx.x == 0 && blockIdx.x == 0 && k == 0) ||
		(threadIdx.x == blockDim.x-1 && blockIdx.x == gridDim.x-1 && k == N) )
	{	}
	else if( IWET[J] )
	{
		volatile float qymtmp = qym[indx];

		if( iact[indx] )	// Active cells
		{
			volatile float etmtmp = etm[indx];
			volatile float qxmtmp = qxm[J];
			volatile float qyutmp;

			if( iact[indx-offset] && iact[indx+offset] )
			{
				volatile float ttmp = etm[JM1];

				volatile float dptmp = H[indx] + etmtmp;
				volatile float dptmpM1 = H[JM1] + ttmp;

				ttmp = etmtmp - ttmp;

				qyutmp = qyl[J] - DTDXBETA*(gy[indx]-gy[JM1]) - DTCORI*qxmtmp;

				if( (dptmp < PRESES || dptmpM1 < PRESES) && (fabsf(ttmp) > DET) )
				{
					qyutmp = qyutmp - HDTDXG * (dptmp + dptmpM1) * copysignf(DET,ttmp);
				}
				else
				{
					qyutmp = qyutmp - HDTDXG * (dptmp + dptmpM1) * ttmp;
				}

				ttmp = DTG * sqrtf(powf(qxmtmp,2) + powf(qymtmp,2)) / powf((dptmp*chz[J]),2);

				if( ttmp < 0.3 )
				{
					qyutmp = qyutmp - ttmp*qymtmp;		// EXPLICIT SCHEME FOR BED FRICTION TERM
				}
				else
				{
					qyutmp = qyutmp / (1.0+ttmp);		// IMPLICIT SCHEME FOR BED FRICTION TERM
				}
			}
			else
			{
				qyutmp = 0.0;
			}

			qyu[J] = 0.5 * ( qymtmp + qyutmp );
			qxu[J] = 0.5 * ( qxmtmp + qxl[J] - DTDXBETA * (gx[indx] - gx[JM1]) );
			etu[J] = 0.5 * ( etmtmp + etl[J] - DTDX * (qymtmp - qym[JM1]) + HDT * qm[J] );
		}
		else	// Inactive cells
		{
			etu[J] = 0.5 * ( etm[indx] + etl[J] - DTDX * (qymtmp - qym[JM1]) + HDT * qm[J] );
			qyu[J] = 0.5 * ( qymtmp + qyl[J] );
			qxu[J] = 0.5 * ( qxm[J] + qxl[J] );
		}
	}
}
