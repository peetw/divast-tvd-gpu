#include "Header_CU.h"


void driverTVDX(	const size_t ARRAY_MEM_4, const dim3 GRID, const dim3 BLOCK,
					const float dt, const float DX, const bool* IWET_d, const bool* iact_d,
					const float* H_d, float* etl_d, float* qxl_d, float* qyl_d,
					float* etu_d, float* qxu_d, float* qyu_d )
{
	// Calculate constants
	const float DTDX = dt / DX;

	// Initialize shared memory amount
	size_t shared_mem = 0;

	// Initialize device array pointers
	float* detm1_d;
	float* dqxm1_d;
	float* dqym1_d;
	float* gplus_d;
	float* gminus_d;


	// Get available memory
	size_t free, total;
	cuMemGetInfo(&free, &total);
	if( free <= 0)
	{
		printf("\n\n***DEVICE ERROR: NO FREE MEMORY. TVDY TERMINATING***\n\n");
		return;
	}

	// Check if there is enough free memory on the device (50MB has to be kept free)
	float mem_check = (free - 50*1024*1024) / float(5*ARRAY_MEM_4);

	if (mem_check > 1.0) // There is enough memory available for each array in its entirety
	{
		// Allocate device memory
		cudaMalloc( (void**) &detm1_d,  ARRAY_MEM_4 );
		cudaMalloc( (void**) &dqxm1_d,  ARRAY_MEM_4 );
		cudaMalloc( (void**) &dqym1_d,  ARRAY_MEM_4 );
		cudaMalloc( (void**) &gplus_d,  ARRAY_MEM_4 );
		cudaMalloc( (void**) &gminus_d, ARRAY_MEM_4 );

		// Set elements to zero
//		cudaMemset( detm1_d,  0.0, ARRAY_MEM_4 );
//		cudaMemset( dqxm1_d,  0.0, ARRAY_MEM_4 );
//		cudaMemset( dqym1_d,  0.0, ARRAY_MEM_4 );
//		cudaMemset( gplus_d,  0.0, ARRAY_MEM_4 );
//		cudaMemset( gminus_d, 0.0, ARRAY_MEM_4 );

		//==============================================//
		//												//
		//				TVDX_delta_kernel				//
		//												//
		//==============================================//

		// Calculate shared memory size
		shared_mem = BLOCK.x * (BLOCK.y + 1) * sizeof(int);

		// Launch kernel
		TVDX_delta_kernel<<< GRID, BLOCK, shared_mem >>>(	iact_d, etl_d, qxl_d, qyl_d, detm1_d, dqxm1_d, dqym1_d,
															0, 0, 0 );
		checkCUDAError( "TVDX Delta kernel" );


		//==============================================//
		//												//
		//				TVDX_grad_kernel				//
		//												//
		//==============================================//

		// Calculate shared memory size
		shared_mem = BLOCK.x * (BLOCK.y + 2) * sizeof(int);

		// Launch kernel
		TVDX_gradient_kernel<<< GRID, BLOCK, shared_mem >>>( 	DTDX, iact_d, H_d, etl_d, qxl_d, detm1_d, dqxm1_d,
																dqym1_d, gplus_d, gminus_d, 0, 0, 0 );
		checkCUDAError( "TVDX Grad kernel" );


		//==============================================//
		//												//
		//				TVDX_diff_kernel				//
		//												//
		//==============================================//

//		// Reuse device memory
//		cudaMemset( etl_d, 0.0, ARRAY_MEM_4 );
//		cudaMemset( qxl_d, 0.0, ARRAY_MEM_4 );
//		cudaMemset( qyl_d, 0.0, ARRAY_MEM_4 );

		// Calculate shared memory size
		shared_mem = BLOCK.x * (BLOCK.y + 1) * sizeof(int);

		// Launch kernel
		TVDX_diffusion_kernel<<< GRID, BLOCK, shared_mem >>>(	iact_d, detm1_d, dqxm1_d, dqym1_d, gplus_d, gminus_d,
																etl_d, qxl_d, qyl_d, 0, 0, 0 );
		checkCUDAError( "TVDX Diff kernel" );


		//==============================================//
		//												//
		//				TVDX_post_kernel				//
		//												//
		//==============================================//

		// Launch kernel
		TVDX_post_kernel<<< GRID, BLOCK >>>( IWET_d, iact_d, etl_d, qxl_d, qyl_d, etu_d, qxu_d, qyu_d, 0, 0 );
		checkCUDAError( "TVDX Post kernel" );
	}
	else
	{
		printf("\n\nNot enough free memory to keep arrays whole\n\n");
	}


	// Deallocate device memory
	cudaFree(detm1_d);
	cudaFree(dqxm1_d);
	cudaFree(dqym1_d);
	cudaFree(gplus_d);
	cudaFree(gminus_d);
}
