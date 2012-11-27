__global__ void kernelActiveCellsTimeStep(	const float PRESET, const bool* IALL, const float* H, const float* etu,
											const float* qxu, const float* qyu, bool* iact, float* vel )
{
	// Element index
	unsigned int I =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
						threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Determine if cell is active and calculate magnitude of velocity
	if( IALL[I] )
	{
		bool wet = (H[I] + etu[I] > PRESET);

		iact[I] = wet;
		vel[I] = (wet) ? sqrt(9.81f*dp) + sqrt(powf(qxu[I],2) + powf(qyu[I],2)) / dp : 0.0f;
	}
}
