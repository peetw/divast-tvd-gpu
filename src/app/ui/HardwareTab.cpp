#include "HardwareTab.h"
#include "ui_HardwareTab.h"

#include <QString>
#include <string>
#include <algorithm>

#include <CL/cl.hpp>

#include "core/OpenCL.h"

HardwareTab::HardwareTab(OpenCL *opencl, QWidget *parent) :
    QWidget(parent),
    ui(new Ui::HardwareTab),
    opencl(opencl)
{
    ui->setupUi(this);
    getHardwareDetails();
}

HardwareTab::~HardwareTab()
{
    delete ui;
}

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

void HardwareTab::getHardwareDetails()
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

    // Populate platform comboBox
    QStringList items;
    for (auto it = platformList.begin(); it != platformList.end(); ++it) {
        items << it->name;
    }
    ui->platformNameVal->addItems(items);
}

void HardwareTab::on_platformNameVal_currentIndexChanged(const int idx)
{
    // Update current platform comboBox index
    currentPlatform = idx;

    // Update info for selected platform
    ui->platformVendorVal->setText(platformList[idx].vendor);
    ui->platformOpenCLVerVal->setText(platformList[idx].openCLVer);
    ui->platformProfileVal->setText(platformList[idx].profile);
    ui->platformExtensionsVal->setText(platformList[idx].extensions);

    // Populate device comboBox for selected platform
    ui->deviceNameVal->clear();
    QStringList items;
    for (auto it = platformList[idx].devices.begin(); it != platformList[idx].devices.end(); ++it) {
        items << it->type + ": " + it->name;
    }
    ui->deviceNameVal->addItems(items);

    // Pass selected platform to OpenCL handler
    opencl->setPlatform(platformList[idx].platform);
}

void HardwareTab::on_deviceNameVal_currentIndexChanged(const int idx)
{
    // Get selected device details
    DeviceDetails dev_details = platformList[currentPlatform].devices[idx];

    // Pass selected device to OpenCL handler
    opencl->setDevice(dev_details.device);

    // Update info for selected device
    ui->deviceVendorVal->setText(dev_details.vendor);
    ui->deviceOpenCLVerVal->setText(dev_details.openCLVer);
    ui->deviceProfileVal->setText(dev_details.profile);
    ui->deviceComputeUnitsVal->setText(QString::number(dev_details.computeUnits, 'f', 0));
    if (dev_details.type == "CPU" && dev_details.extensions.contains("cl_ext_device_fission")) {
        ui->deviceNumCores->setEnabled(true);
        ui->deviceNumCoresVal->setEnabled(true);
        QStringList items;
        for (unsigned int i = 1; i <= dev_details.computeUnits; i++) {
            items << QString::number(i, 'f', 0);
        }
        ui->deviceNumCoresVal->blockSignals(true);
        ui->deviceNumCoresVal->addItems(items);
        ui->deviceNumCoresVal->blockSignals(false);
        ui->deviceNumCoresVal->setCurrentIndex(dev_details.computeUnits-1);
    } else {
        ui->deviceNumCores->setEnabled(false);
        ui->deviceNumCoresVal->setEnabled(false);
        ui->deviceNumCoresVal->clear();
    }
    ui->deviceClockFreqVal->setText(dev_details.clockFreq);
    ui->deviceGlobalMemVal->setText(dev_details.globalMem);
    ui->deviceConstantMemVal->setText(dev_details.constantMem);
    ui->deviceLocalMemVal->setText(dev_details.localMem);
    ui->deviceExtensionsVal->setText(dev_details.extensions);
}

void HardwareTab::on_deviceNumCoresVal_currentIndexChanged(const int idx)
{
    // Get selected device details
    const int dev_idx = ui->deviceNameVal->currentIndex();
    DeviceDetails dev_details = platformList[currentPlatform].devices[dev_idx];

    // Pass number of cores to OpenCL handler
    if (dev_details.type == "CPU" && dev_details.extensions.contains("cl_ext_device_fission")) {
        opencl->setNumCores(dev_details.device, idx+1);
    }
}
