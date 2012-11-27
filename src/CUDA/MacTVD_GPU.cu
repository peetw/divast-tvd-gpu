#include "Header_CU.h"

/* ++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++	//

				DIVAST-TVD DEVELOPED BY:

				DR. DONGFANG LIANG, PROF. R.A. FALCONER, DR. BINLIANG LIN
				SCHOOL OF ENGINEERING
				CARDIFF UNIVERSITY
				CARDIFF, CF24 3TB
				UNITED KINGDOM

				MATHEMATICAL MODEL "DIVAST-TVD": - (C) COPYRIGHT 2005-2006
				(DIVAST - DEPTH INTEGRATED VELOCITIES AND SOLUTE TRANSPORT)
				(TVD - TOTAL VARIATION DIMINISHING)


				GPU ADAPTATION DEVELOPED BY:

				PETER WHITTAKER (RESEARCH STUDENT)
				SCHOOL OF ENGINEERING
				CARDIFF UNIVERSITY
				CARDIFF, CF24 3TB
				UNITED KINGDOM

				LATEST VER.: JUNE 2011

				MODEL REQUIRES: ( 50 + (IMAX*JMAX*63)/1024^2 ) MB OF AVAILABLE GRAPHICS CARD RAM

// ++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++	*/



// Main program
int main()
{
	//	====================================== Timing log file ==============================================	//

	ofstream fileTiming;
	fileTiming.open("timing.dat");

	time_t startDate;
	time(&startDate);

	fileTiming	<< "*******************************************************************\n"
				<< " START DATE AND TIME: " << ctime(&startDate)
				<< "*******************************************************************\n";

	struct timespec startTotal, endTotal;
	struct timespec startInit, endInit;
	struct timespec startCalcs, endCalcs;
	struct timespec start, end;

	clock_gettime( CLOCK_REALTIME, &startTotal );
	clock_gettime( CLOCK_REALTIME, &startInit );

	//	=================================== Initialize GPU device ===========================================	//

	// Choose device and create context
	cuInit(0);
	CUdevice dev;
	cuDeviceGet(&dev, 0);
	CUcontext ctx;
	cuCtxCreate(&ctx, 0, dev);


	//	=================================== Filenames and locations =========================================	//

	// Max filename length
	const size_t STR_LEN = 256;

	// Input file names
	char filenameParamsIn[STR_LEN];
	char filenameTSeriesIn[STR_LEN];
	char filenameBCIn[STR_LEN];
	char filenameMPointsIn[STR_LEN];
	char filenameDomainIn[STR_LEN];
	char filenameIValsIn[STR_LEN];

	// Output file names
	char filenameMPointsOut[STR_LEN];
	char filenameDomainOut[STR_LEN];

	// Read in file names
	readFilenames(	STR_LEN, filenameParamsIn, filenameTSeriesIn, filenameBCIn, filenameMPointsIn, filenameDomainIn,
					filenameIValsIn, filenameMPointsOut, filenameDomainOut );


	//	============================== Control parameters and array lengths =================================	//

	// Initialize variables
	int	IMAX, JMAX, BLOCK_X, BLOCK_Y, NFLALT, NFLCHZ, NFLTVD, NDATASET, NUMDATAM,
		NET1, NET2, NET3, NET4, NET8, NET9, NQX1, NQX2, NQX8, NQX9, NQY1, NQY2, NQY8, NQY9, NQM9, NCUL, NMONIT;

	float	ANGLAT, BETA, CRANT, DPMIN, DTMAX, DTMIN, DX, PRESES, PRESET, SSLOPE, TIMESM, TMONIT, TPRINT;

	// Read in values
	read_params_(	filenameParamsIn, &STR_LEN, &IMAX, &JMAX, &BLOCK_X, &BLOCK_Y, &NFLALT, &NFLCHZ, &NFLTVD, &NDATASET, &NUMDATAM,
					&NET1, &NET2, &NET3, &NET4, &NET8, &NET9, &NQX1, &NQX2, &NQX8, &NQX9,
					&NQY1, &NQY2, &NQY8, &NQY9, &NQM9, &NCUL, &NMONIT, &ANGLAT, &BETA, &CRANT, &DPMIN,
					&DTMAX, &DTMIN, &DX, &PRESES, &PRESET, &SSLOPE, &TIMESM, &TMONIT, &TPRINT);

	// Define block dimensions
	dim3 BLOCK(BLOCK_X, BLOCK_Y);

	// Calculate grid dimensions (IMAX and JMAX have to be multiples of BLOCK_Y/X respectively)
	const unsigned int X = JMAX / BLOCK_X;
	const unsigned int Y = IMAX / BLOCK_Y;

	// Define grid
	dim3 GRID( X, Y );


	//	====================================== Page-locked memory allocation ================================	//

	// Calculate array memory sizes
	const size_t ARRAY_MEM_1 = IMAX * JMAX * sizeof(bool);
	const size_t ARRAY_MEM_4 = IMAX * JMAX * sizeof(float);

	// Initialize array pointers
	float* H;
	float* etu;
	float* qxu;
	float* qyu;
	float* etl;
	float* qxl;
	float* qyl;
	float* VARCHZ;
	float* qm;
	float* etmax;
	float* uvmax;

	// Allocate page-locked host arrays
	cudaHostAlloc( (void**) &H,      ARRAY_MEM_4, cudaHostAllocDefault );
	cudaHostAlloc( (void**) &etu,    ARRAY_MEM_4, cudaHostAllocDefault );
	cudaHostAlloc( (void**) &qxu,    ARRAY_MEM_4, cudaHostAllocDefault );
	cudaHostAlloc( (void**) &qyu,    ARRAY_MEM_4, cudaHostAllocDefault );
	cudaHostAlloc( (void**) &etl,    ARRAY_MEM_4, cudaHostAllocWriteCombined );
	cudaHostAlloc( (void**) &qxl,    ARRAY_MEM_4, cudaHostAllocWriteCombined );
	cudaHostAlloc( (void**) &qyl,    ARRAY_MEM_4, cudaHostAllocWriteCombined );
	cudaHostAlloc( (void**) &VARCHZ, ARRAY_MEM_4, cudaHostAllocWriteCombined );
	cudaHostAlloc( (void**) &qm,     ARRAY_MEM_4, cudaHostAllocWriteCombined );
	cudaHostAlloc( (void**) &etmax,  ARRAY_MEM_4, cudaHostAllocDefault );
	cudaHostAlloc( (void**) &uvmax,  ARRAY_MEM_4, cudaHostAllocDefault );


	//	========================================== Time series ==============================================	//

	// Allocate arrays for time series
	int* NUMDATA = new int[ NDATASET ];
	float* TDATA = new float[ NDATASET*NUMDATAM ];
	float* VDATA = new float[ NDATASET*NUMDATAM ];

	// Read time series data
	read_time_series_( filenameTSeriesIn, &STR_LEN, &NDATASET, &NUMDATAM, NUMDATA, TDATA, VDATA );

	// Initialize device array pointers
	int* NUMDATA_d;
	float* TDATA_d;
	float* VDATA_d;

	// Allocate time series arrays on device
	cudaMalloc( (void**) &NUMDATA_d, NDATASET*sizeof(int) );
	cudaMalloc( (void**) &TDATA_d,   NDATASET*NUMDATAM*sizeof(float) );
	cudaMalloc( (void**) &VDATA_d,   NDATASET*NUMDATAM*sizeof(float) );

	// Transfer data to device
	cudaMemcpy( NUMDATA_d, NUMDATA, NDATASET*sizeof(int), cudaMemcpyHostToDevice );
	cudaMemcpy( TDATA_d,   TDATA,   NDATASET*NUMDATAM*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( VDATA_d,   VDATA,   NDATASET*NUMDATAM*sizeof(float), cudaMemcpyHostToDevice );

	// Deallocate host memory
	delete[] NUMDATA;
	delete[] TDATA;
	delete[] VDATA;


	//	======================================== Boundary conditions ========================================	//

	// Allocate arrays for boundary conditions
	float* ET1 = new float[7*NET1];
	float* ET2 = new float[6*NET2];
	float* ET3 = new float[6*NET3];
	float* ET4 = new float[5*NET4];
	float* ET8 = new float[6*NET8];
	float* ET9 = new float[5*NET9];

	float* QX1 = new float[5*NQX1];
	float* QX2 = new float[6*NQX2];
	float* QX8 = new float[6*NQX8];
	float* QX9 = new float[5*NQX9];

	float* QY1 = new float[5*NQY1];
	float* QY2 = new float[6*NQY2];
	float* QY8 = new float[6*NQY8];
	float* QY9 = new float[5*NQY9];

	float* QM9 = new float[5*NQM9];
	float* CUL = new float[6*NCUL];

	// Read in boundary conditions
	read_boundary_cond_(	filenameBCIn, &STR_LEN, &NET1, &NET2, &NET3, &NET4, &NET8, &NET9,
							&NQX1, &NQX2, &NQX8, &NQX9, &NQY1, &NQY2, &NQY8, &NQY9, &NQM9, &NCUL,
							ET1, ET2, ET3, ET4, ET8, ET9,
							QX1, QX2, QX8, QX9, QY1, QY2, QY8, QY9, QM9, CUL );

	// Initialize device array pointers
	float* ET1_d;
	float* ET2_d;
	float* ET3_d;
	float* ET4_d;
	float* ET8_d;
	float* ET9_d;

	float* QX1_d;
	float* QX2_d;
	float* QX8_d;
	float* QX9_d;

	float* QY1_d;
	float* QY2_d;
	float* QY8_d;
	float* QY9_d;

	float* QM9_d;
	float* CUL_d;

	// Allocate BC arrays on device
	cudaMalloc( (void**) &ET1_d, 7*NET1*sizeof(float) );
	cudaMalloc( (void**) &ET2_d, 6*NET2*sizeof(float) );
	cudaMalloc( (void**) &ET3_d, 6*NET3*sizeof(float) );
	cudaMalloc( (void**) &ET4_d, 5*NET4*sizeof(float) );
	cudaMalloc( (void**) &ET8_d, 6*NET8*sizeof(float) );
	cudaMalloc( (void**) &ET9_d, 5*NET9*sizeof(float) );

	cudaMalloc( (void**) &QX1_d, 5*NQX1*sizeof(float) );
	cudaMalloc( (void**) &QX2_d, 6*NQX2*sizeof(float) );
	cudaMalloc( (void**) &QX8_d, 6*NQX8*sizeof(float) );
	cudaMalloc( (void**) &QX9_d, 5*NQX9*sizeof(float) );

	cudaMalloc( (void**) &QY1_d, 5*NQY1*sizeof(float) );
	cudaMalloc( (void**) &QY2_d, 6*NQY2*sizeof(float) );
	cudaMalloc( (void**) &QY8_d, 6*NQY8*sizeof(float) );
	cudaMalloc( (void**) &QY9_d, 5*NQY9*sizeof(float) );

	cudaMalloc( (void**) &QM9_d, 5*NQM9*sizeof(float) );
	cudaMalloc( (void**) &CUL_d, 6*NCUL*sizeof(float) );

	// Transfer BC data to device
	cudaMemcpy( ET1_d, ET1, 7*NET1*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( ET2_d, ET2, 6*NET2*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( ET3_d, ET3, 6*NET3*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( ET4_d, ET4, 5*NET4*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( ET8_d, ET8, 6*NET8*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( ET9_d, ET9, 5*NET9*sizeof(float), cudaMemcpyHostToDevice );

	cudaMemcpy( QX1_d, QX1, 5*NQX1*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( QX2_d, QX2, 6*NQX2*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( QX8_d, QX8, 6*NQX8*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( QX9_d, QX9, 5*NQX9*sizeof(float), cudaMemcpyHostToDevice );

	cudaMemcpy( QY1_d, QY1, 5*NQY1*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( QY2_d, QY2, 6*NQY2*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( QY8_d, QY8, 6*NQY8*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( QY9_d, QY9, 5*NQY9*sizeof(float), cudaMemcpyHostToDevice );

	cudaMemcpy( QM9_d, QM9, 5*NQM9*sizeof(float), cudaMemcpyHostToDevice );
	cudaMemcpy( CUL_d, CUL, 6*NCUL*sizeof(float), cudaMemcpyHostToDevice );

	// Deallocate host memory
	delete[] ET1;
	delete[] ET2;
	delete[] ET3;
	delete[] ET4;
	delete[] ET8;
	delete[] ET9;

	delete[] QX1;
	delete[] QX2;
	delete[] QX8;
	delete[] QX9;

	delete[] QY1;
	delete[] QY2;
	delete[] QY8;
	delete[] QY9;

	delete[] QM9;
	delete[] CUL;


	//	========================================= Monitoring points =========================================	//

	// Allocate host arrays
	int* IMONIT = new int[NMONIT];
	int* JMONIT = new int[NMONIT];

	// Read in monitoring points
	read_monitoring_points_( filenameMPointsIn, &STR_LEN, &NMONIT, IMONIT, JMONIT );

	// Open output file for monitoring point data
	ofstream fileMonPoints;

	if( NMONIT > 0 )
	{
		fileMonPoints.open( filenameMPointsOut );

		fileMonPoints << "Time (min)" << "\tTotal vol (m3)";

		for( unsigned int i = 1; i <= NMONIT; i++ )
			fileMonPoints << "\t\tE(" << i << ")\t\t\tQX(" << i << ")\t\t\tQY(" << i << ")\t\t";

		fileMonPoints << "\n";
	}


	//	========================================= Domain description ========================================	//

	// Allocate host arrays
	bool* IWET;
	bool* IALL;

	cudaHostAlloc( (void**) &IWET, ARRAY_MEM_1, cudaHostAllocDefault );
	cudaHostAlloc( (void**) &IALL, ARRAY_MEM_1, cudaHostAllocWriteCombined );

	// Read in domain description and determine IALL
	read_domain_( filenameDomainIn, &STR_LEN, &IMAX, &JMAX, IWET, IALL );

	// Initialize device array pointers
	bool* IWET_d;
	bool* IALL_d;
	bool* iact_d;

	// Allocate arrays on device
	cudaMalloc( (void**) &IWET_d, ARRAY_MEM_1 );
	cudaMalloc( (void**) &IALL_d, ARRAY_MEM_1 );
	cudaMalloc( (void**) &iact_d, ARRAY_MEM_1 );

	// Transfer data to device
	cudaMemcpy( IWET_d, IWET, ARRAY_MEM_1, cudaMemcpyHostToDevice );
	cudaMemcpy( IALL_d, IALL, ARRAY_MEM_1, cudaMemcpyHostToDevice );
	cudaMemset( iact_d, false, ARRAY_MEM_1 );

	// Deallocate host memory
	cudaFreeHost( IALL );


	//	========================================== Initial values ===========================================	//

	// Read in initial values
	read_initial_vals_( filenameIValsIn, &STR_LEN, &IMAX, &JMAX, H, etu, qxu, qyu, VARCHZ, qm, etmax );

	// Initialize device array pointers
	float* H_d;
	float* etu_d;
	float* qxu_d;
	float* qyu_d;
	float* VARCHZ_d;
	float* qm_d;

	// Allocate device arrays
	cudaMalloc( (void**) &H_d,      ARRAY_MEM_4 );
	cudaMalloc( (void**) &etu_d,    ARRAY_MEM_4 );
	cudaMalloc( (void**) &qxu_d,    ARRAY_MEM_4 );
	cudaMalloc( (void**) &qyu_d,    ARRAY_MEM_4 );
	cudaMalloc( (void**) &VARCHZ_d, ARRAY_MEM_4 );
	cudaMalloc( (void**) &qm_d,     ARRAY_MEM_4 );

	// Transfer data to device
	cudaMemcpy( H_d,      H,      ARRAY_MEM_4, cudaMemcpyHostToDevice );
	cudaMemcpy( etu_d,    etu,    ARRAY_MEM_4, cudaMemcpyHostToDevice );
	cudaMemcpy( qxu_d,    qxu,    ARRAY_MEM_4, cudaMemcpyHostToDevice );
	cudaMemcpy( qyu_d,    qyu,    ARRAY_MEM_4, cudaMemcpyHostToDevice );
	cudaMemcpy( VARCHZ_d, VARCHZ, ARRAY_MEM_4, cudaMemcpyHostToDevice );
	cudaMemcpy( qm_d,     qm,     ARRAY_MEM_4, cudaMemcpyHostToDevice );

	// Initialize remaining device array pointers
	float* etl_d;
	float* qxl_d;
	float* qyl_d;

	// Allocate device arrays
	cudaMalloc( (void**) &etl_d, ARRAY_MEM_4 );
	cudaMalloc( (void**) &qxl_d, ARRAY_MEM_4 );
	cudaMalloc( (void**) &qyl_d, ARRAY_MEM_4 );

	cudaMemset( etl_d, 0.0, ARRAY_MEM_4 );
	cudaMemset( qxl_d, 0.0, ARRAY_MEM_4 );
	cudaMemset( qyl_d, 0.0, ARRAY_MEM_4 );

	// Open output file for domain
	ofstream fileDomain;
	fileDomain.open( filenameDomainOut );

	// Determine whether dt is constant or not
	float dt = 0.0;
	bool calcTStep = true;

	if( (DTMAX - DTMIN) < 0.00001 )
	{
		dt = DTMIN;
		calcTStep = false;
		cudaFreeHost( uvmax );
	}

	// Initialize loop control variables
	unsigned int numStep = 0;
	float timeSim = 0.0;
	float timeMon = 0.0;
	float timeOut = 0.0;
	bool alter = false;
	bool monPoint = false;
	bool barrierCheck = true;
	bool cpuThread1Exit = false;
	bool cpuThread2Exit = false;
	bool cpuThread3Exit = false;

	// Initialize timing variables
	double tsecCalcs = 0.0;
	double tsecHydbndX = 0.0;
	double tsecResetX = 0.0;
	double tsecHydmodX = 0.0;
	double tsecTvdX = 0.0;
	double tsecHydbndY = 0.0;
	double tsecResetY = 0.0;
	double tsecHydmodY = 0.0;
	double tsecTvdY = 0.0;

	// Debug control
	bool debug = false;
	int a = system("rm -f debug/*");

	//	============================================= Main loop =============================================	//

	// Begin modelling
	clock_gettime( CLOCK_REALTIME, &endInit );
	double tsecInit = calcElapsedTime( &startInit, &endInit );
	outputTiming( fileTiming, "\n\nINITIALIZATION:", tsecInit );

	printf("\n\n\t\t*** MODELLING STARTED *** \n");

	// Launch CPU threads
	unsigned int cpuThreadId;
	omp_set_num_threads(4);
	#pragma omp parallel private( cpuThreadId )
	{
		cpuThreadId = omp_get_thread_num();

		// Start loop
		while ( timeSim < TIMESM )
		{
			//	============================ Pre-hydrodynamic calculations ==================================	//

			// Do main serial calculations on master thread while other threads handle writing output
			#pragma omp master
			{
				clock_gettime( CLOCK_REALTIME, &startCalcs );

				// Determine active cells
				driverActiveCells( GRID, BLOCK, PRESET, IALL_d, H_d, etu_d, iact_d );

				// Calculate time step and carry out wetting check
				driverTimeStepWetting(	ARRAY_MEM_4, GRID, BLOCK, calcTStep, DTMIN, DTMAX, CRANT, DX, PRESET,
										IWET_d, iact_d, H_d, qxu_d, qyu_d, uvmax, &dt, etu_d );

				// Update current time and step number
				timeSim += dt;
				numStep++;

				// Alternate order of X and Y
				alter = !alter;
				if ( alter )
				{
					//	================================== Y Direction ======================================	//

					// HYDBND_Y
					clock_gettime( CLOCK_REALTIME, &start );

					driverHydbnd(	IMAX, DX, NET1, NET2, NET3, NET4, NET8, NET9, NQX1, NQX2, NQX8, NQX9, NQY1,
									NQY2, NQY8, NQY9, NQM9, NCUL, NDATASET, NUMDATAM, PRESET, timeSim, NUMDATA_d,
									TDATA_d, VDATA_d, ET1_d, ET2_d, ET3_d, ET4_d, ET8_d, ET9_d, QX1_d, QX2_d,
									QX8_d, QX9_d, QY1_d, QY2_d, QY8_d, QY9_d, QM9_d, CUL_d, H_d,
									etu_d, qxu_d, qyu_d, qm_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecHydbndY = tsecHydbndY + calcElapsedTime( &start, &end );


					// Reset variables
					clock_gettime( CLOCK_REALTIME, &start );

					driverReset( GRID, BLOCK, IALL_d, etu_d, qxu_d, qyu_d, etl_d, qxl_d, qyl_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecResetY = tsecResetY + calcElapsedTime( &start, &end );


					// HYDMOD_Y
					clock_gettime( CLOCK_REALTIME, &start );

					driverHYDMODY(	ARRAY_MEM_1, ARRAY_MEM_4, GRID, BLOCK, NFLCHZ, PRESET, DPMIN, PRESES,
									SSLOPE, dt, DX, ANGLAT, BETA, IWET_d, IALL_d, H_d, etl_d, VARCHZ_d, qm_d,
									iact_d, qxl_d, qyl_d, etu_d, qxu_d, qyu_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecHydmodY = tsecHydmodY + calcElapsedTime( &start, &end );


					// TVD_Y
					clock_gettime( CLOCK_REALTIME, &start );

					driverTVDY(	ARRAY_MEM_4, GRID, BLOCK, dt, DX, IWET_d, iact_d, H_d, etl_d, qxl_d, qyl_d,
								etu_d, qxu_d, qyu_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecTvdY = tsecTvdY + calcElapsedTime( &start, &end );


					//	================================== X Direction ======================================	//

					// HYDBND_X
					clock_gettime( CLOCK_REALTIME, &start );

					driverHydbnd(	IMAX, DX, NET1, NET2, NET3, NET4, NET8, NET9, NQX1, NQX2, NQX8, NQX9, NQY1,
									NQY2, NQY8, NQY9, NQM9, NCUL, NDATASET, NUMDATAM, PRESET, timeSim, NUMDATA_d,
									TDATA_d, VDATA_d, ET1_d, ET2_d, ET3_d, ET4_d, ET8_d, ET9_d, QX1_d, QX2_d,
									QX8_d, QX9_d, QY1_d, QY2_d, QY8_d, QY9_d, QM9_d, CUL_d, H_d,
									etu_d, qxu_d, qyu_d, qm_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecHydbndX = tsecHydbndX + calcElapsedTime( &start, &end );


					// Reset variables
					clock_gettime( CLOCK_REALTIME, &start );

					driverReset( GRID, BLOCK, IALL_d, etu_d, qxu_d, qyu_d, etl_d, qxl_d, qyl_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecResetX = tsecResetX + calcElapsedTime( &start, &end );


					// HYDMOD_X
					clock_gettime( CLOCK_REALTIME, &start );

					driverHYDMODX(	ARRAY_MEM_1, ARRAY_MEM_4, GRID, BLOCK, NFLCHZ, PRESET, DPMIN, PRESES,
									SSLOPE, dt, DX, ANGLAT, BETA, IWET_d, IALL_d, H_d, etl_d, VARCHZ_d, qm_d,
									iact_d, qxl_d, qyl_d, etu_d, qxu_d, qyu_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecHydmodX = tsecHydmodX + calcElapsedTime( &start, &end );


					// TVD_X
					clock_gettime( CLOCK_REALTIME, &start );

					driverTVDX( ARRAY_MEM_4, GRID, BLOCK, dt, DX, IWET_d, iact_d, H_d, etl_d, qxl_d, qyl_d,
								etu_d, qxu_d, qyu_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecTvdX = tsecTvdX + calcElapsedTime( &start, &end );

					if( debug )
					{
						//printf("\ntime: %.2f\tnumstep: %u",timeSim,numStep);
						outputDebug(	IMAX, JMAX, DX, ARRAY_MEM_4, numStep, timeSim, "TDVX",
										etl_d, qxl_d, qyl_d, etu_d, qxu_d, qyu_d,
										etl, qxl, qyl, etu, qxu, qyu);
					}
				}
				else
				{
					//	================================== X Direction ======================================	//

					// HYDBND_X
					clock_gettime( CLOCK_REALTIME, &start );

					driverHydbnd(	IMAX, DX, NET1, NET2, NET3, NET4, NET8, NET9, NQX1, NQX2, NQX8, NQX9, NQY1,
									NQY2, NQY8, NQY9, NQM9, NCUL, NDATASET, NUMDATAM, PRESET, timeSim, NUMDATA_d,
									TDATA_d, VDATA_d, ET1_d, ET2_d, ET3_d, ET4_d, ET8_d, ET9_d, QX1_d, QX2_d,
									QX8_d, QX9_d, QY1_d, QY2_d, QY8_d, QY9_d, QM9_d, CUL_d, H_d,
									etu_d, qxu_d, qyu_d, qm_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecHydbndX = tsecHydbndX + calcElapsedTime( &start, &end );

					// Reset variables
					clock_gettime( CLOCK_REALTIME, &start );

					driverReset( GRID, BLOCK, IALL_d, etu_d, qxu_d, qyu_d, etl_d, qxl_d, qyl_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecResetX = tsecResetX + calcElapsedTime( &start, &end );


					// HYDMOD_X
					clock_gettime( CLOCK_REALTIME, &start );

					driverHYDMODX(	ARRAY_MEM_1, ARRAY_MEM_4, GRID, BLOCK, NFLCHZ, PRESET, DPMIN, PRESES,
									SSLOPE, dt, DX, ANGLAT, BETA, IWET_d, IALL_d, H_d, etl_d, VARCHZ_d, qm_d,
									iact_d, qxl_d, qyl_d, etu_d, qxu_d, qyu_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecHydmodX = tsecHydmodX + calcElapsedTime( &start, &end );


					// TVD_X
					clock_gettime( CLOCK_REALTIME, &start );

					driverTVDX( ARRAY_MEM_4, GRID, BLOCK, dt, DX, IWET_d, iact_d, H_d, etl_d, qxl_d, qyl_d,
								etu_d, qxu_d, qyu_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecTvdX = tsecTvdX + calcElapsedTime( &start, &end );

					if( debug )
					{
						//printf("\ntime: %.2f\tnumstep: %u",timeSim,numStep);
						outputDebug(	IMAX, JMAX, DX, ARRAY_MEM_4, numStep, timeSim, "TDVX",
										etl_d, qxl_d, qyl_d, etu_d, qxu_d, qyu_d,
										etl, qxl, qyl, etu, qxu, qyu);
					}

					//	================================== Y Direction ======================================	//

					// HYDBND_Y
					clock_gettime( CLOCK_REALTIME, &start );

					driverHydbnd(	IMAX, DX, NET1, NET2, NET3, NET4, NET8, NET9, NQX1, NQX2, NQX8, NQX9, NQY1,
									NQY2, NQY8, NQY9, NQM9, NCUL, NDATASET, NUMDATAM, PRESET, timeSim, NUMDATA_d,
									TDATA_d, VDATA_d, ET1_d, ET2_d, ET3_d, ET4_d, ET8_d, ET9_d, QX1_d, QX2_d,
									QX8_d, QX9_d, QY1_d, QY2_d, QY8_d, QY9_d, QM9_d, CUL_d, H_d,
									etu_d, qxu_d, qyu_d, qm_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecHydbndY = tsecHydbndY + calcElapsedTime( &start, &end );


					// Reset variables
					clock_gettime( CLOCK_REALTIME, &start );

					driverReset( GRID, BLOCK, IALL_d, etu_d, qxu_d, qyu_d, etl_d, qxl_d, qyl_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecResetY = tsecResetY + calcElapsedTime( &start, &end );


					// HYDMOD_Y
					clock_gettime( CLOCK_REALTIME, &start );

					driverHYDMODY(	ARRAY_MEM_1, ARRAY_MEM_4, GRID, BLOCK, NFLCHZ, PRESET, DPMIN, PRESES,
									SSLOPE, dt, DX, ANGLAT, BETA, IWET_d, IALL_d, H_d, etl_d, VARCHZ_d, qm_d,
									iact_d, qxl_d, qyl_d, etu_d, qxu_d, qyu_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecHydmodY = tsecHydmodY + calcElapsedTime( &start, &end );


					// TVD_Y
					clock_gettime( CLOCK_REALTIME, &start );

					driverTVDY(	ARRAY_MEM_4, GRID, BLOCK, dt, DX, IWET_d, iact_d, H_d, etl_d, qxl_d, qyl_d,
								etu_d, qxu_d, qyu_d );

					clock_gettime( CLOCK_REALTIME, &end );
					tsecTvdY = tsecTvdY + calcElapsedTime( &start, &end );
				}

				// Update timing info for hydrodynamic calculations
				clock_gettime( CLOCK_REALTIME, &endCalcs );
				tsecCalcs = tsecCalcs + calcElapsedTime( &startCalcs, &endCalcs );
			}


			//	====================================== Output data ==========================================	//

			// Only the master thread can interact with the GPU
			#pragma omp master
			{
				// Copy water level data back to the host
				cudaMemcpy( etu, etu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );

				if( timeSim > timeMon && NMONIT > 0 )
				{
					// Copy velocity data back to host
					cudaMemcpy( qxu, qxu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );
					cudaMemcpy( qyu, qyu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );

					// Update transfer flag
					monPoint = true;
				}

				if( (timeSim > timeOut) && !monPoint )
				{
					// Copy velocity data back to host
					cudaMemcpy( qxu, qxu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );
					cudaMemcpy( qyu, qyu_d, ARRAY_MEM_4, cudaMemcpyDeviceToHost );
				}

				// Reset transfer flag
				monPoint = false;
			}

			// Output threads wait for master thread to finish copying data back to the host
			if( barrierCheck )
			{
				#pragma omp barrier
			}

			// Update max water elevation for each cell
			if(  cpuThreadId == 1 ||
				(cpuThreadId == 0 && cpuThread1Exit == true) )
			{
				calcMaxWaterLvl( ARRAY_MEM_1, etu, etmax );
				//printf("\ncalcMaxWaterLvl - time: %f\t numstep: %u\t cpuThreadId: %u\t cpuThread1Exit: %u\t barrierCheck: %u", timeSim, numStep, cpuThreadId, cpuThread1Exit, barrierCheck);
			}

			// Ouput monitoring point data
			if( (cpuThreadId == 2 && timeSim > timeMon && NMONIT > 0) ||
				(cpuThreadId == 0 && timeSim > timeMon && cpuThread2Exit == true && NMONIT > 0) )
			{
				outputMonPoints(	fileMonPoints, ARRAY_MEM_1, JMAX, NMONIT, numStep, DX, TMONIT, timeSim,
									IMONIT, JMONIT, H, etu, qxu, qyu, timeMon );
			}

			// Ouput whole domain data
			if( (cpuThreadId == 3 && (timeSim > timeOut)) ||
				(cpuThreadId == 0 && (timeSim > timeOut) && cpuThread3Exit == true) )
			{
				printf("\nTime step: %9u\t;\tTime (s): %f", numStep, timeSim);
				outputDomain( fileDomain, IMAX, JMAX, DX, TPRINT, timeSim, IWET, H, etu, qxu, qyu, timeOut );
//				printf("\noutputDomain - time: %f\t numstep: %u\t cpuThreadId: %u\t cpuThread3Exit: %u\t barrierCheck: %u", timeSim, numStep, cpuThreadId, cpuThread3Exit, barrierCheck);
			}
		}

		//	========================================== End of main loop =========================================	//

		// Update barrierCheck once output threads leave the main loop to avoid master thread hanging
		barrierCheck = false;
		if( cpuThreadId == 1 )
			cpuThread1Exit = true;
		if( cpuThreadId == 2 )
			cpuThread2Exit = true;
		if( cpuThreadId == 3 )
			cpuThread3Exit = true;

		// Make sure all threads have finished
		#pragma omp barrier
	}


	// Modelling complete
	printf( "\n\n\t\t*** MODELLING COMPLETE ***\n\n" );

	// Output max water elevation data
	outputMaxWaterLvl( fileDomain, IMAX, JMAX, DX, H, etmax );

	// Process output data for plotting
	//process_output_data_( &IMAX, &JMAX, &DX, &TIMESM, &TPRINT );


	// Output timing data to log file
	clock_gettime( CLOCK_REALTIME, &endTotal );
	double tsecTotal = calcElapsedTime( &startTotal, &endTotal );

	outputTiming( fileTiming, "\n\n\n\nHYDRO CALCS:   ", tsecCalcs );

	outputTiming( fileTiming, "\n\n\n\tHYDBNDX:   ", tsecHydbndX );
	outputTiming( fileTiming, "\n\n\tRESETX:    ", tsecResetX );
	outputTiming( fileTiming, "\n\n\tHYDMODX:   ", tsecHydmodX );
	outputTiming( fileTiming, "\n\n\tTVDX:      ", tsecTvdX );

	outputTiming( fileTiming, "\n\n\n\tHYDBNDY:   ", tsecHydbndY );
	outputTiming( fileTiming, "\n\n\tRESETY:    ", tsecResetY );
	outputTiming( fileTiming, "\n\n\tHYDMODY:   ", tsecHydmodY );
	outputTiming( fileTiming, "\n\n\tTVDY:      ", tsecTvdY );

	outputTiming( fileTiming, "\n\n\n\nTOTAL TIME:    ", tsecTotal );


	time_t endDate;
	time( &endDate );

	fileTiming	<< "\n\n\n*******************************************************************\n"
				<< " FINISH DATE AND TIME: " << ctime(&endDate)
				<< "*******************************************************************";

	// Close output files
	if( NMONIT > 0 )
		fileMonPoints.close();

	fileDomain.close();
	fileTiming.close();


	//	======================================== Deallocate host memory =====================================	//

	// Deallocate main hydrodynamic arrays
	cudaFreeHost( H );
	cudaFreeHost( etu );
	cudaFreeHost( qxu );
	cudaFreeHost( qyu );
	cudaFreeHost( etl );
	cudaFreeHost( qxl );
	cudaFreeHost( qyl );
	cudaFreeHost( VARCHZ );
	cudaFreeHost( qm );
	cudaFreeHost( etmax );
	cudaFreeHost( uvmax );

	// Deallocate monitoring point arrays
	if( NMONIT > 0 )
	{
		delete[] IMONIT;
		delete[] JMONIT;
	}

	//Deallocate domain description array
	cudaFreeHost( IWET );


	//	======================================= Deallocate device memory ====================================	//

	// Deallocate time series arrays
	cudaFree( NUMDATA_d );
	cudaFree( TDATA_d );
	cudaFree( VDATA_d );

	// Deallocate BC arrays
	cudaFree( ET1_d );
	cudaFree( ET2_d );
	cudaFree( ET3_d );
	cudaFree( ET4_d );
	cudaFree( ET8_d );
	cudaFree( ET9_d );

	cudaFree( QX1_d );
	cudaFree( QX2_d );
	cudaFree( QX8_d );
	cudaFree( QX9_d );

	cudaFree( QY1_d );
	cudaFree( QY2_d );
	cudaFree( QY8_d );
	cudaFree( QY9_d );

	cudaFree( QM9_d );
	cudaFree( CUL_d );

	// Deallocate domain description arrays
	cudaFree( IWET_d );
	cudaFree( IALL_d );
	cudaFree( iact_d );

	// Deallocate main hydrodynamic arrays
	cudaFree( H_d );
	cudaFree( etu_d );
	cudaFree( qxu_d );
	cudaFree( qyu_d );
	cudaFree( VARCHZ_d );
	cudaFree( qm_d );
	cudaFree( etl_d );
	cudaFree( qxl_d );
	cudaFree( qyl_d );


	// Clean up all runtime-related resources
	cuCtxDetach(ctx);
	cudaThreadExit();

	return 0;
}







/* Old host calls

active_cells_( &IMAX, &JMAX, &PRESET, H, etu, IALL, iact );

time_step_( &IMAX, &JMAX, &DTMIN, &DTMAX, &CRANT, &DX, H, etu, qxu, qyu, iact, &dt );

wetting_( &IMAX, &JMAX, &PRESET, &PRESET2, IWET, iact, etu );

hydbnd_(	&IMAX, &JMAX, &NET1, &NET2, &NET3, &NET4, &NET8, &NET9,
			&NQX1, &NQX2, &NQX8, &NQX9, &NQY1, &NQY2, &NQY8, &NQY9, &NQM9, &NCUL,
			&NDATASET, &NUMDATAM, NUMDATA, &timeSim, &DX, &PRESET, H, TDATA, VDATA,
			ET1, ET2, ET3, ET4, ET8, ET9,
			QX1, QX2, QX8, QX9, QY1, QY2, QY8, QY9, QM9, CUL,
			etu, qxu, qyu, qm );
*/

