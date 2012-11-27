#include "Header_CU.h"

void outputMonPoints(	cudaStream_t* stream, ostream &fileMonPoints, const size_t ARRAY_MEM_4, const int JMAX,
						const int NMONIT, const int numStep, const float DX, const float TMONIT, const float time,
						const int* IMONIT, const int* JMONIT, const float* H, const float* etu,
						const float* qxu_d, const float* qyu_d, float* qxu, float* qyu,
						bool &monPoint, float &timeMon)
{
	// Update output time
	monPoint = true;
	timeMon += TMONIT;
	printf("\nTime step: %9u\t;\tTime (s): %f", numStep, time);

	// Calculate total volume of water in domain
	float ttmp = 0.0;

	for( unsigned int i = 0; i < ARRAY_MEM_4/4; i++ )
		ttmp += H[i] + etu[i]; // no need to copy etu back to host as already done previously in calcMaxWaterLvl

	ttmp = ttmp * DX*DX;

	// Copy velocity data back to host
	cudaMemcpy( qxu, qxu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );
	cudaMemcpy( qyu, qyu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );

	// Write monitoring point data to file
	fileMonPoints.precision(7);
	fileMonPoints << scientific << time / 60.0 << "\t" << ttmp << "\t";

	for( unsigned int i = 0; i < NMONIT; i++)
	{
		unsigned int itmp = IMONIT[i] - 1;
		unsigned int jtmp = JMONIT[i] - 1;

		unsigned int indx = itmp*JMAX + jtmp;

		fileMonPoints << scientific << "\t" << etu[indx] << "\t" << qxu[indx] << "\t" << qyu[indx] << "\t";
	}

	fileMonPoints << "\n";
}
