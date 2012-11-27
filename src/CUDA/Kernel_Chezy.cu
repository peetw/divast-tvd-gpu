__global__ void kernelChezy( 	const int NFLCHZ, const bool* iact, const float* VARCHZ, const float* H,
								const float* et, const float* qx, const float* qy, float* chz )
{
	// Element index
	unsigned int I =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y +
						blockIdx.y*blockDim.y + threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;


	// MANNING FORMULA
	if( NFLCHZ == 2 && iact[I] )
	{
		chz[I] = powf((H[I] + et[I]),0.166667) / VARCHZ[I];
	}

	// COLEBROOK-WHITE FORMULA
	if( NFLCHZ == 3 && iact[I] )
	{
		float re = 4.0 * sqrtf(powf(qx[I],2) + powf(qy[I],2)) / 1.30E-6;

		if( re < 500.0 )
			re = 500.0;

		volatile float ttmp = VARCHZ[I] / ((H[I] + et[I]) * 12.0);
		float chztmp = -18.0 * log10(ttmp);

		float chzold = chztmp;

		chztmp = -18.0 * log10(ttmp + 5.0 * chzold / (re*18.0));

		while( fabsf( chztmp - chzold ) > 0.5 )
		{
			chzold = chztmp;
			chztmp = -18.0 * log10(ttmp + 5.0 * chzold / (re*18.0));
		}

		chz[I] = chztmp;
	}
}
