#include "Header_CPP.h"

// Chezy declaration
float chezy( const int, const int, const float, const float, const float, const float );


// Calculate bed shear stress
void calcBedShearStress(	const int IMAX, const int JMAX, const int NFLCHZ, const int PRESET,
							const float* VARCHZ, const float* H, const float* etu, const float* qxu, const float* qyu,
							float* tbx, float* tby, float* taumax )
{
	// Constants
	const float RHO = 1000.0f;
	const float GRAV = 9.81f;

	// Loop over cells
	for( unsigned int j = 1; j < JMAX-1; j++ )
	{
		for( unsigned int i = 1; i < IMAX-1; i++ )
		{
			const unsigned int indx = i + j*IMAX;

			// Water depth
			const float DP = H[indx] + etu[indx];

			// Check cell is active
			if( DP > PRESET )
			{
				// Bed shear stress
				const float CHZ = chezy( NFLCHZ, PRESET, VARCHZ[indx], DP, qxu[indx], qyu[indx] );
				const float tmp = ( RHO*GRAV*sqrt(pow(qxu[indx],2) + pow(qyu[indx],2)) ) / pow(DP*CHZ,2);

				// Update bed shear stress
				tbx[indx] = qxu[indx] * tmp;
				tby[indx] = qyu[indx] * tmp;

				const float tau = sqrt( pow(tbx[indx],2) + pow(tby[indx],2) );

				if( tau > taumax[indx] )
					taumax[indx] = tau;
			}
			else
			{
				tbx[indx] = 0.0f;
				tby[indx] = 0.0f;
			}
		}
	}
}


// Determine chezy roughness coefficient
float chezy( const int NFLCHZ, const int PRESET, const float VARCHZ, const float DP, const float QX, const float QY )
{
	float chz;

	if( NFLCHZ == 1 )
	{
		chz = VARCHZ;
	}
	else if( NFLCHZ == 2 )
	{
		chz = pow(DP, 0.166667f) / VARCHZ;
	}
	else if( NFLCHZ == 3 )
	{
		// C-W transitional flow, i.e. Re ~ 2000-4000
		// IMPORTANT: DP > k/12 otherwise C will be negative (applies to NFL4 as well)
		float reNum = 4.0f * sqrt(pow(QX,2)+pow(QY,2)) / 1.3E-6f;

		if( reNum < 500.0f )
			reNum = 500.0f;

		float tmp = VARCHZ / (12.0f*DP);
		float chzold = -18.0f * log10(tmp);

		chz = -18.0f * log10(tmp + 5.0f/(reNum*18.0f)*chzold);

		while( fabs(chz - chzold) > 0.5f )
		{
			chzold = chz;
			chz = -18.0f * log10(tmp + 5.0f/(reNum*18.0f)*chzold);
		}
	}
	else if( NFLCHZ == 4 )
	{
		// C-W fully rough flow i.e. Re >> 1000
		chz = -18.0f * log10( VARCHZ / ( 12.0f*DP ) );
	}

	// Chezy is always greater when using NFL4 vs NFL3
	return chz;
}
