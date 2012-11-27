#include "Header_CPP.h"

void calcMaxWaterLvl( const size_t ARRAY_MEM_1, const float* etu, float* etmax )
{
	// Calculate max water elevation
	for( unsigned int i = 0; i < ARRAY_MEM_1; i++ )
	{
		if( etu[i] > etmax[i] )
			etmax[i] = etu[i];
	}
}
