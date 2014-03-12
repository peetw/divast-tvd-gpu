#ifndef OVERVIEWTAB_H
#define OVERVIEWTAB_H

#include <QWidget>

// Forward declarations
class OpenCL;

namespace Ui {
class OverviewTab;
}

class OverviewTab : public QWidget
{
    Q_OBJECT

public:
    explicit OverviewTab(OpenCL *opencl, QWidget *parent = 0);
    ~OverviewTab();

private:
    Ui::OverviewTab *ui;
    OpenCL *opencl;
};

#endif // OVERVIEWTAB_H
