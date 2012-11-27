#include "Header_CU.h"

void outputDebug(	const char* msg, const size_t ARRAY_MEM_4, const float time, const float* etl_d,
					const float* qxl_d, const float* qyl_d, const float* etu_d, const float* qxu_d, const float* qyu_d,
					float* etl, float* qxl, float* qyl, float* etu, float* qxu, float* qyu )
{
	// Display subroutine being debugged and current simulation time
	printf("\n\n%s\tTime: %f", msg, time);

	// Copy data back to host
	cudaMemcpy( etl, etl_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );
	cudaMemcpy( qxl, qxl_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );
	cudaMemcpy( qyl, qyl_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );
	cudaMemcpy( etu, etu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );
	cudaMemcpy( qxu, qxu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );
	cudaMemcpy( qyu, qyu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );

	// Display data
	unsigned int i;

	printf("\netl:\t");
	for( i = 137; i < 148; i++ )
		printf("%14.7e ", etl[i]);

	printf("\nqxl:\t");
	for( i = 137; i < 148; i++ )
		printf("%14.7e ", qxl[i]);

	printf("\nqyl:\t");
	for( i = 137; i < 148; i++ )
		printf("%14.7e ", qyl[i]);

	printf("\netu:\t");
	for( i = 137; i < 148; i++ )
		printf("%14.7e ", etu[i]);

	printf("\nqxu:\t");
	for( i = 137; i < 148; i++ )
		printf("%14.7e ", qxu[i]);

	printf("\nqyu:\t");
	for( i = 137; i < 148; i++ )
		printf("%14.7e ", qyu[i]);

	// Wait until enter key is pressed
//	std::cin.ignore();

	return;
}
