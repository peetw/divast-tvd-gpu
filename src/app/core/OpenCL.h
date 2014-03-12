#ifndef OPENCL_H
#define OPENCL_H

#include <CL/cl.hpp>

class OpenCL
{
public:
    OpenCL();
    void setPlatform(const cl::Platform plat);
    void setDevice(const cl::Device dev);
    void setNumCores(cl::Device, const int num);
private:
    cl::Platform platform;
    cl::Context context;
    cl::Device device;
    cl::CommandQueue queue;
};

#endif // OPENCL_H
