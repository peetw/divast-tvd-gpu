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
    populatePlatformComboBox();
}

HardwareTab::~HardwareTab()
{
    delete ui;
}

void HardwareTab::populatePlatformComboBox()
{
    // Populate platform comboBox
    QStringList items;
    for (auto it = opencl->getPlatformList().begin(); it != opencl->getPlatformList().end(); ++it) {
        items << it->name;
    }
    ui->platformNameVal->addItems(items);
}

void HardwareTab::on_platformNameVal_currentIndexChanged(const int idx)
{
    // Update current platform comboBox index
    currentPlatform = idx;

    // Get selected platform details
    PlatformDetails platform_details = opencl->getPlatformDetails(idx);

    // Update info for selected platform
    ui->platformVendorVal->setText(platform_details.vendor);
    ui->platformOpenCLVerVal->setText(platform_details.openCLVer);
    ui->platformProfileVal->setText(platform_details.profile);
    ui->platformExtensionsVal->setText(platform_details.extensions);

    // Populate device comboBox for selected platform
    ui->deviceNameVal->clear();
    QStringList items;
    for (auto it = platform_details.devices.begin(); it != platform_details.devices.end(); ++it) {
        items << it->type + ": " + it->name;
    }
    ui->deviceNameVal->addItems(items);

    // Pass selected platform to OpenCL handler
    opencl->setPlatform(platform_details.platform);
}

void HardwareTab::on_deviceNameVal_currentIndexChanged(const int idx)
{
    // Get selected device details
    DeviceDetails dev_details = opencl->getDeviceDetails(currentPlatform, idx);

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
    DeviceDetails dev_details = opencl->getDeviceDetails(currentPlatform, dev_idx);

    // Pass number of cores to OpenCL handler
    if (dev_details.type == "CPU" && dev_details.extensions.contains("cl_ext_device_fission")) {
        opencl->setNumCores(dev_details.device, idx+1);
    }
}
