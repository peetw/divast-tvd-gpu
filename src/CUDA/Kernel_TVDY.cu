// ============================================================================================================	//
//																												//
//											TVDY_delta_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDY_delta_kernel(	const bool* iact, const float* etl, const float* qxl, const float* qyl,
									float* detm1, float* dqxm1, float* dqym1,
									const unsigned int address, const unsigned int k )
{
	// Element index
	int indx =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
				threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;
	int J = indx + gridDim.y*blockDim.y;
	int JM1 = indx;

	if( k == 0)
	{
		J = indx;
		JM1 = J - gridDim.y*blockDim.y;
	}

	indx = indx + address;

	// Shared array index
	int I_s = threadIdx.x + threadIdx.y*blockDim.x + threadIdx.y;

	// Allocate shared memory array
	extern __shared__ int act_s[];

	// Each thread loads one element of the shared array (type cast to int to avoid bank conflicts)
	act_s[I_s+1] = int( iact[J] );

	// Load 'halo' cells into shared array
	if( (threadIdx.x == 0 && blockIdx.x != 0) || (threadIdx.x == 0 && k != 0) )
		act_s[I_s] = int( iact[JM1] );

    // Synchronize to make sure all the elements are loaded
    __syncthreads();

	// Ignore the first column and the first and last rows
	if( (blockIdx.x == 0 && threadIdx.x == 0 && k == 0) ||
		(blockIdx.y == 0 && threadIdx.y == 0) ||
		(blockIdx.y == gridDim.y-1 && threadIdx.y == blockDim.y-1) )
	{	}
	else if( act_s[I_s+1] && act_s[I_s] )
	{
		detm1[indx] = etl[J] - etl[JM1];
		dqxm1[indx] = qxl[J] - qxl[JM1];
		dqym1[indx] = qyl[J] - qyl[JM1];
	}
}





// ============================================================================================================	//
//																												//
//											TVDY_grad_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDY_gradient_kernel(	const float DTDX, const bool* iact, const float* H, const float* etl,
										const float* qyl, const float* detm1, const float* dqxm1,
										const float* dqym1, float* gplus, float* gminus,
										const unsigned int address, const unsigned int k, const unsigned int N )
{
	// Element index
	int offset = gridDim.y*blockDim.y;
	int indx =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
				threadIdx.x*offset + threadIdx.y;
	int J = indx + address;
	int J_halo = indx;
	int JM1 = indx - offset;
	int JP1 = J + offset;
	int JP1_halo = indx + offset;

	if( k > 0)
	{
		J_halo = indx + offset;
		JM1 = indx;
		JP1_halo = indx + 2*offset;
	}

	// Shared array index
	int I_s = threadIdx.x + threadIdx.y*blockDim.x + 2*threadIdx.y;

	// Allocate shared memory array
	extern __shared__ int act_s[];

	// Each thread loads one element of the shared array (type cast to int to avoid bank conflicts)
	act_s[I_s+1] = int( iact[J_halo] );

	// Load 'halo' cells into shared array
	if( (threadIdx.x == 0 && blockIdx.x != 0) || (threadIdx.x == 0 && k != 0) )
		act_s[I_s] = int( iact[JM1] );

	if( (threadIdx.x == blockDim.x-1 && blockIdx.x != gridDim.x-1) ||(threadIdx.x == blockDim.x-1 && k != N) )
		act_s[I_s+2] = int( iact[JP1_halo] );


    // Synchronize to make sure all the elements are loaded
    __syncthreads();

	// Ignore first and last rows
	if( (blockIdx.y == 0 && threadIdx.y == 0) ||
		(blockIdx.y == gridDim.y-1 && threadIdx.y == blockDim.y-1) )
	{	}
	else if( act_s[I_s+1] )
	{
		float rplus = 1.0f;
		float rminus = 1.0f;

		if( (blockIdx.x == 0 && threadIdx.x == 0 && k == 0) ||
			(blockIdx.x == gridDim.x-1 && threadIdx.x == blockDim.x-1 && k == N) ) // First and last columns
		{	}
		else if( act_s[I_s] && act_s[I_s+2] )
		{
			float ttmp = detm1[J]*detm1[JP1] + dqxm1[J]*dqxm1[JP1] + dqym1[J]*dqym1[JP1];

			if( k == 0 && blockIdx.x == 0 && threadIdx.x == 1 ) // Second column
			{	}
			else
			{
				rminus = ttmp / ( 1.0E-15f + detm1[J]*detm1[J] + dqxm1[J]*dqxm1[J] + dqym1[J]*dqym1[J]);
			}

			if( k == N && blockIdx.x == gridDim.x-1 && threadIdx.x == blockDim.x-2  ) // Second to last column
			{	}
			else
			{
				rplus = ttmp / ( 1.0E-15f + detm1[JP1]*detm1[JP1] + dqxm1[JP1]*dqxm1[JP1] + dqym1[JP1]*dqym1[JP1]);
			}
		}

		float dptmp = H[indx] + etl[indx];
		float courant = DTDX * ( fabsf(qyl[indx]/dptmp) + sqrtf(9.81f*dptmp) );
		float ttmp = 0.125f;

		if( courant < 0.5f )
			ttmp = 0.5f * courant * (1.0f - courant);

		gplus[indx] = ttmp * (1.0f - max( 0.0f, min(2.0f * rplus, 1.0f) ));
		gminus[indx] = ttmp * (1.0f - max( 0.0f, min(2.0f * rminus, 1.0f) ));
	}
}




