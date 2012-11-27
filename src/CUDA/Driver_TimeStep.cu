#include "Header_CU.h"

void driverTimeStepWetting(	cudaStream_t* stream, const size_t ARRAY_MEM_4, const dim3 GRID, const dim3 BLOCK,
							const bool calcTStep, const float DTMIN, const float DTMAX, const float CRANT,
							const float DX, const float PRESET, const bool* IWET_d, const bool* iact_d,
							const float* H_d, const float* qxu_d, const float* qyu_d,
							float* uvmax, float* dt, float* etu_d )
{
	if( calcTStep )
	{
		// Allocate device memory
		float* uvmax_d;
		cudaMalloc( (void**) &uvmax_d, ARRAY_MEM_4 );

		// Launch time step kernel
		kernelTimeStep<<< GRID, BLOCK, 0, stream[0] >>>( iact_d, H_d, etu_d, qxu_d, qyu_d, uvmax_d );
		checkCUDAError( "TimeStep kernel" );

		// Copy data back to host
		cudaMemcpy( uvmax, uvmax_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );

		// Deallocate device memory
		cudaFree( uvmax_d );

		// Launch wetting check kernel
		kernelWetting<<< GRID, BLOCK, 0, stream[0] >>>( PRESET, IWET_d, iact_d, etu_d );
		checkCUDAError( "Wetting kernel" );

		//Determine max value across domain
		float maxval = uvmax[0];

		for( unsigned int i = 0; i < ARRAY_MEM_4/4; i++ )
		{
			if( uvmax[i] > maxval)
				maxval = uvmax[i];
		}

		// Calculate new time step
		*dt = CRANT * DX / ( 1.0E-10 + maxval );

		if( *dt < DTMIN )
			*dt = DTMIN;

		if( *dt > DTMAX )
			*dt = DTMAX;
	}
	else
	{
		// Launch wetting check kernel
		kernelWetting<<< GRID, BLOCK, 0, stream[0] >>>( PRESET, IWET_d, iact_d, etu_d );
		checkCUDAError( "Wetting kernel" );
	}
}
