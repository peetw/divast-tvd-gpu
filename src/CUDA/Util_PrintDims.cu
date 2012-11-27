#include "Header_CU.h"

// Print kernel execution dimensions
void printDimensions( const dim3 GRID, const dim3 BLOCK )
{
	printf("\n\nGRID.x: %u\nGRID.y: %u\nBLOCK.x: %u\nBLOCK.y: %u", GRID.x, GRID.y, BLOCK.x, BLOCK.y);
}
