// ============================================================================================================	//
//																												//
//											TVDX_delta_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDX_delta_kernel(	const bool* iact, const float* etl, const float* qxl, const float* qyl,
									float* detm1, float* dqxm1, float* dqym1,
									const unsigned int address, const unsigned int k, const unsigned int N )
{
	// Element index
	int indx =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
				threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;
	int indxM1 = indx - 1;
	int I = indx + address;

	// Shared array index
	int I_s = threadIdx.x*blockDim.y + threadIdx.x + threadIdx.y;

	// Allocate shared memory array
	extern __shared__ int act_s[];

	// Each thread loads one element of the shared array
	act_s[I_s+1] = int( iact[indx] );

	// Load 'halo' cells into shared array
	if( threadIdx.y == 0 && blockIdx.y != 0 )
		act_s[I_s] = int( iact[indxM1] );

    // Synchronize to make sure all the elements are loaded into shared array
    __syncthreads();

	// Ignore the first row and the first and last columns
	if( (blockIdx.y == 0 && threadIdx.y == 0) ||
		(blockIdx.x == 0 && threadIdx.x == 0 && k == 0) ||
		(blockIdx.x == gridDim.x-1 && threadIdx.x == blockDim.x-1 && k == N) )
	{	}
	else if( act_s[I_s+1] && act_s[I_s] )	// (iact[indx] && iact[indx-1])
	{
		detm1[I] = etl[indx] - etl[indxM1];
		dqxm1[I] = qxl[indx] - qxl[indxM1];
		dqym1[I] = qyl[indx] - qyl[indxM1];
	}
}



// ============================================================================================================	//
//																												//
//											TVDX_grad_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDX_gradient_kernel(	const float DTDX, const bool* iact, const float* H, const float* etl,
										const float* qxl, const float* detm1, const float* dqxm1,
										const float* dqym1, float* gplus, float* gminus,
										const unsigned int address, const unsigned int k, const unsigned int N )
{
	// Element index
	int indx =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
				threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;
	int I = indx + address;
	int IP1 = I + 1;

	// Shared array index
	int I_s = threadIdx.x*blockDim.y + 2*threadIdx.x + threadIdx.y;

	// Allocate shared memory array
	extern __shared__ int act_s[];

	// Each thread loads one element of the shared array (type cast to int to avoid bank conflicts)
	act_s[I_s+1] = int( iact[indx] );

	// Load 'halo' cells into shared array
	if( threadIdx.y == 0 && blockIdx.y != 0 )
		act_s[I_s] = int( iact[indx-1] );

	if( threadIdx.y == blockDim.y-1 && blockIdx.y != gridDim.y-1 )
		act_s[I_s+2] = int( iact[indx+1] );

    // Synchronize to make sure all the elements are loaded into shared array
    __syncthreads();

	// Ignore first and last columns
	if( (k == 0 && blockIdx.x == 0 && threadIdx.x == 0) ||
		(k == N && blockIdx.x == gridDim.x-1 && threadIdx.x == blockDim.x-1) )
	{	}
	else if( act_s[I_s+1] )	// (iact[indx])
	{
		float rplus = 1.0f;
		float rminus = 1.0f;

		if( (blockIdx.y == 0 && threadIdx.y == 0) ||
			(blockIdx.y == gridDim.y-1 && threadIdx.y == blockDim.y-1) ) // First and last rows
		{	}
		else if( act_s[I_s] && act_s[I_s+2] )	// (iact[indx-1] && iact[indx+1])
		{
			float ttmp = detm1[I]*detm1[IP1] + dqxm1[I]*dqxm1[IP1] + dqym1[I]*dqym1[IP1];

			if( blockIdx.y == 0 && threadIdx.y == 1 ) // Second row
			{	}
			else
			{
				rminus = ttmp / ( 1.0E-15f + detm1[I]*detm1[I] + dqxm1[I]*dqxm1[I] + dqym1[I]*dqym1[I]);
			}

			if( blockIdx.y == gridDim.y-1 && threadIdx.y == blockDim.y-2  ) // Second to last row
			{	}
			else
			{
				rplus = ttmp / ( 1.0E-15f + detm1[IP1]*detm1[IP1] + dqxm1[IP1]*dqxm1[IP1] + dqym1[IP1]*dqym1[IP1]);
			}
		}

		float dptmp = H[indx] + etl[indx];
		float courant = DTDX * ( fabsf(qxl[indx]/dptmp) + sqrtf(9.81f*dptmp) );
		float ttmp = 0.125f;

		if( courant < 0.5f )
			ttmp = 0.5f * courant * (1.0f - courant);

		gplus[indx] = ttmp * (1.0f - max( 0.0f, min(2.0f * rplus, 1.0f) ));
		gminus[indx] = ttmp * (1.0f - max( 0.0f, min(2.0f * rminus, 1.0f) ));
	}
}



