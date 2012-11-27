#include "Header_CU.h"


void driverTVDX(	const size_t ARRAY_MEM_4, const dim3 GRID, const dim3 BLOCK,
					const float dt, const float DX, const bool* IWET_d, const bool* iact_d, const float* H_d,
					float* etl_d, float* qxl_d, float* qyl_d,
					float* etu_d, float* qxu_d, float* qyu_d )
{
	// Get available memory
	size_t free, total;
	cuMemGetInfo(&free, &total);
	if( free <= 0)
	{
		printf("\n\n***DEVICE ERROR: NO FREE MEMORY. TVDX TERMINATING***\n\n");
		return;
	}

	// Check if there is enough free memory on the device (50MB has to be kept free)
	float mem_check = (free - 50*1024*1024) / float(3*ARRAY_MEM_4);

	if (mem_check > 1.0) // There is enough memory available for each array in its entirety
	{
		// Calculate constants
		const float DTDX = dt / DX;

		// Initialize device array pointers
		float* etltmp_d;
		float* qxltmp_d;
		float* qyltmp_d;

		// Allocate device memory
		cudaMalloc( (void**) &etltmp_d,  ARRAY_MEM_4 );
		cudaMalloc( (void**) &qxltmp_d,  ARRAY_MEM_4 );
		cudaMalloc( (void**) &qyltmp_d,  ARRAY_MEM_4 );

		// Launch main kernel (delta, grad, diff)
		kernelTVDX<<< GRID, BLOCK >>>(	DTDX, iact_d, H_d, etl_d, qxl_d, qyl_d, etltmp_d, qxltmp_d, qyltmp_d );
		checkCUDAError( "TVDX kernel" );

		// Launch post kernel
		TVDX_post_kernel<<< GRID, BLOCK >>>( IWET_d, iact_d, etltmp_d, qxltmp_d, qyltmp_d, etu_d, qxu_d, qyu_d );
		checkCUDAError( "TVDX Post kernel" );

		// Deallocate device memory
		cudaFree(etltmp_d);
		cudaFree(qxltmp_d);
		cudaFree(qyltmp_d);
	}
	else
	{
		printf("\n\n***DEVICE ERROR: INSUFFICIENT FREE MEMORY. TVDX TERMINATING***\n\n");
	}
}
