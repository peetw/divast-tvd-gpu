#ifndef HARDWARETAB_H
#define HARDWARETAB_H

#include <QWidget>

#include <CL/cl.hpp>

// Forward declarations
class OpenCL;

namespace Ui {
class HardwareTab;
}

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
    int currentPlatform;

    // Methods
    void populatePlatformComboBox();
};

#endif // HARDWARETAB_H
