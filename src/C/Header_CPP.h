#ifndef _HEADER_CPP_H_
#define _HEADER_CPP_H_

// Include directives
#include <cstdio>
#include <cmath>
#include <time.h>
#include <iostream>
#include <fstream>
#include <iomanip>

// Select to use from std namespace
using std::ofstream;
using std::ostream;
using std::scientific;

// C Declarations
void readFilenames( const size_t, const char*, char*, char*, char*, char*, char*, char*, char*, char* );

void calcMaxWaterLvl( const size_t, const float*, float* );

void calcBedShearStress(	const int, const int, const int, const int,
							const float*, const float*, const float*, const float*, const float*,
							float*, float*, float* );

void outputMonPoints(	ostream&, const size_t, const int, const int, const int, const float, const float,
						const float, const int*, const int*, const float*, const float*, const float*, const float*,
						const float*, const float*, float& );

void outputDomain(	ostream&, const int, const int, const float, const float, const float, const bool*,
					const float*, const float*, const float*, const float*, const float*, const float*, float& );

void outputMaxWaterLvl(	ostream&, const int, const int, const float, const float*, const float* );

void outputMaxBedStress( ostream&, const int, const int, const float, const float* );


double calcElapsedTime( const struct timespec*, const struct timespec* );

void outputTiming( ostream&, const char*, const double );


#endif // _HEADER_CPP_H_
