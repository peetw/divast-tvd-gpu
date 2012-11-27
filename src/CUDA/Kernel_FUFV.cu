__global__ void kernelFUFV(	const bool* iact, const float* H, const float* et, const float* qx, const float* qy,
							float* fx, float* fy, const unsigned int k, const unsigned int N )
{
	// Element index
	unsigned int indx =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y +
						blockIdx.y*blockDim.y + threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Calculate fx and fy (ignore first and last columns)
	if( (blockIdx.x == 0 && threadIdx.x == 0 && k == 0) ||
		(blockIdx.x == gridDim.x-1 && threadIdx.x == blockDim.x-1 && k == N) )
	{	}
	else if( iact[indx] )
	{
		float qxtmp = qx[indx];
		float u = qxtmp / (H[indx] + et[indx]);
		fx[indx] = qxtmp * u;
		fy[indx] = qy[indx] * u;
	}
	else
	{
		fy[indx] = 0.0; /////
	}
}
