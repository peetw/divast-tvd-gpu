__global__ void kernelReset( const bool* IALL, const float* etu, const float* qxu, const float* qyu,
							float* etl, float* qxl, float* qyl )
{
	// Element index
	unsigned int I =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
						threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Reset variables
	if( IALL[I] )
	{
		etl[I] = etu[I];
		qxl[I] = qxu[I];
		qyl[I] = qyu[I];
	}
}
