#include "InitialValuesTab.h"
#include "ui_InitialValuesTab.h"

InitialValuesTab::InitialValuesTab(QWidget *parent) :
    QWidget(parent),
    ui(new Ui::InitialValuesTab)
{
    ui->setupUi(this);
}

InitialValuesTab::~InitialValuesTab()
{
    delete ui;
}
