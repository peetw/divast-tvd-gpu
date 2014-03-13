#include "ParamsTab.h"
#include "ui_ParamsTab.h"

ParamsTab::ParamsTab(QWidget *parent) :
    QWidget(parent),
    ui(new Ui::ParamsTab)
{
    ui->setupUi(this);
}

ParamsTab::~ParamsTab()
{
    delete ui;
}

void ParamsTab::on_solutionScheme_currentIndexChanged(const int idx) {

}

void ParamsTab::on_bedRoughness_currentIndexChanged(const int idx) {

}

void ParamsTab::on_eddyViscosity_currentIndexChanged(const int idx) {
    // Disable eddy coefficient spinBox
    if (ui->eddyViscosity->currentText() == "Depth-averaged") {
        ui->eddyCoefficient->setEnabled(true);
    } else {
        ui->eddyCoefficient->setEnabled(false);
    }
}

void ParamsTab::on_timeStepScheme_currentIndexChanged(const int idx)
{
    // Disable minimum time step comboBox
    if (ui->timeStepScheme->currentText() == "Fixed") {
        ui->timeStepMin->setEnabled(false);
    } else {
        ui->timeStepMin->setEnabled(true);
    }
}
