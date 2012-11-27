#include "Header_CU.h"

void driverReset(	const dim3 GRID, const dim3 BLOCK, const bool* IALL_d, const float* etu_d,
					const float* qxu_d, const float* qyu_d, float* etl_d, float* qxl_d, float* qyl_d )
{
	// Launch kernel
	kernelReset<<< GRID, BLOCK >>>( IALL_d, etu_d, qxu_d, qyu_d, etl_d, qxl_d, qyl_d );
	checkCUDAError( "Reset kernel" );
}
