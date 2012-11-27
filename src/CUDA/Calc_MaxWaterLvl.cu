#include "Header_CU.h"

void calcMaxWaterLvl( cudaStream_t* stream, const size_t ARRAY_MEM_4, const float* etu_d, float* etu, float* etmax )
{
	// Copy data back to host (D to H is quicker than H to D when using page-locked mem)
	cudaMemcpy( etu, etu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );

	// Calculate max water elevation
	for( unsigned int i = 0; i < ARRAY_MEM_4/4; i++ )
	{
		if( etu[i] > etmax[i] )
			etmax[i] = etu[i];
	}
}
