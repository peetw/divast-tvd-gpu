#include "Header_CPP.h"

void readFilenames( const size_t STR_LEN, const char* FILE_NAME, char* filenameParamsIn, char* filenameTSeriesIn,
					char* filenameBCIn, char* filenameMPointsIn, char* filenameDomainIn, char* filenameIValsIn,
					char* filenameMPointsOut, char* filenameDomainOut )
{
	std::ifstream fileFilenames;
	fileFilenames.open( FILE_NAME );

	fileFilenames.getline( filenameParamsIn,   STR_LEN );
	fileFilenames.getline( filenameTSeriesIn,  STR_LEN );
	fileFilenames.getline( filenameBCIn,       STR_LEN );
	fileFilenames.getline( filenameMPointsIn,  STR_LEN );
	fileFilenames.getline( filenameDomainIn,   STR_LEN );
	fileFilenames.getline( filenameIValsIn,    STR_LEN );
	fileFilenames.getline( filenameMPointsOut, STR_LEN );
	fileFilenames.getline( filenameDomainOut,  STR_LEN );

	fileFilenames.close();
}
