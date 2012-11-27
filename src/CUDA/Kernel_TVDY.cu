// ============================================================================================================	//
//																												//
//											TVDY_delta_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDY_delta_kernel(	const bool* iact, const float* etl, const float* qxl, const float* qyl,
									float* detm1, float* dqxm1, float* dqym1 )
{
	// Element index
	int J =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	int JM1 = J - gridDim.y*blockDim.y;

	// Shared array index
	int J_s = threadIdx.x + threadIdx.y*blockDim.x + threadIdx.y;

	// Allocate shared memory array
	extern __shared__ int act_s[];

	// Each thread loads one element of the shared array (type cast to int to avoid bank conflicts)
	act_s[J_s+1] = int( iact[J] );

	// Load 'halo' cells into shared array
	if( threadIdx.x == 0 && blockIdx.x != 0 )
		act_s[J_s] = int( iact[JM1] );

    // Synchronize to make sure all the elements are loaded
    __syncthreads();

	// Ignore the first column and the first and last rows
	if( (blockIdx.x == 0 && threadIdx.x == 0) ||
		(blockIdx.y == 0 && threadIdx.y == 0) ||
		(blockIdx.y == gridDim.y-1 && threadIdx.y == blockDim.y-1) )
	{	}
	else if( act_s[J_s+1] && act_s[J_s] )
	{
		detm1[J] = etl[J] - etl[JM1];
		dqxm1[J] = qxl[J] - qxl[JM1];
		dqym1[J] = qyl[J] - qyl[JM1];
	}
}



// ============================================================================================================	//
//																												//
//											TVDY_grad_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDY_gradient_kernel(	const float DTDX, const bool* iact, const float* H, const float* etl,
										const float* qyl, const float* detm1, const float* dqxm1,
										const float* dqym1, float* gplus, float* gminus )
{
	// Element index
	int J =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*gridDim.y*blockDim.y + threadIdx.y;

	int JM1 = J - gridDim.y*blockDim.y;
	int JP1 = J + gridDim.y*blockDim.y;

	// Shared array index
	int J_s = threadIdx.x + threadIdx.y*blockDim.x + 2*threadIdx.y;

	// Allocate shared memory array
	extern __shared__ int act_s[];

	// Each thread loads one element of the shared array (type cast to int to avoid bank conflicts)
	act_s[J_s+1] = int( iact[J] );

	// Load 'halo' cells into shared array
	if( threadIdx.x == 0 && blockIdx.x != 0 )
		act_s[J_s] = int( iact[JM1] );

	if( threadIdx.x == blockDim.x-1 && blockIdx.x != gridDim.x-1 )
		act_s[J_s+2] = int( iact[JP1] );


    // Synchronize to make sure all the elements are loaded
    __syncthreads();

	// Ignore first and last rows
	if( (blockIdx.y == 0 && threadIdx.y == 0) ||
		(blockIdx.y == gridDim.y-1 && threadIdx.y == blockDim.y-1) )
	{	}
	else if( act_s[J_s+1] )
	{
		float rplus = 1.0f;
		float rminus = 1.0f;

		if( (blockIdx.x == 0 && threadIdx.x == 0) ||
			(blockIdx.x == gridDim.x-1 && threadIdx.x == blockDim.x-1) ) // First and last columns
		{	}
		else if( act_s[J_s] && act_s[J_s+2] )
		{
			float ttmp = detm1[J]*detm1[JP1] + dqxm1[J]*dqxm1[JP1] + dqym1[J]*dqym1[JP1];

			if( blockIdx.x == 0 && threadIdx.x == 1 ) // Second column
			{	}
			else
			{
				rminus = ttmp / ( 1.0E-15f + detm1[J]*detm1[J] + dqxm1[J]*dqxm1[J] + dqym1[J]*dqym1[J]);
			}

			if( blockIdx.x == gridDim.x-1 && threadIdx.x == blockDim.x-2  ) // Second to last column
			{	}
			else
			{
				rplus = ttmp / ( 1.0E-15f + detm1[JP1]*detm1[JP1] + dqxm1[JP1]*dqxm1[JP1] + dqym1[JP1]*dqym1[JP1]);
			}
		}

		float dptmp = H[J] + etl[J];
		float courant = DTDX * ( fabsf(qyl[J]/dptmp) + sqrtf(9.81f*dptmp) );
		float ttmp = 0.125f;

		if( courant < 0.5f )
			ttmp = 0.5f * courant * (1.0f - courant);

		gplus[J] = ttmp * (1.0f - max( 0.0f, min(2.0f * rplus, 1.0f) ));
		gminus[J] = ttmp * (1.0f - max( 0.0f, min(2.0f * rminus, 1.0f) ));
	}
}




// ============================================================================================================	//
//																												//
//											TVDY_diff_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDY_diffusion_kernel(	const bool* iact, const float* detm1, const float* dqxm1,
										const float* dqym1, const float* gplus, const float* gminus,
										float* etl, float* qxl, float* qyl )
{
	// Element index
	int J =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	int JM1 = J - gridDim.y*blockDim.y;


	// Shared array index
	int J_s = threadIdx.x + threadIdx.y*blockDim.x + threadIdx.y;

	// Allocate shared memory array
	extern __shared__ int act_s[];

	// Each thread loads one element of the shared array (type cast to int to avoid bank conflicts)
	act_s[J_s+1] = int( iact[J] );

	// Load 'halo' cells into shared array
	if( threadIdx.x == 0 && blockIdx.x != 0 )
		act_s[J_s] = int( iact[JM1] );

    // Synchronize to make sure all the elements are loaded
    __syncthreads();

    // Ignore the first column and the first and last rows
    if( (blockIdx.x == 0 && threadIdx.x == 0) ||
    	(blockIdx.y == 0 && threadIdx.y == 0) ||
    	(blockIdx.y == gridDim.y-1 && threadIdx.y == blockDim.y-1) )
	{	}
	else if( act_s[J_s+1] && act_s[J_s] )
	{
		float ttmp = gplus[JM1] + gminus[J];
		etl[J] = ttmp * detm1[J];
		qxl[J] = ttmp * dqxm1[J];
		qyl[J] = ttmp * dqym1[J];
	}
    else /////
    {
    	etl[J] = 0.0f;
    	qxl[J] = 0.0f;
    	qyl[J] = 0.0f;
    }
}


// ============================================================================================================	//
//																												//
//											TVDY_post_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDY_post_kernel(	const bool* IWET, const bool* iact, const float* etl, const float* qxl,
									const float* qyl, float* etu, float* qxu, float* qyu )
{
	// Element index
	int J =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;

	int JP1 = J + gridDim.y*blockDim.y;

	// Ignore first and last rows and first and last columns
	if( (threadIdx.y == 0 && blockIdx.y == 0) ||
		(threadIdx.y == blockDim.y-1 && blockIdx.y == gridDim.y-1) ||
		(threadIdx.x == 0 && blockIdx.x == 0) ||
		(threadIdx.x == blockDim.x-1 && blockIdx.x == gridDim.x-1) )
	{	}
	else if( IWET[J] && iact[J] )
	{
		etu[J] = etu[J] + etl[JP1] - etl[J];
		qxu[J] = qxu[J] + qxl[JP1] - qxl[J];
		qyu[J] = qyu[J] + qyl[JP1] - qyl[J];
	}
}
