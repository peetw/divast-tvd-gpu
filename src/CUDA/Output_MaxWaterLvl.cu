#include "Header_CU.h"

void outputMaxWaterLvl(	ostream &fileDomain, const int IMAX, const int JMAX, const float DX,
						const float* H, const float* etmax )
{
	// Ouput max water elevation for whole domain over the course of the simulation
	fileDomain.precision(4);
	fileDomain	<< "MAX WATER ELEVATION\n"
				<< "IMAX:\t" << IMAX << "\tJMAX:\t" << JMAX << "\n"
				<< "X\t\t\t\tY\t\t\t\tH\t\t\t\tETMAX" << "\n";

	for( unsigned int j = 0; j < JMAX; j++ )
	{
		for( unsigned int i = 0; i < IMAX; i++ )
		{
			unsigned int indx = i + j*IMAX;

			fileDomain	<< scientific << std::uppercase << i*DX << "\t" << j*DX
						<< "\t" << H[indx] << "\t" << etmax[indx] << "\n";
		}

//		fileDomain << "\n";
	}
}
