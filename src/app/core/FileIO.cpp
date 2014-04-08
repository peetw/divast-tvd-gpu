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
    domain = readEsriGrid(filename);
}

void FileIO::readDemEsri(const std::string filename)
{
    elevGround = readEsriGrid(filename);
}

void FileIO::readChzEsri(const std::string filename)
{
    chz = readEsriGrid(filename);
}

void FileIO::readDpEsri(const std::string filename)
{
    elevWater = readEsriGrid(filename);
}

void FileIO::readQxEsri(const std::string filename)
{
    qx = readEsriGrid(filename);
}

void FileIO::readQyEsri(const std::string filename)
{
    qy = readEsriGrid(filename);
}

void FileIO::readQzEsri(const std::string filename)
{
    qz = readEsriGrid(filename);
}

void FileIO::readInitialVals(const std::string filename)
{
    // Open file
    std::ifstream file(filename.c_str());

    // Check file
    if (!file.is_open()) {
        std::string err = "Unable to open input file: \"" + filename + "\"";
        throw std::runtime_error(err.c_str());
    }

    // Read header
    std::string buf;
    getline(file, buf);

    // Read data once to get imax and jmax
    size_t imax = 0;
    size_t jmax = 0;
    size_t num_elems = 0;
    while (getline(file, buf)) {
        std::istringstream iss(buf);
        int i = 0;
        int j = 0;
        iss >> i >> j;
        imax = (i > imax ? i : imax);
        jmax = (j > jmax ? j : jmax);
        if (i <= 0 || j <= 0) {
            std::string err = "Negative I or J index in input file: \"" + filename + "\"";
            throw std::runtime_error(err.c_str());
        } else {
            num_elems++;
        }
    }

    // Check that file contains correct number of elements
    if (num_elems != imax * jmax) {
        std::string err = "Incorrect number of elements in input file: \"" + filename + "\"";
        throw std::runtime_error(err.c_str());
    }

    // Allocate arrays and reset file position
    elevGround = std::vector<std::vector<float>>(imax, std::vector<float>(jmax, 0));
    elevWater = std::vector<std::vector<float>>(imax, std::vector<float>(jmax, 0));
    chz = std::vector<std::vector<float>>(imax, std::vector<float>(jmax, 0));
    qx = std::vector<std::vector<float>>(imax, std::vector<float>(jmax, 0));
    qy = std::vector<std::vector<float>>(imax, std::vector<float>(jmax, 0));
    qz = std::vector<std::vector<float>>(imax, std::vector<float>(jmax, 0));
    domain = std::vector<std::vector<float>>(imax, std::vector<float>(jmax, 0));
    file.seekg(0, file.beg);

    // Read header
    getline(file, buf);

    // Read data
    while (getline(file, buf)) {
        iss >> i >> j;  // j should increase most rapidly, i.e. traverse along rows

        iss >> elevGround >> elevWater >> chz >> qx >> qy >> qz >> domain;
    }
}

//
// Private
//

esriGrid FileIO::readEsriGrid(const std::string filename) const
{
    // Open file
    std::ifstream file(filename.c_str());

    // Check file
    if (!file.is_open()) {
        std::string err = "Unable to open input file: \"" + filename + "\"";
        throw std::runtime_error(err.c_str());
    }

    // Read header
    std::string buf;
    int num_cols = 0;
    int num_rows = 0;
    esriGrid data;
    file >> buf >> num_cols
         >> buf >> num_rows
         >> buf >> data.origin_x
         >> buf >> data.origin_y
         >> buf >> data.cell_size
         >> buf >> data.no_data;

    // Check format
    if (num_cols < 3 || num_rows < 3 || (data.origin_x < 0.0 && data.origin_y < 0.0) || data.cell_size <= 0.0) {
        std::string err = "Incorrect format for input file: \"" + filename + "\"";
        throw std::runtime_error(err.c_str());
    }

    // Only initialize after format check since num_cols might be negative in file
    // and data.num_cols is unsigned
    data.num_cols = num_cols;
    data.num_rows = num_rows;

    // Read elevations from file
    for (size_t i = 0; i < data.num_rows; ++i) {
        // Get line
        std::string line;
        getline(file, line);
        std::istringstream iss(line);

        // Read in values from line and store in vector
        for (std::size_t j = 0; j < data.num_cols; ++j) {
            float val;
            iss >> val;
            data.data[i].push_back(val);
        }
    }

    return data;
}
