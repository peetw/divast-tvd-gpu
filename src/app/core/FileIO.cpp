// Class header
#include "FileIO.h"

// System includes
#include <fstream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

//
// Public
//

// Constructors
FileIO::FileIO()
{
}

// Mutators
void FileIO::readDomainEsri(const std::string filename)
{
    domain = readEsriGrid<unsigned int>(filename);
}

void FileIO::readDemEsri(const std::string filename)
{
    elevGround = readEsriGrid<float>(filename);
}

void FileIO::readChzEsri(const std::string filename)
{
    chz = readEsriGrid<float>(filename);
}

void FileIO::readDpEsri(const std::string filename)
{
    elevWater = readEsriGrid<float>(filename);
}

void FileIO::readQxEsri(const std::string filename)
{
    qx = readEsriGrid<float>(filename);
}

void FileIO::readQyEsri(const std::string filename)
{
    qy = readEsriGrid<float>(filename);
}

void FileIO::readQzEsri(const std::string filename)
{
    qz = readEsriGrid<float>(filename);
}


//
// Private
//

template<typename T> esriGrid<T> FileIO::readEsriGrid(const std::string filename) const
{
    // Open and check file
    std::ifstream file(filename.c_str());
    if (!file.is_open()) {
        std::string err = "Unable to open input file: \"" + filename + "\"";
        throw std::runtime_error(err.c_str());
    }

    // Initialize ESRI grid and read header
    esriGrid<T> data;
    std::string buf;
    file >> buf >> data.num_cols
         >> buf >> data.num_rows
         >> buf >> data.origin_x
         >> buf >> data.origin_y
         >> buf >> data.cell_size
         >> buf >> data.no_data;

    // Check format
    if (data.num_cols < 3 || data.num_rows < 3) {
        std::string err = "Incorrect number of cols / rows: \"" + filename + "\"";
        throw std::runtime_error(err.c_str());
    } else if (data.origin_x < 0.0 && data.origin_y < 0.0) {
        std::string err = "Negative origin co-ordinates not allowed: \"" + filename + "\"";
        throw std::runtime_error(err.c_str());
    } else if (data.cell_size <= 0.0) {
        std::string err = "Cell size must be positive: \"" + filename + "\"";
        throw std::runtime_error(err.c_str());
    }

    // Read grid data from file
    for (int i = 0; i < data.num_rows; ++i) {
        // Get line
        std::string line;
        getline(file, line);
        std::istringstream iss(line);
        std::vector<T> line_vals;

        // Read in values from line and store in vector
        for (int j = 0; j < data.num_cols; ++j) {
            T val;
            iss >> val;
            line_vals.push_back(val);
        }
        data.data.push_back(line_vals);
    }

    return data;
}
