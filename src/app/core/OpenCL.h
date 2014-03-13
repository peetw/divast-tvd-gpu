#ifndef OPENCL_H
#define OPENCL_H

#include <QString>
#include <CL/cl.hpp>

struct DeviceDetails {
    cl::Device device;
    QString name;
    QString type;
    QString vendor;
    QString openCLVer;
    QString profile;
    unsigned int computeUnits;
    QString clockFreq;
    QString globalMem;
    QString constantMem;
    QString localMem;
    QString extensions;
};

struct PlatformDetails {
    cl::Platform platform;
    QString name;
    QString vendor;
    QString openCLVer;
    QString profile;
    QString extensions;
    std::vector<DeviceDetails> devices;
};

class OpenCL
{
public:
    // Constructors
    OpenCL();

    // Destructors

    // Variables

    // Methods - Accessors
    std::vector<PlatformDetails> getPlatformList();
    PlatformDetails getPlatformDetails(const int idx);
    DeviceDetails getDeviceDetails(const int platform_idx, const int device_idx);

    // Methods - Mutators
    void setPlatform(const cl::Platform plat);
    void setDevice(const cl::Device dev);
    void setNumCores(cl::Device, const int num);
private:
    // Variables
    std::vector<PlatformDetails> platformList;
    cl::Platform platform;
    cl::Context context;
    cl::Device device;
    cl::CommandQueue queue;

    // Methods - Accessors

    // Methods - Mutators
    void getHardwareDetails();
};

#endif // OPENCL_H
