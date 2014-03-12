#ifndef HARDWARETAB_H
#define HARDWARETAB_H

#include <QWidget>

#include <CL/cl.hpp>

// Forward declarations
class OpenCL;

namespace Ui {
class HardwareTab;
}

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

class HardwareTab : public QWidget
{
    Q_OBJECT

public:
    explicit HardwareTab(OpenCL *opencl, QWidget *parent = 0);
    ~HardwareTab();

private slots:
    void on_platformNameVal_currentIndexChanged(const int idx);
    void on_deviceNameVal_currentIndexChanged(const int idx);
    void on_deviceNumCoresVal_currentIndexChanged(const int idx);

private:
    // Variables
    Ui::HardwareTab *ui;
    OpenCL *opencl;
    std::vector<PlatformDetails> platformList;
    int currentPlatform;

    // Functions
    void getHardwareDetails();
};

#endif // HARDWARETAB_H