// ============================================================================================================	//
//																												//
//											TVDY_diff_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDY_diffusion_kernel(	const bool* iact, const float* detm1, const float* dqxm1,
										const float* dqym1, const float* gplus, const float* gminus,
										float* etl, float* qxl, float* qyl,
										const unsigned int address, const unsigned int k )
{
	// Element index
	int indx =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
				threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;
	int J = indx + gridDim.y*blockDim.y;
	int JM1 = indx;

	if( k == 0)
	{
		J = indx;
		JM1 = indx - gridDim.y*blockDim.y;
	}

	int id = indx + address;

	// Shared array index
	int I_s = threadIdx.x + threadIdx.y*blockDim.x + threadIdx.y;

	// Allocate shared memory array
	extern __shared__ int act_s[];

	// Each thread loads one element of the shared array (type cast to int to avoid bank conflicts)
	act_s[I_s+1] = int( iact[J] );

	// Load 'halo' cells into shared array
	if( (threadIdx.x == 0 && blockIdx.x != 0) || (threadIdx.x == 0 && k != 0) )
		act_s[I_s] = int( iact[JM1] );

    // Synchronize to make sure all the elements are loaded
    __syncthreads();

    // Ignore the first column and the first and last rows
    if( (blockIdx.x == 0 && threadIdx.x == 0 && k == 0) ||
    	(blockIdx.y == 0 && threadIdx.y == 0) ||
    	(blockIdx.y == gridDim.y-1 && threadIdx.y == blockDim.y-1) )
	{	}
	else if( act_s[I_s+1] && act_s[I_s] )
	{
		float ttmp = gplus[JM1] + gminus[indx];
		etl[id] = ttmp * detm1[indx];
		qxl[id] = ttmp * dqxm1[indx];
		qyl[id] = ttmp * dqym1[indx];
	}
    else /////
    {
    	etl[id] = 0.0;
    	qxl[id] = 0.0;
    	qyl[id] = 0.0;
    }
}


// ============================================================================================================	//
//																												//
//											TVDY_post_kernel													//
//																												//
// ============================================================================================================	//
__global__ void TVDY_post_kernel(	const bool* IWET, const bool* iact, const float* etl, const float* qxl,
									const float* qyl, float* etu, float* qxu, float* qyu,
									const unsigned int k, const unsigned int N )
{
	// Element index
	int J =	blockIdx.x*blockDim.x*blockDim.y*gridDim.y + blockIdx.y*blockDim.y +
			threadIdx.x*blockDim.y*gridDim.y + threadIdx.y;
	int offset = gridDim.y*blockDim.y;
	int JP1 = J + offset;

	// Ignore first and last rows and first and last columns
	if( (threadIdx.y == 0 && blockIdx.y == 0) ||
		(threadIdx.y == blockDim.y-1 && blockIdx.y == gridDim.y-1) ||
		(threadIdx.x == 0 && blockIdx.x == 0 && k == 0) ||
		(threadIdx.x == blockDim.x-1 && blockIdx.x == gridDim.x-1 && k == N) )
	{	}
	else if( IWET[J] && iact[J] )
	{
		etu[J] = etu[J] + etl[JP1] - etl[J];
		qxu[J] = qxu[J] + qxl[JP1] - qxl[J];
		qyu[J] = qyu[J] + qyl[JP1] - qyl[J];
	}
}