// ============================================================================================================	//
//																												//
//											TVDX_diff_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDX_diffusion_kernel(	const bool* iact, const float* detm1, const float* dqxm1,
										const float* dqym1, const float* gplus, const float* gminus,
										float* etl, float* qxl, float* qyl,
										const unsigned int address, const unsigned int k, const unsigned int N )
{
	// Element index
	int indx =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
				threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;
	int I = indx + address;

	// Shared array index
	int I_s = threadIdx.x*blockDim.y + threadIdx.x + threadIdx.y;

	// Allocate shared memory array
	extern __shared__ int act_s[];

	// Each thread loads one element of the shared array (type cast to int to avoid bank conflicts)
	act_s[I_s+1] = int( iact[indx] );

	// Load 'halo' cells into shared array
	if( threadIdx.y == 0 && blockIdx.y != 0 )
		act_s[I_s] = int( iact[indx-1] );

    // Synchronize to make sure all the elements are loaded into shared array
    __syncthreads();

	// Ignore first row and first and last columns
    if( (blockIdx.y == 0 && threadIdx.y == 0) ||
    	(blockIdx.x == 0 && threadIdx.x == 0 && k == 0) ||
    	(blockIdx.x == gridDim.x-1 && threadIdx.x == blockDim.x-1 && k == N) )
	{	}
    else if( act_s[I_s+1] && act_s[I_s] )	// (iact[indx] && iact[indx-1])
	{
		float ttmp = gplus[indx-1] + gminus[indx];
		etl[I] = ttmp * detm1[indx];
		qxl[I] = ttmp * dqxm1[indx];
		qyl[I] = ttmp * dqym1[indx];
	}
    else /////
    {
    	etl[I] = 0.0f;
    	qxl[I] = 0.0f;
    	qyl[I] = 0.0f;
    }
}



// ============================================================================================================	//
//																												//
//											TVDX_post_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDX_post_kernel(	const bool* IWET, const bool* iact, const float* etl, const float* qxl,
									const float* qyl, float* etu, float* qxu, float* qyu,
									const unsigned int k, const unsigned int N )
{
	// Element index
	int I =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;
	int IP1 = I + 1;

	// Ignore first and last rows and first and last columns
	if( (threadIdx.y == 0 && blockIdx.y == 0) ||
		(threadIdx.y == blockDim.y-1 && blockIdx.y == gridDim.y-1) ||
		(threadIdx.x == 0 && blockIdx.x == 0 && k == 0) ||
		(threadIdx.x == blockDim.x-1 && blockIdx.x == gridDim.x-1 && k == N) )
	{	}
	else if( IWET[I] && iact[I] )
	{
		etu[I] = etu[I] + etl[IP1] - etl[I];
		qxu[I] = qxu[I] + qxl[IP1] - qxl[I];
		qyu[I] = qyu[I] + qyl[IP1] - qyl[I];
	}
}
