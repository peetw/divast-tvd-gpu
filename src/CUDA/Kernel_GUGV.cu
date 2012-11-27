__global__ void kernelGUGV(	const bool* iact, const float* H, const float* et, const float* qx, const float* qy,
							float* gx, float* gy)
{
	// Element index
	unsigned int indx =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y +
						blockIdx.y*blockDim.y + threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Calculate gx and gy (ignore first and last rows)
	if( (blockIdx.y == 0 && threadIdx.y == 0) ||
		(blockIdx.y == gridDim.y-1 && threadIdx.y == blockDim.y-1) )
	{
//		gx[indx] = 0.0;
//		gy[indx] = 0.0;
	}
	else if( iact[indx] )
	{
		float qytmp = qy[indx];
		float v = qytmp / (H[indx] + et[indx]);
		gx[indx] = qx[indx] * v;
		gy[indx] = qytmp * v;
	}
//	else
//	{
//		gx[indx] = 0.0;
//		gy[indx] = 0.0;
//	}
}
