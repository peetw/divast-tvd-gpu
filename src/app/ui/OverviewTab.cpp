#include "OverviewTab.h"
#include "ui_OverviewTab.h"

#include "core/OpenCL.h"

OverviewTab::OverviewTab(OpenCL *opencl, QWidget *parent) :
    QWidget(parent),
    ui(new Ui::OverviewTab),
    opencl(opencl)
{
    ui->setupUi(this);
}

OverviewTab::~OverviewTab()
{
    delete ui;
}
