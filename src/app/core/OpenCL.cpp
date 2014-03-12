#include "OpenCL.h"

OpenCL::OpenCL()
{
}

void OpenCL::setPlatform(const cl::Platform plat)
{
    // Set platform
    platform = plat;
}

void OpenCL::setDevice(const cl::Device dev)
{
    // Set device
    device = dev;

    // Create context on selected platform and device
    cl_context_properties context_props[] = {CL_CONTEXT_PLATFORM, (cl_context_properties) platform(), 0};
    context = cl::Context(device, context_props);

    // Create command queue on selected device
    queue = cl::CommandQueue(context, device);
}

void OpenCL::setNumCores(cl::Device dev, const int num)
{
    // Split device according to number of cores
    cl_device_partition_property partition_props[] = {CL_DEVICE_PARTITION_EQUALLY, num, 0};
    std::vector<cl::Device> devices;
    dev.createSubDevices(partition_props, &devices);

    // Set new device and recreate context and command queue
    setDevice(devices[0]);
}
