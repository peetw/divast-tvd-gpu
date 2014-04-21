#ifndef FILEIO_H
#define FILEIO_H

#include <string>
#include <vector>

template<typename T> struct esriGrid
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
    int num_cols;
    int num_rows;
    double origin_x;
    double origin_y;
    float cell_size;
    double no_data;
    std::vector<std::vector<T>> data;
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
private:
    // Variables
    esriGrid<unsigned int> domain;
    esriGrid<float> elevGround;
    esriGrid<float> chz;
    esriGrid<float> elevWater;
    esriGrid<float> qx;
    esriGrid<float> qy;
    esriGrid<float> qz;

    // Accessors
    template<typename T> esriGrid<T> readEsriGrid(const std::string filename) const;
};

#endif // FILEIO_H
