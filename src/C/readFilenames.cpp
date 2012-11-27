#include "Header_CPP.h"

void readFilenames( const size_t STR_LEN, const string FILE_NAME, char* filenameParams, char* filenameTSeries,
					char* filenameBC, char* filenameMPoints, char* filenameDomain, char* filenameIVals )
{
	std::ifstream fileFilenames;
	fileFilenames.open( FILE_NAME.c_str() );

	fileFilenames.getline( filenameParams,   STR_LEN );
	fileFilenames.getline( filenameTSeries,  STR_LEN );
	fileFilenames.getline( filenameBC,       STR_LEN );
	fileFilenames.getline( filenameMPoints,  STR_LEN );
	fileFilenames.getline( filenameDomain,   STR_LEN );
	fileFilenames.getline( filenameIVals,    STR_LEN );

	fileFilenames.close();
}
