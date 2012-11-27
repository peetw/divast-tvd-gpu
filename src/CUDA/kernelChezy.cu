__global__ void kernelChezy( 	const int NFLCHZ, const bool* iact, const float* VARCHZ, const float* H,
								const float* et, const float* qx, const float* qy, float* chz )
{
	// Element index
	unsigned int I = blockIdx.x*blockDim.x*blockDim.y*gridDim.y +
					 blockIdx.y*blockDim.y + threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;


	// MANNING FORMULA
	if( NFLCHZ == 2 && iact[I] )
	{
		chz[I] = powf((H[I] + et[I]),0.166667f) / VARCHZ[I];
	}

	// COLEBROOK-WHITE FORMULA
	if( NFLCHZ == 3 && iact[I] )
	{
		float re = 4.0f * sqrtf(powf(qx[I],2) + powf(qy[I],2)) / 1.30E-6f;

		if( re < 500.0f )
			re = 500.0f;

		float ttmp = VARCHZ[I] / ((H[I] + et[I]) * 12.0f);
		float chztmp = -18.0f * log10f(ttmp);

		float chzold = chztmp;

		chztmp = -18.0f * log10f(ttmp + 5.0f * chzold / (re*18.0f));

		while( fabsf( chztmp - chzold ) > 0.5f )
		{
			chzold = chztmp;
			chztmp = -18.0f * log10f(ttmp + 5.0f * chzold / (re*18.0f));
		}

		chz[I] = chztmp;
	}
}
