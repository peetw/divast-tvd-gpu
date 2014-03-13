#include "OverviewTab.h"
#include "ui_OverviewTab.h"

OverviewTab::OverviewTab(QWidget *parent) :
    QWidget(parent),
    ui(new Ui::OverviewTab)
{
    ui->setupUi(this);
}

OverviewTab::~OverviewTab()
{
    delete ui;
}
