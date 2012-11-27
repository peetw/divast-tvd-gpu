#include "Header_CU.h"

void outputDomain(	cudaStream_t* stream, ostream &fileDomain, const size_t ARRAY_MEM_4, const int IMAX,
					const int JMAX, const float DX, const float TPRINT, const float time, const bool monPoint,
					const bool* IWET, const float* H, const float* etu, const float* qxu_d, const float* qyu_d,
					float* qxu, float* qyu, float &timeOut )
{
	// Update output time
	timeOut += TPRINT;

	// Seperate time into minutes and seconds
	float tMin = floor(time / 60.0);
	float tSec = time - (tMin * 60);

	// Copy velocity data back to host
	if( !monPoint )
	{
		cudaMemcpy( qxu, qxu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );
		cudaMemcpy( qyu, qyu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );
	}

	// Ouput data for whole domain
	fileDomain.precision(7);
	fileDomain	<< scientific << "Time:\t" << tMin << " min  " << tSec << " sec\n"
				<< "IMAX:\t" << IMAX << "\tJMAX:\t" << JMAX << "\n"
				<< "X\t\t\t\tY\t\t\t\tH\t\t\t\tE\t\t\t\tQX\t\t\t\tQY\t\t\t\tIWET" << "\n\n";

	for( unsigned int j = 0; j < JMAX; j++ )
	{
		for( unsigned int i = 0; i < IMAX; i++ )
		{
			unsigned int indx = i + j*IMAX;

			fileDomain	<< scientific << i*DX << "\t" << j*DX << "\t" << H[indx] << "\t"
						<< etu[indx] << "\t" << qxu[indx] << "\t" << qyu[indx] << "\t" << IWET[indx] << "\n";
		}

		if( j < (JMAX-1) )
			fileDomain << "\n";
	}
}
