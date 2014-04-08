#ifndef FILEIO_H
#define FILEIO_H

#include <string>
#include <vector>

struct esriGrid
{
    // Constructor
    esriGrid() :
        num_cols(0),
        num_rows(0),
        origin_x(-1.0),
        origin_y(-1.0),
        cell_size(0.0f),
        no_data(0.0) {}

    // Data
    unsigned int num_cols;
    unsigned int num_rows;
    double origin_x;
    double origin_y;
    float cell_size;
    double no_data;
    std::vector<std::vector<float>> data;
};

class FileIO
{
public:
    // Constructors
    FileIO();

    // Accessors

    // Mutators
    void readDomainEsri(const std::string filename);
    void readDemEsri(const std::string filename);
    void readChzEsri(const std::string filename);
    void readDpEsri(const std::string filename);
    void readQxEsri(const std::string filename);
    void readQyEsri(const std::string filename);
    void readQzEsri(const std::string filename);

    void readInitialVals(const std::string filename);
private:
    // Variables
    std::vector<std::vector<unsigned int>> domain;
    std::vector<std::vector<float>> elevGround;
    std::vector<std::vector<float>> chz;
    std::vector<std::vector<float>> elevWater;
    std::vector<std::vector<float>> qx;
    std::vector<std::vector<float>> qy;
    std::vector<std::vector<float>> qz;

    // Accessors
    esriGrid readEsriGrid(const std::string filename) const;
};

#endif // FILEIO_H
