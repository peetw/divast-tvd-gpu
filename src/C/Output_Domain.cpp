#include "Header_CPP.h"

void outputDomain(	ostream &fileDomain, const int IMAX, const int JMAX, const float DX, const float TPRINT,
					const float time, const bool* IWET, const float* H, const float* etu,
					const float* qxu, const float* qyu, const float* tbx, const float* tby,
					float &timeOut )
{
	// Update output time
	timeOut += TPRINT;

	// Seperate time into minutes and seconds
	float tMin = floor(time / 60.0);
	float tSec = time - (tMin * 60);

	// Ouput data for whole domain
	fileDomain.precision(4);
	fileDomain	<< scientific << std::uppercase << "Time:\t" << tMin << " min  " << tSec << " sec\n"
				<< "IMAX:\t" << IMAX << "\tJMAX:\t" << JMAX << "\n"
				<< "X\t\t\t\tY\t\t\t\tH\t\t\t\tE\t\t\t\tQX\t\t\t\tQY\t\t\t\tTX\t\t\t\tTY\t\t\t\tIWET" << "\n\n";

	for( unsigned int j = 0; j < JMAX; j++ )
	{
		for( unsigned int i = 0; i < IMAX; i++ )
		{
			unsigned int indx = i + j*IMAX;

			fileDomain	<< scientific << i*DX << "\t" << j*DX << "\t"
						<< H[indx] << "\t" << etu[indx] << "\t"
						<< qxu[indx] << "\t" << qyu[indx] << "\t"
						<< tbx[indx] << "\t" << tby[indx] << "\t"
						<< IWET[indx] << "\n";
		}

		if( j < (JMAX-1) )
			fileDomain << "\n";
	}
}
