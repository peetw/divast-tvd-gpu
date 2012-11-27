__global__ void kernelTimeStep(	const bool* iact, const float* H, const float* etu,
								const float* qxu, const float* qyu, float* uvmax )
{
	// Element index
	unsigned int I =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
						threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	// Calculate
	if( iact[I] )
	{
		float ttmp = H[I] + etu[I];
		uvmax[I] = sqrt(9.81f*ttmp) + sqrt( powf(qxu[I],2) + powf(qyu[I],2) ) / ttmp;
	}
	else
	{
		uvmax[I] = 0.0f;
	}
}
