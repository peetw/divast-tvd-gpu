#include "OpenCL.h"

#include <QString>

// Anonymous namespace
namespace {
    QString formatProfile(const std::string profile);
    QString formatExtensions(std::string extensions);
    QString formatDeviceType(const long unsigned int type_enum);
    QString formatFreq(const unsigned int freq);
    QString formatMemSize(const long unsigned int mem_size);
}

// Constructors
OpenCL::OpenCL()
{
    getHardwareDetails();
}

// Destructors

// Public accessor methods
std::vector<PlatformDetails> OpenCL::getPlatformList() {
    return platformList;
}

PlatformDetails OpenCL::getPlatformDetails(const int idx) {
    return platformList[idx];
}

DeviceDetails OpenCL::getDeviceDetails(const int platform_idx, const int device_idx) {
    return platformList[platform_idx].devices[device_idx];
}

// Public mutator methods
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

// Private accessor methods

// Private mutator methods
void OpenCL::getHardwareDetails()
{
    // Get list of available platforms (drivers)
    std::vector<cl::Platform> platforms;
    cl::Platform::get(&platforms);

    // Populate info for each available platform and its devices
    for (size_t i = 0; i < platforms.size(); i++) {
        cl::Platform platform(platforms[i]);
        PlatformDetails platform_details;
        platform_details.platform = platform;
        platform_details.name = platform.getInfo<CL_PLATFORM_NAME>().c_str();
        platform_details.vendor = platform.getInfo<CL_PLATFORM_VENDOR>().c_str();
        platform_details.openCLVer = platform.getInfo<CL_PLATFORM_VERSION>().c_str();
        platform_details.profile = formatProfile(platform.getInfo<CL_PLATFORM_PROFILE>());
        platform_details.extensions = formatExtensions(platform.getInfo<CL_PLATFORM_EXTENSIONS>());

        // Get list of devices on this platform
        std::vector<cl::Device> devices;
        platforms[i].getDevices(CL_DEVICE_TYPE_ALL, &devices);

        // Populate info for devices on this platform
        for (size_t j = 0; j < devices.size(); j++) {
            cl::Device device(devices[j]);
            DeviceDetails device_details;
            device_details.device = device;
            device_details.name = device.getInfo<CL_DEVICE_NAME>().c_str();
            device_details.type = formatDeviceType(device.getInfo<CL_DEVICE_TYPE>());
            device_details.vendor = device.getInfo<CL_DEVICE_VENDOR>().c_str();
            device_details.openCLVer = device.getInfo<CL_DEVICE_VERSION>().c_str();
            device_details.profile = formatProfile(device.getInfo<CL_DEVICE_PROFILE>());
            device_details.computeUnits = device.getInfo<CL_DEVICE_MAX_COMPUTE_UNITS>();
            device_details.clockFreq = formatFreq(device.getInfo<CL_DEVICE_MAX_CLOCK_FREQUENCY>());
            device_details.globalMem = formatMemSize(device.getInfo<CL_DEVICE_GLOBAL_MEM_SIZE>());
            device_details.constantMem = formatMemSize(device.getInfo<CL_DEVICE_MAX_CONSTANT_BUFFER_SIZE>());
            device_details.localMem = formatMemSize(device.getInfo<CL_DEVICE_LOCAL_MEM_SIZE>());
            device_details.extensions = formatExtensions(device.getInfo<CL_DEVICE_EXTENSIONS>());

            // Add device to list of devices on this platform
            platform_details.devices.push_back(device_details);
        }

        // Store info
        platformList.push_back(platform_details);
    }
}

// Anonymous namespace
namespace {
    QString formatProfile(const std::string profile)
    {
        QString formatted_profile = "Unknown";
        if (profile == "FULL_PROFILE") {
            formatted_profile = "Full";
        } else if (profile == "EMBEDDED_PROFILE") {
            formatted_profile = "Embedded";
        }
        return formatted_profile;
    }

    QString formatExtensions(std::string extensions)
    {
        std::transform(extensions.begin(), extensions.end(), extensions.begin(), [](const char ch) {
            return ch == ' ' ? '\n' : ch;
        });
        return extensions.c_str();
    }

    QString formatDeviceType(const long unsigned int type_enum)
    {
        QString type = "Unknown";
        if (type_enum == CL_DEVICE_TYPE_DEFAULT) {
            type = "Default";
        } else if (type_enum == CL_DEVICE_TYPE_CPU) {
            type = "CPU";
        } else if (type_enum == CL_DEVICE_TYPE_GPU) {
            type = "GPU";
        } else if (type_enum == CL_DEVICE_TYPE_ACCELERATOR) {
            type = "Accelerator";
        }
        return type;
    }

    QString formatFreq(const unsigned int freq)
    {
        QString formatted_freq = "Invalid clock frequency";
        if (freq > 0 && freq < 1000) {
            formatted_freq = QString::number(freq, 'f', 0) + " MHz";
        } else if (freq >= 1000 && freq < 1000*1000) {
            formatted_freq = QString::number(freq / 1000, 'g', 3) + " GHz";
        }
        return formatted_freq;
    }

    QString formatMemSize(const long unsigned int mem_size)
    {
        QString formatted_mem_size = "Invalid memory size";
        if (mem_size > 0 && mem_size < 1024) {
            formatted_mem_size = QString::number(mem_size, 'f', 0) + " B";
        } else if (mem_size >= 1024 && mem_size < 1024*1024) {
            formatted_mem_size = QString::number(mem_size / 1024.0, 'g', 3) + " kB";
        } else if (mem_size >= 1024*1024 && mem_size < 1024*1024*1024) {
            formatted_mem_size = QString::number(mem_size / (1024.0*1024.0), 'g', 3) + " MB";
        } else if (mem_size >= 1024*1024*1024) {
            formatted_mem_size = QString::number(mem_size / (1024.0*1024.0*1024.0), 'g', 3) + " GB";
        }
        return formatted_mem_size;
    }
}
